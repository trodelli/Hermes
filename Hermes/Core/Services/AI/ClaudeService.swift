//
//  ClaudeService.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import os.log

// MARK: - Claude Service

/// Actor-isolated Claude API client powering all AI operations in Hermes.
///
/// Responsibilities:
/// - Authenticated request construction (API key from Keychain)
/// - Non-streaming completion via `complete(prompt:)`
/// - SSE streaming via `stream(prompt:)`
/// - Claude-specific error mapping to `HermesError`
/// - Per-operation-type token usage tracking
/// - Response validation with fallback for malformed/truncated output
///
/// Usage:
/// ```swift
/// let service = ClaudeService.shared
///
/// // Non-streaming
/// let response = try await service.complete(prompt: myPrompt)
///
/// // Streaming
/// for try await chunk in service.stream(prompt: myPrompt) {
///     print(chunk.text, terminator: "")
/// }
/// ```
///
/// - SeeAlso: `AIServiceProtocol` for the interface contract
/// - SeeAlso: `PromptManager` for prompt construction
/// - SeeAlso: Technical Architecture Document §7
actor ClaudeService: AIServiceProtocol {

    // MARK: - Shared Instance

    static let shared = ClaudeService()

    // MARK: - Dependencies

    private let networkClient: NetworkClient
    private let keychainService: KeychainService

    // MARK: - Configuration (cached for isolation safety)

    private let defaultModel: String
    private let defaultMaxTokens: Int
    private let apiVersion: String
    private let baseURL: URL
    private let messagesPath: String
    private let defaultTimeout: TimeInterval
    private let streamingTimeout: TimeInterval

    // MARK: - Token Usage Tracking

    /// Accumulated token usage per operation type.
    private var tokenUsage: [AIOperationType: AccumulatedUsage] = [:]

    // MARK: - Logger

    private nonisolated let log: Logger

    // MARK: - Initialization

    init(
        networkClient: NetworkClient = .shared,
        keychainService: KeychainService = .shared
    ) {
        self.networkClient = networkClient
        self.keychainService = keychainService
        self.log = Logger(subsystem: "theway.ink.Hermes", category: "ai")

        // Cache constants for isolation safety — single source of truth in AppConstants
        self.defaultModel = AppConstants.API.Claude.defaultModel
        self.defaultMaxTokens = AppConstants.API.Claude.maxTokensDefault
        self.apiVersion = "2023-06-01"
        self.baseURL = URL(string: "https://api.anthropic.com")!
        self.messagesPath = "/v1/messages"
        self.defaultTimeout = 30
        self.streamingTimeout = 120
    }

    // MARK: - Complete (Non-Streaming)

    /// Sends a prompt to Claude and returns the complete response.
    ///
    /// - Parameter prompt: The constructed AI prompt.
    /// - Returns: The complete AI response.
    /// - Throws: `HermesError` for API key, network, or parsing failures.
    func complete(prompt: AIPrompt) async throws -> AIResponse {
        let apiKey = try await resolveAPIKey()
        let endpoint = try buildEndpoint(prompt: prompt, stream: false, apiKey: apiKey)

        log.info("Claude request: \(prompt.operationType.rawValue), model=\(prompt.model)")

        do {
            let claudeResponse: ClaudeResponse = try await networkClient.request(endpoint)

            // Validate response — catches empty blocks, whitespace-only text,
            // and concatenates multi-block responses.
            let validatedText = try Self.validateResponse(claudeResponse)

            let usage = TokenUsage(from: claudeResponse.usage)
            trackUsage(usage, for: prompt.operationType)

            let response = AIResponse(
                text: validatedText,
                usage: usage,
                model: claudeResponse.model,
                stopReason: claudeResponse.stopReason
            )

            if response.isTruncated {
                log.warning(
                    "Claude response truncated (max_tokens): \(prompt.operationType.rawValue)"
                )
            }

            log.info(
                "Claude response: \(usage.totalTokens) tokens (\(usage.inputTokens)in/\(usage.outputTokens)out)"
            )

            return response

        } catch let error as HermesError {
            throw error
        } catch {
            throw mapError(error)
        }
    }

    // MARK: - Stream

    /// Sends a prompt to Claude and streams the response incrementally.
    ///
    /// Parses Server-Sent Events (SSE) from the Claude streaming API
    /// and yields text deltas as they arrive.
    ///
    /// - Parameter prompt: The constructed AI prompt.
    /// - Returns: An async stream of text chunks.
    func stream(prompt: AIPrompt) async -> AsyncThrowingStream<StreamChunk, Error> {
        // Resolve all actor-isolated state BEFORE building the stream.
        // This eliminates unsafe `nonisolated` self-capture within the Task.
        let apiKey: String
        let endpoint: Endpoint
        do {
            apiKey = try await resolveAPIKey()
            endpoint = try buildEndpoint(prompt: prompt, stream: true, apiKey: apiKey)
        } catch {
            log.error("Claude stream setup failed: \(error.localizedDescription)")
            return AsyncThrowingStream { $0.finish(throwing: error) }
        }

        // Capture only non-isolated values for the stream's Task.
        let networkClient = self.networkClient
        let log = self.log
        let timeout = self.streamingTimeout
        let operationType = prompt.operationType

        // Capture a Sendable closure for trackUsage to avoid mutable var
        // capture in the Task's sending closure.
        let trackUsageFn: @Sendable (TokenUsage, AIOperationType) async -> Void = { [weak self] usage, opType in
            await self?.trackUsage(usage, for: opType)
        }

        return AsyncThrowingStream { continuation in
            let streamTask = Task {
                do {
                    log.info(
                        "Claude stream start: \(operationType.rawValue), model=\(prompt.model)"
                    )

                    let rawStream = networkClient.stream(endpoint)
                    var lineBuffer = ""
                    var accumulatedText = ""
                    var finalUsage: TokenUsage?

                    for try await data in rawStream {
                        try Task.checkCancellation()
                        guard let chunk = String(data: data, encoding: .utf8) else { continue }
                        lineBuffer += chunk

                        // Process complete SSE events (separated by double newlines)
                        while let eventEnd = lineBuffer.range(of: "\n\n") {
                            let eventText = String(lineBuffer[lineBuffer.startIndex..<eventEnd.lowerBound])
                            lineBuffer = String(lineBuffer[eventEnd.upperBound...])

                            for event in ClaudeService.parseSSELines(eventText) {
                                switch event.type {
                                case .contentBlockDelta:
                                    if let text = event.delta?.text {
                                        accumulatedText += text
                                        continuation.yield(StreamChunk(text: text, usage: nil, isComplete: false))
                                    }
                                case .messageDelta:
                                    if let usage = event.usage {
                                        finalUsage = TokenUsage(from: usage)
                                    }
                                case .messageStop:
                                    let usage = finalUsage ?? TokenUsage()
                                    await trackUsageFn(usage, operationType)
                                    continuation.yield(StreamChunk(text: "", usage: usage, isComplete: true))
                                    continuation.finish()
                                    log.info("Claude stream complete: \(accumulatedText.count) chars")
                                    return
                                case .error:
                                    let msg = event.delta?.text ?? "Unknown streaming error"
                                    log.error("Claude stream error: \(msg)")
                                    continuation.finish(throwing: HermesError.enrichmentFailed(reason: msg))
                                    return
                                case .messageStart, .contentBlockStart, .contentBlockStop, .ping:
                                    break
                                }
                            }
                        }
                    }

                    // Process any remaining buffer content after stream ends
                    if !lineBuffer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        for event in ClaudeService.parseSSELines(lineBuffer) {
                            switch event.type {
                            case .contentBlockDelta:
                                if let text = event.delta?.text {
                                    accumulatedText += text
                                    continuation.yield(StreamChunk(text: text, usage: nil, isComplete: false))
                                }
                            case .messageDelta:
                                if let usage = event.usage {
                                    finalUsage = TokenUsage(from: usage)
                                }
                            case .messageStop:
                                let usage = finalUsage ?? TokenUsage()
                                await trackUsageFn(usage, operationType)
                                continuation.yield(StreamChunk(text: "", usage: usage, isComplete: true))
                                continuation.finish()
                                log.info("Claude stream complete: \(accumulatedText.count) chars")
                                return
                            case .error:
                                let msg = event.delta?.text ?? "Unknown streaming error"
                                log.error("Claude stream error: \(msg)")
                                continuation.finish(throwing: HermesError.enrichmentFailed(reason: msg))
                                return
                            case .messageStart, .contentBlockStart, .contentBlockStop, .ping:
                                break
                            }
                        }
                    }

                    // Reached end without messageStop — finish gracefully
                    continuation.finish()

                } catch is CancellationError {
                    log.info("Claude stream cancelled (timeout or user cancellation)")
                    continuation.finish(throwing: HermesError.requestTimeout(service: "Claude"))
                } catch {
                    log.error("Claude stream failed: \(error.localizedDescription)")
                    continuation.finish(throwing: error)
                }
            }

            // Timeout: cancel the stream task after the deadline
            Task {
                try? await Task.sleep(for: .seconds(timeout))
                if !streamTask.isCancelled {
                    streamTask.cancel()
                }
            }

            // Cleanup on consumer cancellation
            continuation.onTermination = { @Sendable _ in
                streamTask.cancel()
            }
        }
    }

    // MARK: - API Key Validation

    /// Validates a Claude API key by sending a minimal request.
    ///
    /// Used during onboarding to verify the key before storing it in the Keychain.
    /// Sends a lightweight "Say hello" request and interprets the HTTP status.
    ///
    /// - Parameter key: The raw API key string to validate.
    /// - Returns: A `Result` with `.success` for valid keys or a typed `HermesError`.
    static func validateAPIKey(_ key: String) async -> Result<Void, HermesError> {
        let trimmedKey = key.trimmingCharacters(in: .whitespacesAndNewlines)

        let url = AppConstants.API.Claude.baseURL
            .appendingPathComponent(AppConstants.API.Claude.messagesPath)

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(trimmedKey, forHTTPHeaderField: "x-api-key")
        request.setValue(AppConstants.API.Claude.apiVersion, forHTTPHeaderField: "anthropic-version")
        request.timeoutInterval = 15

        let body: [String: Any] = [
            "model": AppConstants.API.Claude.defaultModel,
            "max_tokens": 10,
            "messages": [
                ["role": "user", "content": "Say hello."]
            ]
        ]

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            return .failure(.apiResponseMalformed(service: "Claude"))
        }

        do {
            let (_, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(.networkUnavailable)
            }

            switch httpResponse.statusCode {
            case 200:
                return .success(())
            case 401:
                return .failure(.apiKeyInvalid)
            case 403:
                return .failure(.apiKeyInvalid)
            case 429:
                return .failure(.rateLimited(service: "Claude", retryAfter: 60))
            default:
                return .failure(.httpError(
                    statusCode: httpResponse.statusCode,
                    service: "Claude"
                ))
            }
        } catch {
            return .failure(.networkUnavailable)
        }
    }

    // MARK: - Token Usage Tracking

    /// Returns accumulated token usage for a specific operation type.
    func usage(for operationType: AIOperationType) -> AccumulatedUsage {
        tokenUsage[operationType] ?? AccumulatedUsage()
    }

    /// Returns total accumulated token usage across all operation types.
    func totalUsage() -> AccumulatedUsage {
        tokenUsage.values.reduce(AccumulatedUsage()) { accumulated, current in
            AccumulatedUsage(
                inputTokens: accumulated.inputTokens + current.inputTokens,
                outputTokens: accumulated.outputTokens + current.outputTokens,
                requestCount: accumulated.requestCount + current.requestCount
            )
        }
    }

    /// Resets all accumulated usage counters.
    func resetUsage() {
        tokenUsage.removeAll()
    }

    private func trackUsage(_ usage: TokenUsage, for operationType: AIOperationType) {
        var accumulated = tokenUsage[operationType] ?? AccumulatedUsage()
        accumulated.inputTokens += usage.inputTokens
        accumulated.outputTokens += usage.outputTokens
        accumulated.requestCount += 1
        tokenUsage[operationType] = accumulated
    }

    // MARK: - Request Construction

    /// Resolves the Claude API key from the Keychain.
    private func resolveAPIKey() async throws -> String {
        guard let apiKey = try await keychainService.retrieveAPIKey(for: .claude) else {
            log.error("Claude API key not found in Keychain")
            throw HermesError.apiKeyMissing
        }
        return apiKey
    }

    /// Constructs the authenticated endpoint for a Claude API call.
    private func buildEndpoint(
        prompt: AIPrompt,
        stream: Bool,
        apiKey: String
    ) throws -> Endpoint {
        let request = ClaudeRequest(
            model: prompt.model,
            maxTokens: prompt.maxTokens,
            system: prompt.systemPrompt,
            messages: [ClaudeMessage(role: .user, content: prompt.userMessage)],
            stream: stream,
            temperature: prompt.temperature
        )

        let body: Data
        do {
            body = try JSONEncoder().encode(request)
        } catch {
            log.error("Claude request encoding failed: \(error.localizedDescription)")
            throw HermesError.apiResponseMalformed(service: "Claude")
        }

        return Endpoint(
            baseURL: baseURL,
            path: messagesPath,
            method: .post,
            headers: [
                "x-api-key": apiKey,
                "anthropic-version": apiVersion,
                "content-type": "application/json"
            ],
            body: body,
            timeout: stream ? streamingTimeout : defaultTimeout,
            provider: .claude
        )
    }

    // MARK: - SSE Parsing

    /// Shared decoder for SSE parsing, configured to match NetworkClient's strategy.
    private nonisolated static let sseDecoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()

    /// Parses Server-Sent Events from a data chunk.
    ///
    /// SSE format:
    /// ```
    /// event: content_block_delta
    /// data: {"type":"content_block_delta","index":0,"delta":{"type":"text_delta","text":"Hello"}}
    /// ```
    ///
    /// Note: Uses `.convertFromSnakeCase` to match NetworkClient's decoder
    /// configuration, ensuring consistent parsing of Claude API responses
    /// across both streaming and non-streaming paths.
    nonisolated static func parseSSELines(_ text: String) -> [ClaudeStreamEvent] {
        var events: [ClaudeStreamEvent] = []
        let lines = text.components(separatedBy: "\n")

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Only process data lines
            guard trimmed.hasPrefix("data: ") else { continue }
            let jsonString = String(trimmed.dropFirst(6))

            // Skip keep-alive pings
            guard jsonString != "[DONE]" else { continue }

            guard let jsonData = jsonString.data(using: .utf8) else { continue }

            do {
                let event = try sseDecoder.decode(ClaudeStreamEvent.self, from: jsonData)
                events.append(event)
            } catch {
                // Non-critical — some SSE lines may not be parseable (e.g., comments)
            }
        }

        return events
    }

    // MARK: - Error Mapping

    /// Maps network/API errors to `HermesError` cases.
    private func mapError(_ error: Error) -> HermesError {
        // Already a HermesError
        if let hermesError = error as? HermesError {
            return hermesError
        }

        // Attempt to decode Claude error response from data
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost:
                return .networkUnavailable
            case .timedOut:
                return .requestTimeout(service: "Claude")
            default:
                return .httpError(statusCode: urlError.errorCode, service: "Claude")
            }
        }

        // Generic fallback
        return .enrichmentFailed(reason: error.localizedDescription)
    }

    /// Maps a Claude API error response to a `HermesError`.
    ///
    /// Called when the HTTP response contains a Claude error body.
    nonisolated static func mapClaudeError(_ errorResponse: ClaudeErrorResponse) -> HermesError {
        switch errorResponse.error.type {
        case .authenticationError:
            return .apiKeyInvalid
        case .permissionError:
            return .apiKeyInvalid
        case .rateLimitError:
            return .rateLimited(service: "Claude", retryAfter: nil)
        case .overloadedError:
            return .rateLimited(service: "Claude", retryAfter: 30)
        case .invalidRequestError:
            return .apiResponseMalformed(service: "Claude")
        case .notFoundError:
            return .enrichmentFailed(reason: "Claude endpoint not found")
        case .apiError:
            return .httpError(statusCode: 500, service: "Claude")
        }
    }

    // MARK: - Response Validation

    /// Validates and extracts text from a Claude response, with fallback.
    ///
    /// - Parameter response: The raw Claude API response.
    /// - Returns: Extracted text content.
    /// - Throws: `HermesError.apiResponseMalformed` if no valid text is found.
    nonisolated static func validateResponse(_ response: ClaudeResponse) throws -> String {
        // Extract text from content blocks
        let textBlocks = response.content.filter { $0.type == "text" }

        guard !textBlocks.isEmpty else {
            throw HermesError.apiResponseMalformed(service: "Claude")
        }

        // Concatenate all text blocks
        let fullText = textBlocks.map(\.text).joined(separator: "\n")

        guard !fullText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw HermesError.apiResponseMalformed(service: "Claude")
        }

        return fullText
    }

    /// Attempts to parse JSON from Claude's response text.
    ///
    /// Claude sometimes wraps JSON in markdown code fences. This method
    /// strips those before decoding.
    ///
    /// - Parameters:
    ///   - text: The raw response text.
    ///   - type: The expected Decodable type.
    /// - Returns: The decoded value.
    /// - Throws: `HermesError.apiResponseMalformed` if parsing fails.
    nonisolated static func parseJSON<T: Decodable>(_ text: String, as type: T.Type) throws -> T {
        // Strip markdown code fences if present
        var cleanedText = text.trimmingCharacters(in: .whitespacesAndNewlines)

        if cleanedText.hasPrefix("```json") {
            cleanedText = String(cleanedText.dropFirst(7))
        } else if cleanedText.hasPrefix("```") {
            cleanedText = String(cleanedText.dropFirst(3))
        }

        if cleanedText.hasSuffix("```") {
            cleanedText = String(cleanedText.dropLast(3))
        }

        cleanedText = cleanedText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard let data = cleanedText.data(using: .utf8) else {
            throw HermesError.apiResponseMalformed(service: "Claude")
        }

        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw HermesError.apiResponseMalformed(service: "Claude")
        }
    }
}

// MARK: - Accumulated Usage

/// Accumulated token usage for tracking and analytics.
struct AccumulatedUsage: Sendable {
    var inputTokens: Int
    var outputTokens: Int
    var requestCount: Int

    nonisolated var totalTokens: Int {
        inputTokens + outputTokens
    }

    nonisolated init(inputTokens: Int = 0, outputTokens: Int = 0, requestCount: Int = 0) {
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.requestCount = requestCount
    }
}
