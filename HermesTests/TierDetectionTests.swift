//
//  TierDetectionTests.swift
//  HermesTests
//
//  Created for Phase A: Fix Foundations.
//  Updated on 12/02/2026 — Extended cleanupAllKeys() to cover all
//  identifiers that APIStatusManager checks, preventing tier inflation
//  from real keys present on the developer's device Keychain.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Tier Detection Tests

/// Tests for `AppState.detectTier()` — Keychain-based feature tier detection.
///
/// These tests exercise the real Keychain to verify tier determination
/// from API key presence. Each test cleans up after itself.
@Suite("TierDetection")
@MainActor
struct TierDetectionTests {

    // MARK: - Helpers

    /// Cleans up **all** API keys from the Keychain that
    /// `APIStatusManager.refreshAllStatuses()` checks.
    ///
    /// This must cover every identifier that feeds into `effectiveTier`,
    /// including AI providers (Claude, OpenAI, Gemini, Mistral) and
    /// data sources (NewsAPI, Perigon, Finnhub, AlphaVantage, Polygon,
    /// YouTube). Omitting any of these causes tier inflation when real
    /// keys are present on the developer's device.
    private func cleanupAllKeys() async {
        let identifiers: [KeychainService.APIKeyIdentifier] = [
            // AI providers
            .claude, .openAI, .gemini, .mistral,
            // News data sources
            .newsAPI, .perigon,
            // Financial data sources
            .finnhub, .alphaVantage, .polygon,
            // Other data sources
            .youtube
        ]
        for id in identifiers {
            try? await KeychainService.shared.deleteAPIKey(for: id)
        }
    }

    private let testKey = "sk-test-tier-detection-key"

    // MARK: - Tier Detection Logic

    @Test("No keys → Tier 0")
    func tierZeroWithNoKeys() async throws {
        await cleanupAllKeys()

        let state = AppState()
        await state.detectTier()

        #expect(state.currentTier == .tier0)

        await cleanupAllKeys()
    }

    @Test("Claude only → Tier 1")
    func tierOneWithClaudeOnly() async throws {
        await cleanupAllKeys()
        try await KeychainService.shared.storeAPIKey(testKey, for: .claude)

        let state = AppState()
        await state.detectTier()

        #expect(state.currentTier == .tier1)

        await cleanupAllKeys()
    }

    @Test("Claude + NewsAPI → Tier 2")
    func tierTwoWithClaudeAndNewsAPI() async throws {
        await cleanupAllKeys()
        try await KeychainService.shared.storeAPIKey(testKey, for: .claude)
        try await KeychainService.shared.storeAPIKey(testKey, for: .newsAPI)

        let state = AppState()
        await state.detectTier()

        #expect(state.currentTier == .tier2)

        await cleanupAllKeys()
    }

    @Test("Claude + NewsAPI + Finnhub → Tier 3")
    func tierThreeWithFinnhub() async throws {
        await cleanupAllKeys()
        try await KeychainService.shared.storeAPIKey(testKey, for: .claude)
        try await KeychainService.shared.storeAPIKey(testKey, for: .newsAPI)
        try await KeychainService.shared.storeAPIKey(testKey, for: .finnhub)

        let state = AppState()
        await state.detectTier()

        #expect(state.currentTier == .tier3)

        await cleanupAllKeys()
    }

    @Test("Claude + NewsAPI + AlphaVantage → Tier 3")
    func tierThreeWithAlphaVantage() async throws {
        await cleanupAllKeys()
        try await KeychainService.shared.storeAPIKey(testKey, for: .claude)
        try await KeychainService.shared.storeAPIKey(testKey, for: .newsAPI)
        try await KeychainService.shared.storeAPIKey(testKey, for: .alphaVantage)

        let state = AppState()
        await state.detectTier()

        #expect(state.currentTier == .tier3)

        await cleanupAllKeys()
    }

    @Test("NewsAPI without Claude → Tier 0 (Claude is gateway)")
    func newsAPIWithoutClaudeStaysTierZero() async throws {
        await cleanupAllKeys()
        try await KeychainService.shared.storeAPIKey(testKey, for: .newsAPI)

        let state = AppState()
        await state.detectTier()

        #expect(state.currentTier == .tier0)

        await cleanupAllKeys()
    }

    @Test("Tier updates when key is added")
    func tierUpdatesOnKeyAddition() async throws {
        await cleanupAllKeys()

        let state = AppState()
        await state.detectTier()
        #expect(state.currentTier == .tier0)

        try await KeychainService.shared.storeAPIKey(testKey, for: .claude)
        await state.detectTier()
        #expect(state.currentTier == .tier1)

        try await KeychainService.shared.storeAPIKey(testKey, for: .newsAPI)
        await state.detectTier()
        #expect(state.currentTier == .tier2)

        await cleanupAllKeys()
    }

    @Test("Tier downgrades when key is removed")
    func tierDowngradesOnKeyRemoval() async throws {
        await cleanupAllKeys()

        // Set up Tier 2
        try await KeychainService.shared.storeAPIKey(testKey, for: .claude)
        try await KeychainService.shared.storeAPIKey(testKey, for: .newsAPI)

        let state = AppState()
        await state.detectTier()
        #expect(state.currentTier == .tier2)

        // Remove NewsAPI → should drop to Tier 1
        try await KeychainService.shared.deleteAPIKey(for: .newsAPI)
        await state.detectTier()
        #expect(state.currentTier == .tier1)

        // Remove Claude → should drop to Tier 0
        try await KeychainService.shared.deleteAPIKey(for: .claude)
        await state.detectTier()
        #expect(state.currentTier == .tier0)

        await cleanupAllKeys()
    }

    // MARK: - HermesTier Properties

    @Test("HermesTier display names are non-empty")
    func tierDisplayNames() {
        for tier in [HermesTier.tier0, .tier1, .tier2, .tier3] {
            #expect(!tier.displayName.isEmpty)
        }
    }

    @Test("HermesTier ordering is correct")
    func tierOrdering() {
        #expect(HermesTier.tier0 < HermesTier.tier1)
        #expect(HermesTier.tier1 < HermesTier.tier2)
        #expect(HermesTier.tier2 < HermesTier.tier3)
        #expect(HermesTier.tier3 > HermesTier.tier0)
    }

    @Test("HermesTier features array is non-empty")
    func tierFeaturesNotEmpty() {
        for tier in [HermesTier.tier0, .tier1, .tier2, .tier3] {
            #expect(!tier.features.isEmpty)
        }
    }

    @Test("Default tier is .tier0")
    func defaultTierIsTierZero() {
        let state = AppState()
        #expect(state.currentTier == .tier0)
    }
}
