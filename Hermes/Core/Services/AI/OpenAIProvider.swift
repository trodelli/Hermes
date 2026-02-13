//
//  OpenAIProvider.swift
//  Hermes
//
//  Created for Phase 21: Multi-Provider AI Foundation.
//
//  Implements `AIProvider` for OpenAI's Chat Completions API.
//  Maps Hermes' `AIPrompt` → OpenAI request format, and OpenAI
//  responses → Hermes' `AIResponse`/`StreamChunk` types.
//
//  This is a foundational implementation — complete with non-streaming
//  and streaming support, error mapping, and token tracking.
//
//  - SeeAlso: `AIProvider` for the abstract interface
//  - SeeAlso: `AIProviderRegistry` for provider selection

import Foundation
import os.log

// MARK: - OpenAI Provider

/// Actor-isolated OpenAI Chat Completions API client.
///
/// Translates between Hermes' AI types and OpenAI's API format:
/// - `AIPrompt` → OpenAI request body (system + user messages)
/// - OpenAI response → `AIResponse` (text, usage, stop reason)
/// - OpenAI errors → `HermesError`
///
/// Usage:
/// ```swift
/// let provider = OpenAIProvider()
/// guard await provider.isConfigured else { return }
/// let response = try await provider.complete(prompt: myPrompt)
/// ```
actor OpenAIProvider: AIProvider {

    // MARK: - Identity

    nonisolated let id: AIProviderID = .openAI
    nonisolated let displayName: String = "OpenAI"

    // MARK: - Dependencies

    private let networkClient: NetworkClient
    private let keychainService: KeychainService

    // MARK: - Configuration

    private let baseURL: URL
    private let chatPath: String
    private let defaultModel: String
    private let defaultTimeout: TimeInterval
    private let streamingTimeout: TimeInterval

    // MARK: - Logger

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "openai")

    // MARK: - Initialization

    init(
        networkClient: NetworkClient = .shared,
        keychainService: KeychainService = .shared
    ) {
        self.networkClient = networkClient
        self.keychainService = keychainService
        self.baseURL = URL(string: "https://api.openai.com")!
        self.chatPath = "/v1/chat/completions"
        self.defaultModel = AppConstants.API.OpenAI.defaultModel
        self.defaultTimeout = 30
        self.streamingTimeout = 120
    }

    // MARK: - Configuration Check

    var isConfigured: Bool {
        get async {
            await keychainService.hasAPIKey(for: .openAI)
        }
    }

    // MARK: - Complete (Non-Streaming)

    func complete(prompt: AIPrompt) async throws -> AIResponse {
        let apiKey = try await resolveAPIKey()
        let endpoint = try buildEndpoint(prompt: prompt, stream: false, apiKey: apiKey)

        log.info("OpenAI request: \(prompt.operationType.rawValue), model=\(prompt.model)")

        do {
            let openAIResponse: OpenAIResponse = try await networkClient.request(endpoint)

            guard let firstChoice = openAIResponse.choices.first else {
                log.error("OpenAI returned empty choices")
                throw HermesError.apiResponseMalformed(service: "OpenAI")
            }

            let usage = TokenUsage(
                inputTokens: openAIResponse.usage?.promptTokens ?? 0,
                outputTokens: openAIResponse.usage?.completionTokens ?? 0
            )

            let stopReason = mapStopReason(openAIResponse.choices.first?.finishReason)

            let response = AIResponse(
                text: firstChoice.message.content ?? "",
                usage: usage,
                model: openAIResponse.model,
                stopReason: stopReason
            )

            log.info(
                "OpenAI response: \(usage.totalTokens) tokens (\(usage.inputTokens)in/\(usage.outputTokens)out)"
            )

            return response

        } catch let error as HermesError {
            throw error
        } catch {
            throw mapError(error)
        }
    }

    // MARK: - Stream

    func stream(prompt: AIPrompt) async -> AsyncThrowingStream<StreamChunk, Error> {
        // Resolve actor-isolated state before building the stream
        let apiKey: String
        let endpoint: Endpoint
        do {
            apiKey = try await resolveAPIKey()
            endpoint = try buildEndpoint(prompt: prompt, stream: true, apiKey: apiKey)
        } catch {
            log.error("OpenAI stream setup failed: \(error.localizedDescription)")
            return AsyncThrowingStream { $0.finish(throwing: error) }
        }

        let networkClient = self.networkClient
        let log = self.log

        return AsyncThrowingStream { continuation in
            Task {
                do {
                    log.info(
                        "OpenAI stream start: \(prompt.operationType.rawValue)"
                    )

                    let rawStream = networkClient.stream(endpoint)
                    var accumulatedText = ""

                    for try await data in rawStream {
                        guard let line = String(data: data, encoding: .utf8) else { continue }

                        let chunks = Self.parseSSELines(line)

                        for chunk in chunks {
                            guard let choice = chunk.choices?.first else { continue }

                            if let text = choice.delta?.content {
                                accumulatedText += text
                                continuation.yield(
                                    StreamChunk(text: text, usage: nil, isComplete: false)
                                )
                            }

                            if choice.finishReason != nil {
                                // Stream complete
                                let usage = TokenUsage(
                                    inputTokens: chunk.usage?.promptTokens ?? 0,
                                    outputTokens: chunk.usage?.completionTokens ?? 0
                                )
                                continuation.yield(
                                    StreamChunk(text: "", usage: usage, isComplete: true)
                                )
                                continuation.finish()
                                log.info(
                                    "OpenAI stream complete: \(accumulatedText.count) chars"
                                )
                                return
                            }
                        }
                    }

                    // If we reach here without finish_reason, finish gracefully
                    continuation.finish()

                } catch {
                    log.error("OpenAI stream failed: \(error.localizedDescription)")
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    // MARK: - Request Construction

    private func resolveAPIKey() async throws -> String {
        guard let apiKey = try await keychainService.retrieveAPIKey(for: .openAI) else {
            log.error("OpenAI API key not found in Keychain")
            throw HermesError.apiKeyMissing
        }
        return apiKey
    }

    private func buildEndpoint(
        prompt: AIPrompt,
        stream: Bool,
        apiKey: String
    ) throws -> Endpoint {
        // Determine model — use provider default if prompt specifies a Claude model
        let model = prompt.model.hasPrefix("claude") ? defaultModel : prompt.model

        var messages: [[String: String]] = []

        // System message
        if !prompt.systemPrompt.isEmpty {
            messages.append(["role": "system", "content": prompt.systemPrompt])
        }

        // User message
        messages.append(["role": "user", "content": prompt.userMessage])

        var requestBody: [String: Any] = [
            "model": model,
            "max_tokens": prompt.maxTokens,
            "messages": messages,
            "stream": stream
        ]

        if let temperature = prompt.temperature {
            requestBody["temperature"] = temperature
        }

        // Include usage in streaming responses
        if stream {
            requestBody["stream_options"] = ["include_usage": true]
        }

        let body: Data
        do {
            body = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            log.error("OpenAI request encoding failed: \(error.localizedDescription)")
            throw HermesError.apiResponseMalformed(service: "OpenAI")
        }

        return Endpoint(
            baseURL: baseURL,
            path: chatPath,
            method: .post,
            headers: [
                "Authorization": "Bearer \(apiKey)",
                "Content-Type": "application/json"
            ],
            body: body,
            timeout: stream ? streamingTimeout : defaultTimeout,
            provider: .openAI
        )
    }

    // MARK: - SSE Parsing

    nonisolated static func parseSSELines(_ text: String) -> [OpenAIStreamChunk] {
        var chunks: [OpenAIStreamChunk] = []
        let lines = text.components(separatedBy: "\n")

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard trimmed.hasPrefix("data: ") else { continue }
            let jsonString = String(trimmed.dropFirst(6))

            guard jsonString != "[DONE]" else { continue }
            guard let jsonData = jsonString.data(using: .utf8) else { continue }

            do {
                let chunk = try JSONDecoder().decode(OpenAIStreamChunk.self, from: jsonData)
                chunks.append(chunk)
            } catch {
                // Non-critical — skip unparseable SSE lines
            }
        }

        return chunks
    }

    // MARK: - Error Mapping

    private func mapError(_ error: Error) -> HermesError {
        if let hermesError = error as? HermesError {
            return hermesError
        }

        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost:
                return .networkUnavailable
            case .timedOut:
                return .requestTimeout(service: "OpenAI")
            default:
                return .httpError(statusCode: urlError.errorCode, service: "OpenAI")
            }
        }

        return .enrichmentFailed(reason: error.localizedDescription)
    }

    // MARK: - Stop Reason Mapping

    private func mapStopReason(_ reason: String?) -> StopReason? {
        guard let reason else { return nil }
        switch reason {
        case "stop": return .endTurn
        case "length": return .maxTokens
        case "content_filter": return .endTurn
        case "tool_calls": return .toolUse
        default: return nil
        }
    }
}

