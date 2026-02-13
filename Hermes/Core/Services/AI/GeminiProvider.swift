//
//  GeminiProvider.swift
//  Hermes
//
//  Created for Phase 21: Multi-Provider AI Foundation.
//
//  Implements `AIProvider` for Google's Gemini API.
//  Maps Hermes' `AIPrompt` → Gemini `generateContent` request format,
//  and Gemini responses → Hermes' `AIResponse`/`StreamChunk` types.
//
//  - SeeAlso: `AIProvider` for the abstract interface
//  - SeeAlso: `AIProviderRegistry` for provider selection

import Foundation
import os.log

// MARK: - Gemini Provider

/// Actor-isolated Google Gemini API client.
///
/// Translates between Hermes' AI types and Gemini's API format:
/// - `AIPrompt` → Gemini request body (system instruction + user content)
/// - Gemini response → `AIResponse` (text, usage, stop reason)
/// - Gemini errors → `HermesError`
///
/// The Gemini API uses a different structure than Claude/OpenAI:
/// - API key passed as query parameter (`?key=...`)
/// - Content parts with role-based turns
/// - `generateContent` for non-streaming, `streamGenerateContent` for streaming
actor GeminiProvider: AIProvider {

    // MARK: - Identity

    nonisolated let id: AIProviderID = .gemini
    nonisolated let displayName: String = "Gemini (Google)"

    // MARK: - Dependencies

    private let networkClient: NetworkClient
    private let keychainService: KeychainService

    // MARK: - Configuration

    private let baseURL: URL
    private let defaultModel: String
    private let defaultTimeout: TimeInterval
    private let streamingTimeout: TimeInterval

    // MARK: - Logger

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "gemini")

    // MARK: - Initialization

    init(
        networkClient: NetworkClient = .shared,
        keychainService: KeychainService = .shared
    ) {
        self.networkClient = networkClient
        self.keychainService = keychainService
        self.baseURL = URL(string: "https://generativelanguage.googleapis.com")!
        self.defaultModel = AppConstants.API.Gemini.defaultModel
        self.defaultTimeout = 30
        self.streamingTimeout = 120
    }

    // MARK: - Configuration Check

    var isConfigured: Bool {
        get async {
            await keychainService.hasAPIKey(for: .gemini)
        }
    }

    // MARK: - Complete (Non-Streaming)

    func complete(prompt: AIPrompt) async throws -> AIResponse {
        let apiKey = try await resolveAPIKey()
        let model = resolveModel(from: prompt)
        let endpoint = try buildEndpoint(
            model: model,
            prompt: prompt,
            stream: false,
            apiKey: apiKey
        )

        log.info("Gemini request: \(prompt.operationType.rawValue), model=\(model)")

        do {
            let geminiResponse: GeminiResponse = try await networkClient.request(endpoint)

            guard let candidate = geminiResponse.candidates?.first,
                  let text = candidate.content?.parts?.first?.text else {
                log.error("Gemini returned empty candidates")
                throw HermesError.apiResponseMalformed(service: "Gemini")
            }

            let usage = TokenUsage(
                inputTokens: geminiResponse.usageMetadata?.promptTokenCount ?? 0,
                outputTokens: geminiResponse.usageMetadata?.candidatesTokenCount ?? 0
            )

            let stopReason = mapStopReason(candidate.finishReason)

            let response = AIResponse(
                text: text,
                usage: usage,
                model: model,
                stopReason: stopReason
            )

            log.info(
                "Gemini response: \(usage.totalTokens) tokens (\(usage.inputTokens)in/\(usage.outputTokens)out)"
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
        let model = resolveModel(from: prompt)
        let apiKey: String
        let endpoint: Endpoint
        do {
            apiKey = try await resolveAPIKey()
            endpoint = try buildEndpoint(model: model, prompt: prompt, stream: true, apiKey: apiKey)
        } catch {
            log.error("Gemini stream setup failed: \(error.localizedDescription)")
            return AsyncThrowingStream { $0.finish(throwing: error) }
        }

        let networkClient = self.networkClient
        let log = self.log

        return AsyncThrowingStream { continuation in
            Task {
                do {
                    log.info("Gemini stream start: \(prompt.operationType.rawValue)")

                    let rawStream = networkClient.stream(endpoint)
                    var accumulatedText = ""

                    for try await data in rawStream {
                        guard let line = String(data: data, encoding: .utf8) else { continue }

                        // Gemini streaming returns JSON array chunks
                        let chunks = Self.parseStreamChunks(line)

                        for chunk in chunks {
                            guard let candidate = chunk.candidates?.first,
                                  let text = candidate.content?.parts?.first?.text else {
                                continue
                            }

                            accumulatedText += text
                            continuation.yield(
                                StreamChunk(text: text, usage: nil, isComplete: false)
                            )

                            if candidate.finishReason != nil {
                                let usage = TokenUsage(
                                    inputTokens: chunk.usageMetadata?.promptTokenCount ?? 0,
                                    outputTokens: chunk.usageMetadata?.candidatesTokenCount ?? 0
                                )
                                continuation.yield(
                                    StreamChunk(text: "", usage: usage, isComplete: true)
                                )
                                continuation.finish()
                                log.info(
                                    "Gemini stream complete: \(accumulatedText.count) chars"
                                )
                                return
                            }
                        }
                    }

                    // If we reach here without finish, complete gracefully
                    continuation.finish()

                } catch {
                    log.error("Gemini stream failed: \(error.localizedDescription)")
                    continuation.finish(throwing: error)
                }
            }
        }
    }

    // MARK: - Request Construction

    private func resolveAPIKey() async throws -> String {
        guard let apiKey = try await keychainService.retrieveAPIKey(for: .gemini) else {
            log.error("Gemini API key not found in Keychain")
            throw HermesError.apiKeyMissing
        }
        return apiKey
    }

    /// Resolves the model — if the prompt specifies a Claude or OpenAI model,
    /// fall back to the Gemini default.
    private func resolveModel(from prompt: AIPrompt) -> String {
        if prompt.model.hasPrefix("claude") || prompt.model.hasPrefix("gpt") {
            return defaultModel
        }
        return prompt.model
    }

    private func buildEndpoint(
        model: String,
        prompt: AIPrompt,
        stream: Bool,
        apiKey: String
    ) throws -> Endpoint {
        let action = stream ? "streamGenerateContent" : "generateContent"
        let path = "/v1beta/models/\(model):\(action)"

        // Build Gemini request body
        var requestBody: [String: Any] = [:]

        // System instruction
        if !prompt.systemPrompt.isEmpty {
            requestBody["systemInstruction"] = [
                "parts": [["text": prompt.systemPrompt]]
            ]
        }

        // User content
        requestBody["contents"] = [
            [
                "role": "user",
                "parts": [["text": prompt.userMessage]]
            ]
        ]

        // Generation config
        var generationConfig: [String: Any] = [
            "maxOutputTokens": prompt.maxTokens
        ]

        if let temperature = prompt.temperature {
            generationConfig["temperature"] = temperature
        }

        requestBody["generationConfig"] = generationConfig

        let body: Data
        do {
            body = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            log.error("Gemini request encoding failed: \(error.localizedDescription)")
            throw HermesError.apiResponseMalformed(service: "Gemini")
        }

        return Endpoint(
            baseURL: baseURL,
            path: path,
            method: .post,
            headers: [
                "Content-Type": "application/json"
            ],
            queryParameters: ["key": apiKey],
            body: body,
            timeout: stream ? streamingTimeout : defaultTimeout,
            provider: .gemini
        )
    }

    // MARK: - Stream Parsing

    /// Parses Gemini streaming response chunks.
    ///
    /// Gemini streaming returns newline-delimited JSON objects
    /// wrapped in a JSON array format.
    nonisolated static func parseStreamChunks(_ text: String) -> [GeminiResponse] {
        var results: [GeminiResponse] = []

        // Clean up the text — Gemini sometimes wraps in array brackets
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)

        // Remove leading [ or , from array-style streaming
        if cleaned.hasPrefix("[") || cleaned.hasPrefix(",") {
            cleaned = String(cleaned.dropFirst())
        }
        if cleaned.hasSuffix("]") {
            cleaned = String(cleaned.dropLast())
        }

        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return results }

        // Try parsing as a single JSON object
        if let data = cleaned.data(using: .utf8) {
            do {
                let response = try JSONDecoder().decode(GeminiResponse.self, from: data)
                results.append(response)
            } catch {
                // Try splitting by line and parsing each
                let lines = cleaned.components(separatedBy: "\n")
                for line in lines {
                    var trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmedLine.hasPrefix(",") {
                        trimmedLine = String(trimmedLine.dropFirst())
                    }
                    guard let lineData = trimmedLine.data(using: .utf8) else { continue }
                    do {
                        let resp = try JSONDecoder().decode(GeminiResponse.self, from: lineData)
                        results.append(resp)
                    } catch {
                        // Non-critical — skip unparseable line fragments
                    }
                }
            }
        }

        return results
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
                return .requestTimeout(service: "Gemini")
            default:
                return .httpError(statusCode: urlError.errorCode, service: "Gemini")
            }
        }

        return .enrichmentFailed(reason: error.localizedDescription)
    }

    // MARK: - Stop Reason Mapping

    private func mapStopReason(_ reason: String?) -> StopReason? {
        guard let reason else { return nil }
        switch reason {
        case "STOP": return .endTurn
        case "MAX_TOKENS": return .maxTokens
        case "SAFETY": return .endTurn
        case "RECITATION": return .endTurn
        default: return nil
        }
    }
}

