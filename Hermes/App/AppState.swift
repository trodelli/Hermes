//
//  AppState.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation
import CoreSpotlight
import Observation
import os

// MARK: - Hermes Tier

/// Defines the feature tier based on configured API keys.
/// Zero-config Tier 0 provides RSS + arXiv feeds only.
/// Higher tiers unlock progressively more data sources and AI features.
enum HermesTier: Int, Comparable, Sendable {
    case tier0 = 0  // No API keys - RSS + arXiv only
    case tier1 = 1  // Anthropic key - AI enrichment
    case tier2 = 2  // + NewsAPI - expanded coverage
    case tier3 = 3  // + Financial APIs - full markets

    // Comparable conformance based on raw Int values.
    static func < (lhs: HermesTier, rhs: HermesTier) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// Human-readable tier name.
    var displayName: String {
        switch self {
        case .tier0: "Zero (No Config)"
        case .tier1: "Tier 1 (Claude)"
        case .tier2: "Tier 2 (News)"
        case .tier3: "Tier 3 (Full)"
        }
    }

    /// Description of what features this tier provides.
    var description: String {
        switch self {
        case .tier0:
            "RSS feeds and arXiv research papers. No API keys required."
        case .tier1:
            "Tier 0 + AI summaries and enrichment via Claude API."
        case .tier2:
            "Tier 1 + expanded news coverage via NewsAPI."
        case .tier3:
            "Tier 2 + full market data and financial APIs."
        }
    }

    /// Array of features available at this tier.
    var features: [String] {
        switch self {
        case .tier0:
            ["RSS Feeds", "arXiv Research Papers", "Manual Content Curation"]
        case .tier1:
            HermesTier.tier0.features + ["AI Summaries", "Content Enrichment", "Industry Analysis"]
        case .tier2:
            HermesTier.tier1.features + ["Expanded News Coverage", "NewsAPI Integration"]
        case .tier3:
            HermesTier.tier2.features + ["Market Data", "Stock Charts", "Financial APIs"]
        }
    }
}

// MARK: - Depth Level

/// Controls the depth of AI-generated content across the application.
/// Users can switch between Brief, Standard, and Deep modes
/// to control information density.
enum DepthLevel: String, CaseIterable, Sendable {
    case brief = "Brief"
    case standard = "Standard"
    case deep = "Deep"

    /// Token budget multiplier for AI enrichment at this depth.
    var tokenMultiplier: Double {
        switch self {
        case .brief: 0.5
        case .standard: 1.0
        case .deep: 2.0
        }
    }

    /// Display name for UI presentation.
    var displayName: String {
        rawValue
    }

    /// Description of what this depth level provides.
    var descriptionText: String {
        switch self {
        case .brief:
            "Essential points only. Quick scanning for time-sensitive executives."
        case .standard:
            "Balanced detail and context. Ideal for daily intelligence consumption."
        case .deep:
            "Comprehensive analysis with supporting data and strategic implications."
        }
    }

    /// Approximate word count range for summaries at this depth.
    var summaryWordRange: ClosedRange<Int> {
        switch self {
        case .brief: 50...100
        case .standard: 150...250
        case .deep: 400...600
        }
    }
}

// MARK: - Tab

/// The five primary navigation tabs in Hermes.
enum Tab: String, CaseIterable, Sendable {
    case home = "Home"
    case news = "News"
    case reports = "Reports"
    case markets = "Markets"
    case trends = "Trends"

    /// SF Symbol name for the tab icon.
    var icon: String {
        switch self {
        case .home: "house"
        case .news: "newspaper"
        case .reports: "doc.text"
        case .markets: "chart.line.uptrend.xyaxis"
        case .trends: "sparkles"
        }
    }

    /// SF Symbol name for the selected tab icon.
    var selectedIcon: String {
        switch self {
        case .home: "house.fill"
        case .news: "newspaper.fill"
        case .reports: "doc.text.fill"
        case .markets: "chart.line.uptrend.xyaxis"
        case .trends: "sparkles"
        }
    }
}

// MARK: - App State

/// Global observable application state.
///
/// `AppState` serves as the single source of truth for app-wide state
/// that affects multiple views. It is injected into the SwiftUI
/// environment at the app root and accessible throughout the view hierarchy.
///
/// Service references will be added as services are built in subsequent phases.
@Observable
@MainActor
final class AppState {