// MARK: - OpenAI Response Types

/// Non-streaming response from OpenAI Chat Completions API.
struct OpenAIResponse: Sendable {
    let id: String
    let model: String
    let choices: [OpenAIChoice]
    let usage: OpenAIUsage?
}

extension OpenAIResponse: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        model = try container.decode(String.self, forKey: .model)
        choices = try container.decode([OpenAIChoice].self, forKey: .choices)
        usage = try container.decodeIfPresent(OpenAIUsage.self, forKey: .usage)
    }

    private enum CodingKeys: String, CodingKey {
        case id, model, choices, usage
    }
}

/// A single choice in an OpenAI response.
struct OpenAIChoice: Sendable {
    let index: Int
    let message: OpenAIMessage
    let finishReason: String?
}

extension OpenAIChoice: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        index = try container.decode(Int.self, forKey: .index)
        message = try container.decode(OpenAIMessage.self, forKey: .message)
        finishReason = try container.decodeIfPresent(String.self, forKey: .finishReason)
    }

    enum CodingKeys: String, CodingKey {
        case index, message
        case finishReason = "finish_reason"
    }
}

/// A message in OpenAI's response.
struct OpenAIMessage: Sendable {
    let role: String?
    let content: String?
}

extension OpenAIMessage: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        role = try container.decodeIfPresent(String.self, forKey: .role)
        content = try container.decodeIfPresent(String.self, forKey: .content)
    }

    private enum CodingKeys: String, CodingKey {
        case role, content
    }
}