// MARK: - Gemini Response Types

/// Top-level response from Gemini generateContent API.
struct GeminiResponse: Sendable {
    let candidates: [GeminiCandidate]?
    let usageMetadata: GeminiUsageMetadata?
}

extension GeminiResponse: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        candidates = try container.decodeIfPresent([GeminiCandidate].self, forKey: .candidates)
        usageMetadata = try container.decodeIfPresent(GeminiUsageMetadata.self, forKey: .usageMetadata)
    }

    private enum CodingKeys: String, CodingKey {
        case candidates, usageMetadata
    }
}

/// A candidate response from Gemini.
struct GeminiCandidate: Sendable {
    let content: GeminiContent?
    let finishReason: String?
    let index: Int?
}

extension GeminiCandidate: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        content = try container.decodeIfPresent(GeminiContent.self, forKey: .content)
        finishReason = try container.decodeIfPresent(String.self, forKey: .finishReason)
        index = try container.decodeIfPresent(Int.self, forKey: .index)
    }

    private enum CodingKeys: String, CodingKey {
        case content, finishReason, index
    }
}

/// Content in a Gemini response.
struct GeminiContent: Sendable {
    let parts: [GeminiPart]?
    let role: String?
}

extension GeminiContent: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        parts = try container.decodeIfPresent([GeminiPart].self, forKey: .parts)
        role = try container.decodeIfPresent(String.self, forKey: .role)
    }

    private enum CodingKeys: String, CodingKey {
        case parts, role
    }
}

/// A content part in a Gemini response.
struct GeminiPart: Sendable {
    let text: String?
}

extension GeminiPart: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        text = try container.decodeIfPresent(String.self, forKey: .text)
    }

    private enum CodingKeys: String, CodingKey {
        case text
    }
}

/// Token usage metadata from Gemini.
struct GeminiUsageMetadata: Sendable {
    let promptTokenCount: Int?
    let candidatesTokenCount: Int?
    let totalTokenCount: Int?
}

extension GeminiUsageMetadata: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        promptTokenCount = try container.decodeIfPresent(Int.self, forKey: .promptTokenCount)
        candidatesTokenCount = try container.decodeIfPresent(Int.self, forKey: .candidatesTokenCount)
        totalTokenCount = try container.decodeIfPresent(Int.self, forKey: .totalTokenCount)
    }

    private enum CodingKeys: String, CodingKey {
        case promptTokenCount, candidatesTokenCount, totalTokenCount
    }
}

