//
//  AIProvider.swift
//  Hermes
//
//  Created for Phase 21: Multi-Provider AI Foundation.
//
//  Defines the abstract AI provider interface that sits above
//  `AIServiceProtocol`. While `AIServiceProtocol` defines the raw
//  complete/stream contract, `AIProvider` adds provider identity,
//  configuration status, and cost metadata — enabling provider
//  selection, fallback, and analytics in `AIProviderRegistry`.
//
//  - SeeAlso: `AIProviderRegistry` for selection and fallback logic
//  - SeeAlso: `AIServiceProtocol` for the underlying interface
//  - SeeAlso: `ClaudeProvider`, `OpenAIProvider`, `GeminiProvider`

import Foundation
import SwiftUI

// MARK: - AI Provider ID

/// Identifies an AI provider for selection, persistence, and analytics.
///
/// Each case corresponds to a concrete `AIProvider` implementation.
/// The raw value is used for `UserDefaults` persistence of the
/// user's preferred provider.
enum AIProviderID: String, Codable, CaseIterable, Sendable {
    /// Anthropic Claude — the primary, most capable provider.
    case claude
    /// OpenAI GPT models (GPT-4o, etc.).
    case openAI
    /// Google Gemini models (Gemini 2.0 Flash, etc.).
    case gemini
    /// Mistral AI models (Mistral Large, etc.).
    /// - Note: Not included in `availableProviders` — no concrete
    ///   `MistralProvider` implementation exists yet.
    case mistral

    /// Providers currently available for user selection and fallback.
    ///
    /// Excludes providers without a concrete implementation.
    /// UI provider lists and fallback chains should use this
    /// instead of `allCases`.
    static let availableProviders: [AIProviderID] = [.claude, .openAI, .gemini]

    /// Human-readable display name for Settings UI.
    var displayName: String {
        switch self {
        case .claude: "Claude"
        case .openAI: "OpenAI"
        case .gemini: "Gemini"
        case .mistral: "Mistral"
        }
    }

    /// The default model identifier for this provider.
    var defaultModel: String {
        switch self {
        case .claude: "claude-sonnet-4-20250514"
        case .openAI: "gpt-4o"
        case .gemini: "gemini-2.0-flash"
        case .mistral: "mistral-large-latest"
        }
    }

    /// Maps to the `KeychainService.APIKeyIdentifier` for this provider.
    var keychainIdentifier: KeychainService.APIKeyIdentifier {
        switch self {
        case .claude: .claude
        case .openAI: .openAI
        case .gemini: .gemini
        case .mistral: .mistral
        }
    }

    /// Brief description of the provider's strengths.
    var subtitle: String {
        switch self {
        case .claude: "Advanced reasoning & analysis"
        case .openAI: "Versatile general-purpose AI"
        case .gemini: "Fast, multimodal AI"
        case .mistral: "Open-weight European AI"
        }
    }

    /// SF Symbol icon for the provider.
    var iconName: String {
        switch self {
        case .claude: "brain.head.profile"
        case .openAI: "sparkles"
        case .gemini: "diamond"
        case .mistral: "wind"
        }
    }

    /// Brand color for the provider's UI representation.
    var brandColor: Color {
        switch self {
        case .claude: Color(red: 0.85, green: 0.65, blue: 0.13)   // Amber/Gold
        case .openAI: Color(red: 0.16, green: 0.65, blue: 0.27)   // Green
        case .gemini: Color(red: 0.25, green: 0.47, blue: 0.85)   // Blue
        case .mistral: Color(red: 0.0, green: 0.75, blue: 0.85)   // Cyan
        }
    }
}

// MARK: - AI Provider Protocol

/// Abstract interface for an AI provider in Hermes.
///
/// Each provider wraps a specific AI service (Claude, OpenAI, Gemini)
/// and exposes it through the same `complete`/`stream` contract defined
/// by `AIServiceProtocol`. The additional metadata (`id`, `displayName`,
/// `isConfigured`) enables `AIProviderRegistry` to manage selection,
/// fallback, and cost tracking.
///
/// Providers must be `Sendable` to support actor-isolated access
/// from any concurrency context.
///
/// Usage:
/// ```swift
/// let provider: any AIProvider = ClaudeProvider()
/// guard await provider.isConfigured else { return }
/// let response = try await provider.complete(prompt: myPrompt)
/// ```
protocol AIProvider: Sendable {

    /// Unique identifier for this provider.
    var id: AIProviderID { get }

    /// Human-readable name (e.g., "Claude (Anthropic)").
    var displayName: String { get }

    /// Whether the provider has a valid API key configured.
    ///
    /// Checks the Keychain asynchronously. Returns `true` if
    /// a key is stored for this provider's identifier.
    var isConfigured: Bool { get async }

    /// Sends a prompt and returns the complete response.
    ///
    /// The provider maps the generic `AIPrompt` to its native
    /// request format, calls the API, and maps the response back
    /// to the shared `AIResponse` type.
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

// MARK: - Provider Cost Tracking

/// Tracks cumulative cost metadata for a single AI provider.
///
/// Used by `AIProviderRegistry` for analytics and future
/// cost dashboard display. Costs are estimated from token counts
/// using provider-specific pricing.
struct ProviderCostRecord: Sendable {
    /// The provider this record tracks.
    let providerID: AIProviderID
    /// Total input tokens consumed.
    var totalInputTokens: Int = 0
    /// Total output tokens consumed.
    var totalOutputTokens: Int = 0
    /// Total number of API requests made.
    var requestCount: Int = 0
    /// Estimated cost in USD (based on published pricing).
    var estimatedCostUSD: Double = 0.0

    /// Updates this record with a new response's token usage.
    mutating func record(usage: TokenUsage) {
        totalInputTokens += usage.inputTokens
        totalOutputTokens += usage.outputTokens
        requestCount += 1
        estimatedCostUSD += Self.estimateCost(
            providerID: providerID,
            inputTokens: usage.inputTokens,
            outputTokens: usage.outputTokens
        )
    }

    /// Estimates USD cost based on provider pricing (approximate).
    private static func estimateCost(
        providerID: AIProviderID,
        inputTokens: Int,
        outputTokens: Int
    ) -> Double {
        let (inputRate, outputRate): (Double, Double) = switch providerID {
        case .claude:
            (3.0 / 1_000_000, 15.0 / 1_000_000)   // Claude Sonnet pricing
        case .openAI:
            (2.5 / 1_000_000, 10.0 / 1_000_000)    // GPT-4o pricing
        case .gemini:
            (0.075 / 1_000_000, 0.30 / 1_000_000)   // Gemini Flash pricing
        case .mistral:
            (2.0 / 1_000_000, 6.0 / 1_000_000)      // Mistral Large pricing
        }
        return Double(inputTokens) * inputRate + Double(outputTokens) * outputRate
    }
}
