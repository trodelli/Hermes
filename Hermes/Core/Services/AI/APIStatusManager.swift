//
//  APIStatusManager.swift
//  Hermes
//
//  Created for Phase 1: AI Pipeline Foundation.
//
//  Unified source of truth for all API provider statuses.
//  Consolidates key-present checks (from KeychainService),
//  provider configuration (from AIProviderRegistry), and
//  tier computation into a single observable object that
//  the entire UI can depend on without duplication.
//
//  - SeeAlso: `AIProviderRegistry` for provider selection/fallback
//  - SeeAlso: `KeychainService` for raw key storage
//  - SeeAlso: `AppState.detectTier()` which delegates here

import Foundation
import os.log

// MARK: - Provider Status

/// Status of a single API provider's configuration and health.
enum ProviderStatus: Sendable, Equatable {
    /// No API key stored in the Keychain.
    case notConfigured
    /// API key exists but has not been validated.
    case configured
    /// A validation request is in progress.
    case validating
    /// API key has been validated successfully.
    case healthy
    /// Validation failed with a reason.
    case error(String)

    /// Whether this status indicates a usable provider.
    var isUsable: Bool {
        switch self {
        case .configured, .healthy: true
        default: false
        }
    }

    /// Human-readable description for UI display.
    var displayText: String {
        switch self {
        case .notConfigured: "Not Configured"
        case .configured: "Configured"
        case .validating: "Validating…"
        case .healthy: "Connected"
        case .error(let reason): "Error: \(reason)"
        }
    }

    /// SF Symbol icon name for UI display.
    var iconName: String {
        switch self {
        case .notConfigured: "circle.dashed"
        case .configured: "circle.fill"
        case .validating: "arrow.trianglehead.2.clockwise"
        case .healthy: "checkmark.circle.fill"
        case .error: "exclamationmark.triangle.fill"
        }
    }
}

// MARK: - Data Source Status

/// Status of a non-AI data source API (NewsAPI, Finnhub, etc.).
struct DataSourceStatus: Sendable, Equatable {
    let identifier: KeychainService.APIKeyIdentifier
    let displayName: String
    var status: ProviderStatus
}

// MARK: - API Status Manager

/// Unified, observable source of truth for all API provider statuses.
///
/// Replaces the scattered key-checking logic across `AppState.detectTier()`,
/// `AIProviderRegistry.isProviderConfigured()`, and `APIKeyManagementView`.
///
/// Views observe this object to render consistent status indicators —
/// a single provider is never simultaneously "connected" in Settings
/// and "not configured" in the Home view.
///
/// ```
/// ┌──────────────────────────────────────────────────┐
/// │              API STATUS MANAGER                   │
/// │           (single source of truth)                │
/// │                                                   │
/// │  providerStatuses  ──→ AI provider status map    │
/// │  dataSourceStatuses ──→ data source status list  │
/// │  effectiveTier      ──→ computed HermesTier      │
/// │                                                   │
/// │  refreshAllStatuses() ──→ queries Keychain       │
/// │  refreshStatus(for:)  ──→ updates one provider   │
/// └──────────────────────────────────────────────────┘
/// ```
@Observable
@MainActor
final class APIStatusManager {

    // MARK: - Shared Instance

    static let shared = APIStatusManager()

    // MARK: - State

    /// Status of each AI provider (Claude, OpenAI, Gemini).
    private(set) var providerStatuses: [AIProviderID: ProviderStatus] = [:]

    /// Status of data source APIs (NewsAPI, financial APIs, etc.).
    private(set) var dataSourceStatuses: [DataSourceStatus] = []

    /// Whether a full status refresh is in progress.
    private(set) var isRefreshing: Bool = false