    // MARK: - Shared Services

    /// Voice briefing service — lives on AppState to persist across
    /// view hierarchy re-renders (prevents audio interruption on tab switch).
    let voiceService = VoiceBriefingService()

    // MARK: - Onboarding

    /// Whether the user has completed the onboarding flow.
    /// Persisted via UserDefaults to survive app restarts.
    var isOnboardingComplete: Bool {
        didSet {
            UserDefaults.standard.set(isOnboardingComplete, forKey: "hermes.onboarding.complete")
        }
    }

    // MARK: - User Preferences

    /// The current depth level for AI-generated content.
    /// Persisted via UserDefaults to survive app restarts.
    var currentDepthLevel: DepthLevel = .standard {
        didSet {
            UserDefaults.standard.set(currentDepthLevel.rawValue, forKey: "hermes.depth.level")
        }
    }

    // MARK: - Feature Tier

    /// The current feature tier based on configured API keys.
    ///
    /// Updated asynchronously during app launch via `detectTier()`,
    /// and refreshed whenever API keys are added or removed in Settings.
    /// Defaults to `.tier0` (RSS + arXiv only) until detection completes.
    var currentTier: HermesTier = .tier0

    /// Whether tier detection has completed at least once.
    ///
    /// ViewModels must wait for this flag before loading data to avoid
    /// the race condition where data loads with a stale Tier 0 default
    /// while `detectTier()` is still querying the Keychain.
    var tierResolved: Bool = false

    /// Continuations waiting for tier resolution.
    ///
    /// Populated by `awaitTierResolution()` and drained by `detectTier()`
    /// when tier detection completes. This replaces the 50ms busy-wait
    /// polling pattern with zero-CPU async observation.
    private var tierWaiters: [CheckedContinuation<Void, Never>] = []

    /// Whether any AI provider (Claude, OpenAI, Gemini) has a usable API key.
    ///
    /// Delegates to `APIStatusManager.shared.hasAnyAIProvider`.
    /// Use this to gate AI-dependent features (enrichment, briefing generation,
    /// report generation) without requiring callers to know about specific providers.
    var hasActiveAIProvider: Bool {
        APIStatusManager.shared.hasAnyAIProvider
    }

    // MARK: - Connectivity

    /// Whether the device currently has no network connectivity.
    var isOffline: Bool = false

    // MARK: - Navigation

    /// The currently active tab in the main tab bar.
    var activeTab: Tab = .home

    /// A pending deep link from a notification tap, Spotlight result,
    /// or Shortcut invocation. Views observe this property and navigate
    /// to the specified content when it becomes non-nil.
    ///
    /// After consumption, the view should set this back to `nil`.
    var pendingDeepLink: DeepLink? = nil

    /// A pending article ID to navigate to within the Trends view.
    ///
    /// Set when the user taps an article from an expanded Trend Spotlight
    /// card on the Home view. The Trends view observes this property and
    /// navigates to the article when it becomes non-nil, then resets it.
    var pendingArticleID: UUID? = nil

    /// Topic to pre-populate in Report generation when deep-linking
    /// from Learn More terms. Set when the user taps a Learn More capsule
    /// in any enrichment view; consumed by `ReportsView`, cleared after use.
    ///
    /// Follows the same produce/consume pattern as `pendingArticleID`.
    var pendingReportTopic: String? = nil

    /// Navigates to the Reports tab with a pre-populated topic.
    ///
    /// Creates the intelligence loop: article → enrichment → Learn More
    /// → deep-dive report. Atomically sets both the topic and active tab
    /// for a seamless cross-tab transition.
    ///
    /// - Parameter topic: The topic string to pre-populate in the report input.
    func navigateToReport(topic: String) {
        pendingReportTopic = topic
        activeTab = .reports
    }

    // MARK: - Initialization

