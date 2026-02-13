//
//  AIProviderRegistry.swift
//  Hermes
//
//  Created for Phase 21: Multi-Provider AI Foundation.
//
//  Central hub for AI provider management — selection, fallback,
//  and cost tracking. Persists the user's preferred provider in
//  UserDefaults, provides automatic failover to alternative
//  providers, and tracks per-provider cost metadata.
//
//  - SeeAlso: `AIProvider` for the provider interface
//  - SeeAlso: `SettingsAIProviderSectionView` for the selection UI

import Foundation
import os.log

// MARK: - AI Provider Registry

/// Manages AI provider selection, fallback, and cost tracking.
///
/// The registry:
/// 1. Stores the user's preferred provider (persisted via UserDefaults)
/// 2. Provides automatic fallback when the primary provider fails
/// 3. Tracks per-provider cost metadata for analytics
/// 4. Exposes `complete`/`stream` methods that route through the active provider
///
/// Usage:
/// ```swift
/// let registry = AIProviderRegistry.shared
///
/// // Use the preferred provider (with automatic fallback)
/// let response = try await registry.complete(prompt: myPrompt)
///
/// // Change preferred provider
/// registry.setPreferredProvider(.openAI)
/// ```
///
/// ## Fallback Behavior
///
/// When `complete(prompt:)` is called:
/// 1. Attempts the preferred provider first
/// 2. If it fails (network, auth, etc.), tries remaining configured providers
/// 3. If all fail, throws the original error from the preferred provider
///
/// Fallback order: Claude → OpenAI → Gemini (by `AIProviderID.allCases`)
///
/// - SeeAlso: Foundation Vision §8 — AI Architecture
@MainActor
@Observable
final class AIProviderRegistry {

    // MARK: - Shared Instance

    static let shared = AIProviderRegistry()

    // MARK: - State

    /// The user's currently selected provider.
    private(set) var activeProviderID: AIProviderID

    /// Per-provider cost records for analytics.
    private(set) var costRecords: [AIProviderID: ProviderCostRecord] = [:]

    /// Whether a fallback was used on the last request.
    private(set) var lastUsedFallback: Bool = false

    /// The provider that was actually used on the last request.
    private(set) var lastUsedProviderID: AIProviderID?

    // MARK: - Token Budget

    /// Daily token budget (configurable via Settings).
    /// Default: 500,000 tokens (~$5/day at Claude pricing).
    private static let dailyTokenBudgetKey = "hermes.ai.dailyTokenBudget"
    private static let dailyTokenBudgetDefault = 500_000

    private var dailyTokenBudget: Int {
        let stored = UserDefaults.standard.integer(forKey: Self.dailyTokenBudgetKey)
        return stored > 0 ? stored : Self.dailyTokenBudgetDefault
    }

    /// Tokens consumed so far today.
    private var tokensUsedToday: Int = 0

    /// The date the budget counter was last reset.
    private var budgetResetDate: Date = .distantPast

    /// Remaining tokens available in today's budget.
    var remainingBudget: Int {
        resetBudgetIfNewDay()
        return max(0, dailyTokenBudget - tokensUsedToday)
    }

    // MARK: - Providers

    private let providers: [AIProviderID: any AIProvider]

    // MARK: - Persistence Key

    private static let preferredProviderKey = "hermes.preferred-ai-provider"