    // MARK: - Logger

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "api-status")

    // MARK: - Initialization

    private init() {
        // Initialize all AI provider statuses as not configured
        for id in AIProviderID.allCases {
            providerStatuses[id] = .notConfigured
        }

        // Initialize data source statuses
        dataSourceStatuses = [
            DataSourceStatus(
                identifier: .newsAPI,
                displayName: "NewsAPI",
                status: .notConfigured
            ),
            DataSourceStatus(
                identifier: .finnhub,
                displayName: "Finnhub",
                status: .notConfigured
            ),
            DataSourceStatus(
                identifier: .alphaVantage,
                displayName: "Alpha Vantage",
                status: .notConfigured
            ),
            DataSourceStatus(
                identifier: .perigon,
                displayName: "Perigon",
                status: .notConfigured
            ),
            DataSourceStatus(
                identifier: .polygon,
                displayName: "Polygon",
                status: .notConfigured
            ),
            DataSourceStatus(
                identifier: .youtube,
                displayName: "YouTube",
                status: .notConfigured
            ),
        ]
    }

    // MARK: - Computed Properties

    /// The effective Hermes tier based on validated provider statuses.
    ///
    /// Uses the same progression rules as `AppState.detectTier()`,
    /// but derived from the cached statuses rather than querying
    /// the Keychain every time.
    var effectiveTier: HermesTier {
        // Any AI provider (Claude, OpenAI, Gemini, Mistral) qualifies for Tier 1+
        let hasAI = hasAnyAIProvider
        let newsAPIUsable = dataSourceStatus(for: .newsAPI)?.isUsable ?? false
        let perigonUsable = dataSourceStatus(for: .perigon)?.isUsable ?? false
        let finnhubUsable = dataSourceStatus(for: .finnhub)?.isUsable ?? false
        let alphaVantageUsable = dataSourceStatus(for: .alphaVantage)?.isUsable ?? false
        let polygonUsable = dataSourceStatus(for: .polygon)?.isUsable ?? false
        let hasNews = newsAPIUsable || perigonUsable
        let hasFinance = finnhubUsable || alphaVantageUsable || polygonUsable

        if hasAI && hasNews && hasFinance {
            return .tier3
        } else if hasAI && hasNews {
            return .tier2
        } else if hasAI {
            return .tier1
        } else {
            return .tier0
        }
    }

    /// Whether any AI provider is configured and usable.
    var hasAnyAIProvider: Bool {
        providerStatuses.values.contains { $0.isUsable }
    }

    /// The active AI provider's status.
    var activeProviderStatus: ProviderStatus {
        let activeID = AIProviderRegistry.shared.activeProviderID
        return providerStatuses[activeID] ?? .notConfigured
    }

    // MARK: - Status Refresh

    /// Refreshes all provider and data source statuses from the Keychain.
    ///
    /// Call this at app launch and after any API key addition/removal.
    func refreshAllStatuses() async {
        isRefreshing = true

        let keychain = KeychainService.shared

        // Refresh AI providers
        for id in AIProviderID.allCases {
            let hasKey = await keychain.hasAPIKey(for: id.keychainIdentifier)
            providerStatuses[id] = hasKey ? .configured : .notConfigured
        }

        // Refresh data sources
        for index in dataSourceStatuses.indices {
            let hasKey = await keychain.hasAPIKey(for: dataSourceStatuses[index].identifier)
            dataSourceStatuses[index].status = hasKey ? .configured : .notConfigured
        }

        isRefreshing = false
        log.info("API statuses refreshed. Effective tier: \(self.effectiveTier.displayName)")
    }

    /// Refreshes the status for a single API key identifier.
    ///
    /// Used after adding/removing a specific key in Settings.
    func refreshStatus(for identifier: KeychainService.APIKeyIdentifier) async {
        let keychain = KeychainService.shared
        let hasKey = await keychain.hasAPIKey(for: identifier)
        let status: ProviderStatus = hasKey ? .configured : .notConfigured

        // Check if it's an AI provider
        if let providerID = AIProviderID.allCases.first(where: { $0.keychainIdentifier == identifier }) {
            providerStatuses[providerID] = status
        }

        // Check if it's a data source
        if let index = dataSourceStatuses.firstIndex(where: { $0.identifier == identifier }) {
            dataSourceStatuses[index].status = status
        }

        log.info("Status refreshed for \(identifier.rawValue): \(status.displayText)")
    }

    /// Marks a provider as having a validation error.
    ///
    /// Called when an API request fails with an authentication error,
    /// indicating the stored key may be invalid.
    func markProviderError(_ id: AIProviderID, reason: String) {
        providerStatuses[id] = .error(reason)
        log.warning("Provider \(id.displayName) marked as error: \(reason)")
    }

    /// Marks a provider as healthy after a successful API call.
    func markProviderHealthy(_ id: AIProviderID) {
        if providerStatuses[id] == .configured {
            providerStatuses[id] = .healthy
        }
    }

    // MARK: - Helpers

    /// Returns the status of a specific data source identifier.
    private func dataSourceStatus(for identifier: KeychainService.APIKeyIdentifier) -> ProviderStatus? {
        dataSourceStatuses.first { $0.identifier == identifier }?.status
    }
}