    init() {
        // When running UI tests, bypass onboarding so the tab bar is visible
        if ProcessInfo.processInfo.arguments.contains("--uitesting") {
            self.isOnboardingComplete = true
        } else {
            self.isOnboardingComplete = UserDefaults.standard.bool(forKey: "hermes.onboarding.complete")
        }

        // Load saved depth level, defaulting to .standard if not found
        if let savedDepth = UserDefaults.standard.string(forKey: "hermes.depth.level"),
           let depth = DepthLevel(rawValue: savedDepth) {
            self.currentDepthLevel = depth
        } else {
            self.currentDepthLevel = .standard
        }
    }

    // MARK: - Tier Detection

    /// Detects the current feature tier by querying the Keychain for API keys.
    ///
    /// Tier determination follows a progressive unlock model:
    /// - **Tier 0**: No API keys — RSS feeds and arXiv papers only
    /// - **Tier 1**: Claude (Anthropic) key — enables AI summaries and enrichment
    /// - **Tier 2**: Tier 1 + NewsAPI key — expanded news coverage
    /// - **Tier 3**: Tier 2 + financial API key (Finnhub or Alpha Vantage) — full markets
    ///
    /// Delegates to `APIStatusManager` as the single source of truth.
    /// Call this method at app launch and after any API key changes.
    func detectTier() async {
        // Refresh all API statuses via the unified manager
        await APIStatusManager.shared.refreshAllStatuses()

        // Read the computed tier from the unified source of truth
        let detectedTier = APIStatusManager.shared.effectiveTier

        if currentTier != detectedTier {
            currentTier = detectedTier
            Logger.app.info("Tier updated to \(detectedTier.displayName)")
        }

        // Signal that tier detection has completed — resume any
        // ViewModels awaiting this via `awaitTierResolution()`.
        if !tierResolved {
            tierResolved = true
            Logger.app.info("Tier resolved: \(detectedTier.displayName)")

            // Resume all waiters and drain the array
            for waiter in tierWaiters {
                waiter.resume()
            }
            tierWaiters.removeAll()
        }
    }

    /// Suspends until tier detection completes, with a safety timeout.
    ///
    /// Uses `CheckedContinuation` for zero-CPU waiting — the caller
    /// is resumed immediately when `detectTier()` sets `tierResolved`.
    /// A timeout ensures we never hang indefinitely if tier detection
    /// is blocked (e.g., Keychain query hung).
    ///
    /// - Parameter timeout: Maximum time to wait before proceeding.
    func awaitTierResolution(timeout: Duration = .seconds(3)) async {
        if tierResolved { return }

        // Start a timeout task that will force-resolve if detection hangs.
        // This fires detectTier's waiter drain logic by setting tierResolved.
        let timeoutTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: timeout)
            guard let self, !self.tierResolved else { return }
            Logger.app.warning("Tier resolution timed out — proceeding with Tier \(self.currentTier.rawValue)")
            self.tierResolved = true
            for waiter in self.tierWaiters {
                waiter.resume()
            }
            self.tierWaiters.removeAll()
        }

        await withCheckedContinuation { continuation in
            if tierResolved {
                // Race: resolved between the outer check and here
                continuation.resume()
                return
            }
            tierWaiters.append(continuation)
        }

        timeoutTask.cancel()
    }

    // MARK: - Deep Link Handling

    /// Routes a deep link by updating the active tab and setting
    /// the pending deep link for the target view to consume.
    ///
    /// - Parameter deepLink: The navigation intent to handle.
    func handleDeepLink(_ deepLink: DeepLink) {
        activeTab = deepLink.targetTab
        pendingDeepLink = deepLink
    }

    /// Clears the pending deep link after it has been consumed by a view.
    func consumeDeepLink() {
        pendingDeepLink = nil
    }

    // MARK: - Spotlight Activity Handling

    /// Routes a Spotlight search result tap to the correct in-app content.
    ///
    /// Called from `HermesApp.onContinueUserActivity(_:)` when the user
    /// taps a Spotlight result indexed by `SpotlightIndexer`.
    ///
    /// - Parameter activity: The `NSUserActivity` from Spotlight.
    func handleSpotlightActivity(_ activity: NSUserActivity) {
        guard activity.activityType == CSSearchableItemActionType,
              let identifier = activity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
              let contentId = UUID(uuidString: identifier) else {
            return
        }

        let deepLink = DeepLink(targetTab: .news, contentId: contentId)
        handleDeepLink(deepLink)
    }
}

