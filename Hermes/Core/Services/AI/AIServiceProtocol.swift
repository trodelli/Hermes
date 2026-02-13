//
//  AIServiceProtocol.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation

// MARK: - AI Service Protocol

/// Contract for AI service implementations.
///
/// Defines the interface for all AI operations in Hermes,
/// enabling dependency injection and testability. The primary
/// implementation is `ClaudeService`.
///
/// Usage:
/// ```swift
/// let service: any AIServiceProtocol = ClaudeService.shared
/// let response = try await service.complete(prompt: myPrompt)
/// ```
///
/// - SeeAlso: `ClaudeService` for production implementation
/// - SeeAlso: Technical Architecture Document §7
protocol AIServiceProtocol: Sendable {

    /// Sends a prompt and returns the complete response.
    ///
    /// - Parameter prompt: The constructed AI prompt.
    /// - Returns: The AI response with text and usage metadata.
    /// - Throws: `HermesError` for API, network, or parsing failures.
    func complete(prompt: AIPrompt) async throws -> AIResponse

    /// Sends a prompt and streams the response incrementally.
    ///
    /// - Parameter prompt: The constructed AI prompt.
    /// - Returns: An async stream of text deltas as they arrive.
    func stream(prompt: AIPrompt) async -> AsyncThrowingStream<StreamChunk, Error>
}

// MARK: - AI Prompt

/// A fully constructed prompt ready to send to an AI service.
///
/// Created by `PromptManager` from a template + persona context.
/// Encapsulates all parameters needed for the API call.
struct AIPrompt: Sendable {

    /// System-level instructions (persona, rules, formatting).
    let systemPrompt: String

    /// The user-facing message content.
    let userMessage: String

    /// Model identifier override (defaults to `AppConstants`).
    let model: String

    /// Maximum tokens to generate.
    let maxTokens: Int

    /// Temperature (0.0–1.0). Lower = more deterministic.
    let temperature: Double?

    /// The operation type for token tracking.
    let operationType: AIOperationType

    // MARK: Initialization

    nonisolated init(
        systemPrompt: String,
        userMessage: String,
        model: String = "claude-sonnet-4-20250514",
        maxTokens: Int = 4096,
        temperature: Double? = nil,
        operationType: AIOperationType = .enrichment
    ) {
        self.systemPrompt = systemPrompt
        self.userMessage = userMessage
        self.model = model
        self.maxTokens = maxTokens
        self.temperature = temperature
        self.operationType = operationType
    }
}

// MARK: - AI Response

/// The result of a completed (non-streaming) AI operation.
struct AIResponse: Sendable {

    /// The generated text content.
    let text: String

    /// Token usage for this operation.
    let usage: TokenUsage

    /// The model that generated this response.
    let model: String

    /// Why the model stopped generating.
    let stopReason: StopReason?

    /// Whether the response was truncated (hit max_tokens).
    nonisolated var isTruncated: Bool {
        stopReason == .maxTokens
    }
}

// MARK: - Stream Chunk

/// A chunk of streaming AI output.
struct StreamChunk: Sendable {

    /// The text fragment.
    let text: String

    /// Token usage (only present in the final chunk).
    let usage: TokenUsage?

    /// Whether this is the final chunk.
    let isComplete: Bool
}

// MARK: - Token Usage

/// Normalized token usage across AI providers.
struct TokenUsage: Sendable {
    let inputTokens: Int
    let outputTokens: Int

    nonisolated var totalTokens: Int {
        inputTokens + outputTokens
    }

    /// Creates usage from a Claude API response.
    nonisolated init(from claudeUsage: ClaudeUsage) {
        self.inputTokens = claudeUsage.inputTokens
        self.outputTokens = claudeUsage.outputTokens
    }

    nonisolated init(inputTokens: Int = 0, outputTokens: Int = 0) {
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
    }
}

// MARK: - AI Operation Type

/// Categories of AI operations for token tracking and analytics.
enum AIOperationType: String, Sendable, CaseIterable {
    /// Content enrichment (summary, insights, takeaways).
    case enrichment
    /// Morning/evening briefing generation.
    case briefing
    /// On-demand report generation.
    case report
    /// Content curation and relevance scoring.
    case curation
    /// "Learn More" term explanation.
    case explainer
}