/// Token usage in an OpenAI response.
struct OpenAIUsage: Sendable {
    let promptTokens: Int
    let completionTokens: Int
    let totalTokens: Int
}

extension OpenAIUsage: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        promptTokens = try container.decode(Int.self, forKey: .promptTokens)
        completionTokens = try container.decode(Int.self, forKey: .completionTokens)
        totalTokens = try container.decode(Int.self, forKey: .totalTokens)
    }

    enum CodingKeys: String, CodingKey {
        case promptTokens = "prompt_tokens"
        case completionTokens = "completion_tokens"
        case totalTokens = "total_tokens"
    }
}

/// A streaming chunk from OpenAI.
struct OpenAIStreamChunk: Sendable {
    let id: String?
    let choices: [OpenAIStreamChoice]?
    let usage: OpenAIUsage?
}

extension OpenAIStreamChunk: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        choices = try container.decodeIfPresent([OpenAIStreamChoice].self, forKey: .choices)
        usage = try container.decodeIfPresent(OpenAIUsage.self, forKey: .usage)
    }

    private enum CodingKeys: String, CodingKey {
        case id, choices, usage
    }
}

/// A streaming choice delta.
struct OpenAIStreamChoice: Sendable {
    let index: Int?
    let delta: OpenAIStreamDelta?
    let finishReason: String?
}

extension OpenAIStreamChoice: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        index = try container.decodeIfPresent(Int.self, forKey: .index)
        delta = try container.decodeIfPresent(OpenAIStreamDelta.self, forKey: .delta)
        finishReason = try container.decodeIfPresent(String.self, forKey: .finishReason)
    }

    enum CodingKeys: String, CodingKey {
        case index, delta
        case finishReason = "finish_reason"
    }
}

/// Delta content in a streaming chunk.
struct OpenAIStreamDelta: Sendable {
    let role: String?
    let content: String?
}

extension OpenAIStreamDelta: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        role = try container.decodeIfPresent(String.self, forKey: .role)
        content = try container.decodeIfPresent(String.self, forKey: .content)
    }

    private enum CodingKeys: String, CodingKey {
        case role, content
    }
}