    // MARK: - Logger

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "ai-registry")

    // MARK: - Initialization

    init(
        providers: [AIProviderID: any AIProvider]? = nil
    ) {
        // Load saved preference
        let savedID = UserDefaults.standard.string(forKey: Self.preferredProviderKey)
            .flatMap { AIProviderID(rawValue: $0) }

        self.activeProviderID = savedID ?? .claude

        // Initialize providers
        if let providers {
            self.providers = providers
        } else {
            self.providers = [
                .claude: ClaudeProvider(),
                .openAI: OpenAIProvider(),
                .gemini: GeminiProvider()
            ]
        }

        // Initialize cost records
        for id in AIProviderID.allCases {
            costRecords[id] = ProviderCostRecord(providerID: id)
        }
    }

    // MARK: - Provider Selection

    /// Sets the user's preferred AI provider after validating the key.
    ///
    /// Persists the selection to UserDefaults immediately.
    /// Returns `false` if the provider has no configured API key.
    @discardableResult
    func setPreferredProvider(_ id: AIProviderID) async -> Bool {
        // Validate key before switching
        guard await isProviderConfigured(id) else {
            log.warning("Cannot switch to \(id.displayName): no API key configured")
            return false
        }

        activeProviderID = id
        UserDefaults.standard.set(id.rawValue, forKey: Self.preferredProviderKey)
        log.info("AI provider changed to: \(id.displayName)")
        return true
    }

    /// Returns the active provider instance.
    func activeProvider() -> any AIProvider {
        providers[activeProviderID] ?? providers[.claude]!
    }

    /// Returns the provider instance for a specific ID.
    func provider(for id: AIProviderID) -> any AIProvider {
        providers[id] ?? providers[.claude]!
    }

    /// Checks whether a specific provider is configured (has API key).
    func isProviderConfigured(_ id: AIProviderID) async -> Bool {
        guard let provider = providers[id] else { return false }
        return await provider.isConfigured
    }

    // MARK: - Complete (with Fallback + Rate-Limit Retry)

    /// Sends a prompt through the preferred provider, with automatic fallback.
    ///
    /// Rate-limited errors (HTTP 429) are retried with exponential backoff
    /// (up to 3 attempts) before falling back to alternative providers.
    ///
    /// - Parameter prompt: The constructed AI prompt.
    /// - Returns: The AI response.
    /// - Throws: `HermesError` if all providers fail.
    func complete(prompt: AIPrompt) async throws -> AIResponse {
        // Enforce daily token budget
        guard remainingBudget > 0 else {
            log.warning("Daily token budget exhausted")
            throw HermesError.rateLimited(service: "Token Budget", retryAfter: nil)
        }

        let primary = activeProvider()
        lastUsedFallback = false
        lastUsedProviderID = activeProviderID

        // Attempt primary provider with rate-limit retry
        do {
            let response = try await withRateLimitRetry {
                try await primary.complete(prompt: prompt)
            }
            recordCost(usage: response.usage, for: activeProviderID)
            return response
        } catch {
            log.warning(
                "Primary provider \(self.activeProviderID.displayName) failed: \(error.localizedDescription)"
            )

            // Attempt fallback providers
            let fallbackIDs = AIProviderID.availableProviders.filter { $0 != self.activeProviderID }

            for fallbackID in fallbackIDs {
                guard let fallbackProvider = providers[fallbackID],
                      await fallbackProvider.isConfigured else {
                    continue
                }

                do {
                    log.info("Falling back to \(fallbackID.displayName)")
                    let response = try await withRateLimitRetry {
                        try await fallbackProvider.complete(prompt: prompt)
                    }
                    recordCost(usage: response.usage, for: fallbackID)
                    lastUsedFallback = true
                    lastUsedProviderID = fallbackID
                    return response
                } catch {
                    log.warning(
                        "Fallback provider \(fallbackID.displayName) also failed: \(error.localizedDescription)"
                    )
                    continue
                }
            }

            // All providers failed — throw original error
            log.error("All AI providers failed")
            throw error
        }
    }

    // MARK: - Rate-Limit Retry

    /// Retries a closure with exponential backoff when rate-limited.
    ///
    /// - Parameters:
    ///   - maxRetries: Maximum number of retry attempts (default: 3).
    ///   - operation: The async throwing closure to retry.
    /// - Returns: The result of the operation.
    /// - Throws: The last error if all retries are exhausted.
    private func withRateLimitRetry<T>(
        maxRetries: Int = 3,
        operation: () async throws -> T
    ) async throws -> T {
        var lastError: Error?

        for attempt in 0...maxRetries {
            do {
                return try await operation()
            } catch let error as HermesError {
                // Only retry on rate-limit errors
                if case .rateLimited(_, let retryAfter) = error, attempt < maxRetries {
                    let delay = retryAfter ?? pow(2.0, Double(attempt)) // 1s, 2s, 4s
                    log.info(
                        "Rate limited — retrying in \(delay)s (attempt \(attempt + 1)/\(maxRetries))"
                    )
                    try await Task.sleep(for: .seconds(delay))
                    lastError = error
                    continue
                }
                throw error
            }
        }

        throw lastError!
    }

    /// Streams through the preferred provider with fallback support.
    ///
    /// Attempts the primary provider first. If the stream fails *before*
    /// yielding any chunks (e.g., auth error, rate limit), tries the next
    /// configured provider in `availableProviders` order.
    ///
    /// Once chunks begin flowing, the stream commits to that provider —
    /// mid-stream recovery is not possible because partial responses
    /// can't be cleanly merged.
    func stream(prompt: AIPrompt) async -> AsyncThrowingStream<StreamChunk, Error> {
        // Enforce daily token budget
        guard remainingBudget > 0 else {
            log.warning("Daily token budget exhausted for streaming")
            return AsyncThrowingStream { $0.finish(throwing: HermesError.rateLimited(service: "Token Budget", retryAfter: nil)) }
        }

        let primaryProvider = activeProvider()
        let primaryID = activeProviderID
        let allProviders = self.providers
        let registryLog = self.log

        lastUsedFallback = false
        lastUsedProviderID = primaryID

        return AsyncThrowingStream { continuation in
            Task { [weak self] in
                // Build ordered provider list: primary first, then fallbacks
                var providerChain: [(id: AIProviderID, provider: any AIProvider)] = [
                    (id: primaryID, provider: primaryProvider)
                ]
                for fallbackID in AIProviderID.availableProviders where fallbackID != primaryID {
                    if let fallback = allProviders[fallbackID],
                       await fallback.isConfigured {
                        providerChain.append((id: fallbackID, provider: fallback))
                    }
                }

                for (index, entry) in providerChain.enumerated() {
                    let isFallback = index > 0
                    if isFallback {
                        registryLog.info("Stream falling back to \(entry.id.displayName)")
                    }

                    let innerStream = await entry.provider.stream(prompt: prompt)
                    var yieldedAny = false
                    var streamError: Error?

                    do {
                        for try await chunk in innerStream {
                            yieldedAny = true
                            continuation.yield(chunk)
                        }
                        // Stream completed successfully
                        await MainActor.run {
                            self?.lastUsedProviderID = entry.id
                            self?.lastUsedFallback = isFallback
                        }
                        continuation.finish()
                        return
                    } catch {
                        streamError = error
                    }

                    // If chunks were already yielded, we can't fall back —
                    // the consumer has partial data from this provider.
                    if yieldedAny {
                        registryLog.warning(
                            "Stream from \(entry.id.displayName) failed mid-stream after yielding chunks"
                        )
                        continuation.finish(throwing: streamError)
                        return
                    }

                    // No chunks yielded — safe to try next provider
                    registryLog.warning(
                        "Stream from \(entry.id.displayName) failed before yielding: \(streamError?.localizedDescription ?? "unknown")"
                    )
                }

                // All providers exhausted
                registryLog.error("All AI providers failed for streaming")
                continuation.finish(throwing: HermesError.networkUnavailable)
            }
        }
    }

    // MARK: - Cost Tracking

    private func recordCost(usage: TokenUsage, for providerID: AIProviderID) {
        costRecords[providerID]?.record(usage: usage)
        recordUsage(usage.totalTokens)
    }

    /// Records token usage against the daily budget.
    private func resetBudgetIfNewDay() {
        if !Calendar.current.isDateInToday(budgetResetDate) {
            tokensUsedToday = 0
            budgetResetDate = .now
        }
    }

    private func recordUsage(_ tokens: Int) {
        resetBudgetIfNewDay()
        self.tokensUsedToday += tokens
        if self.tokensUsedToday >= self.dailyTokenBudget {
            log.warning("Daily token budget exhausted")
        }
    }

    /// Returns total estimated cost across all providers.
    var totalEstimatedCostUSD: Double {
        costRecords.values.reduce(0) { $0 + $1.estimatedCostUSD }
    }

    /// Returns total request count across all providers.
    var totalRequestCount: Int {
        costRecords.values.reduce(0) { $0 + $1.requestCount }
    }

    /// Resets all cost tracking records.
    func resetCostTracking() {
        for id in AIProviderID.availableProviders {
            costRecords[id] = ProviderCostRecord(providerID: id)
        }
    }
}
