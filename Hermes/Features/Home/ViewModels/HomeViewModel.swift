//
//  HomeViewModel.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import SwiftData
import Observation
import os.log

// MARK: - Trend Topic

/// Lightweight model for a trending topic displayed on the Home view.
///
/// Decoupled from any specific API response — populated from
/// content analysis or AI entity extraction.
struct TrendTopic: Identifiable, Sendable {
    let id = UUID()
    let name: String
    let articleCount: Int
    let sentiment: String
    let icon: String
    let category: String
    var aiSummary: String?

    /// Brief explainer describing this trend (1-2 sentences).
    var description: String?

    /// Lightweight article references associated with this trend.
    /// Used to display articles when the trend card is expanded.
    var associatedArticles: [TrendArticleRef] = []

    init(
        name: String,
        articleCount: Int,
        sentiment: String,
        icon: String,
        category: String = "General",
        aiSummary: String? = nil,
        description: String? = nil,
        associatedArticles: [TrendArticleRef] = []
    ) {
        self.name = name
        self.articleCount = articleCount
        self.sentiment = sentiment
        self.icon = icon
        self.category = category
        self.aiSummary = aiSummary
        self.description = description
        self.associatedArticles = associatedArticles
    }
}

/// Lightweight reference to an article associated with a trend.
/// Avoids holding a direct ContentItem reference (which is not Sendable-safe
/// outside its ModelContext). Contains enough data for display and navigation.
struct TrendArticleRef: Identifiable, Sendable {
    let id: UUID
    let title: String
    let sourceName: String
    let ageDescription: String
}

// MARK: - Home View Model

/// Orchestrates all data for the Home view.
///
/// Fetches content from `ContentService`, generates time-of-day
/// briefings via Claude, extracts AI-powered trend topics, and
/// provides computed section data for each Home view section.
///
/// Conforms to the established ViewModel pattern:
/// - `@Observable` for automatic SwiftUI invalidation
/// - `@MainActor` for safe UI-bound state mutations
/// - All async work via structured concurrency
///
/// - SeeAlso: `ContentService` for the data facade
/// - SeeAlso: `BriefingSession` for time-of-day model
/// - SeeAlso: `BriefingPrompt` for briefing prompt construction
@Observable
@MainActor
final class HomeViewModel {

    // MARK: - Constants

    /// Default watchlist symbols for live market data refresh.
    /// Covers major indices and key tech/AI equities.
    static let defaultMarketSymbols: [(symbol: String, name: String, type: MarketDataType)] = [
        // Major Indices
        (symbol: "SPY", name: "S&P 500 ETF", type: .index),
        (symbol: "QQQ", name: "NASDAQ-100 ETF", type: .index),
        (symbol: "DIA", name: "Dow Jones ETF", type: .index),
        // Key Equities
        (symbol: "AAPL", name: "Apple Inc.", type: .stock),
        (symbol: "MSFT", name: "Microsoft Corp.", type: .stock),
        (symbol: "NVDA", name: "NVIDIA Corp.", type: .stock),
        (symbol: "GOOGL", name: "Alphabet Inc.", type: .stock),
        (symbol: "AMZN", name: "Amazon.com Inc.", type: .stock),
        (symbol: "META", name: "Meta Platforms", type: .stock),
        (symbol: "TSLA", name: "Tesla Inc.", type: .stock),
    ]

    // MARK: - Featured Article Rotation

    /// UserDefaults key for the last featured article rotation timestamp.
    private static let featuredRotationDateKey = "hermes.featured.rotationDate"
    /// UserDefaults key for the last featured article ID.
    private static let featuredItemIDKey = "hermes.featured.itemID"
    /// Rotation interval: refresh the featured article every 2 hours.
    private static let featuredRotationInterval: TimeInterval = 2 * 3600

    // MARK: - State

    /// Whether the initial data load is in progress.
    var isLoading = true

    /// Whether a pull-to-refresh is in progress.
    var isRefreshing = false

    /// Whether the briefing is currently being generated.
    var isBriefingLoading = false

    /// The time-of-day briefing data, nil until generated.
    var morningBriefing: MorningBriefing?

    /// The highest-ranked content item for the hero card.
    var featuredItem: ContentItem?

    /// The next 5 highest-ranked items after the featured item.
    var topReads: [ContentItem] = []

    /// Market data for the snapshot section.
    var marketSnapshot: [MarketData] = []

    /// Trending topics for the spotlight section.
    var trendTopics: [TrendTopic] = []

    /// Error message to display, if any.
    var errorMessage: String?

    // MARK: - Card Expansion

    /// ID of the currently expanded featured card (nil = collapsed).
    var expandedFeaturedItemID: UUID? = nil

    /// ID of the currently expanded top read card (nil = all collapsed).
    var expandedTopReadItemID: UUID? = nil

    /// Whether enrichment is currently loading for an expanded card.
    ///
    /// Shared between featured and top reads — only one card enriches at a time.
    var isEnrichmentLoading = false

    // MARK: - Task Deduplication

    /// In-flight data load task, if any.
    ///
    /// Prevents duplicate `performDataLoad()` calls from `.task` + `.onChange`
    /// racing on launch. Second callers await the existing task's result.
    private var activeDataLoadTask: Task<Void, Never>?

    /// In-flight briefing generation task, if any.
    ///
    /// Prevents duplicate Claude API calls when two concurrent `performDataLoad()`
    /// invocations both reach `generateBriefing()` before the first caches.
    private var activeBriefingTask: Task<Void, Never>?

    /// In-flight enrichment task for card expansion.
    ///
    /// Only one enrichment request runs at a time. Expanding a new card
    /// cancels any previous in-flight enrichment to avoid orphaned tasks
    /// and inconsistent `isEnrichmentLoading` state.
    private var enrichmentTask: Task<Void, Never>?

    /// Toggles expansion state for the featured intelligence card.
    ///
    /// On expand: marks as read, records expansion signal, triggers
    /// enrichment if none is cached (skips podcasts). On collapse:
    /// clears enrichment loading state.
    ///
    /// Mirrors `NewsViewModel.toggleExpand` for behavioral consistency.
    func toggleFeaturedExpand(item: ContentItem, modelContext: ModelContext) {
        if expandedFeaturedItemID == item.id {
            // Collapse — cancel any in-flight enrichment
            expandedFeaturedItemID = nil
            enrichmentTask?.cancel()
            isEnrichmentLoading = false
        } else {
            // Expand — collapse any open top read card for clean UX
            expandedTopReadItemID = nil
            expandedFeaturedItemID = item.id

            // Mark as read (persists via SwiftData)
            if !item.isRead {
                item.isRead = true
                try? modelContext.save()
            }

            // Record expansion signal for personalization
            SignalCollector.recordExpand(item: item, modelContext: modelContext)

            // Trigger enrichment if needed (skip podcasts — they use source description)
            if item.enrichment == nil && item.contentType != .podcast {
                isEnrichmentLoading = true
                enrichmentTask?.cancel()
                enrichmentTask = Task {
                    await loadEnrichment(for: item, modelContext: modelContext)
                    isEnrichmentLoading = false
                }
            }
        }
    }

    /// Toggles expansion state for a top reads card.
    ///
    /// On expand: marks as read, records expansion signal, triggers
    /// enrichment if none is cached (skips podcasts). On collapse:
    /// clears enrichment loading state.
    ///
    /// Mirrors `NewsViewModel.toggleExpand` for behavioral consistency.
    func toggleTopReadExpand(item: ContentItem, modelContext: ModelContext) {
        if expandedTopReadItemID == item.id {
            // Collapse — cancel any in-flight enrichment
            expandedTopReadItemID = nil
            enrichmentTask?.cancel()
            isEnrichmentLoading = false
        } else {
            // Expand — collapse any open featured card for clean UX
            expandedFeaturedItemID = nil
            expandedTopReadItemID = item.id

            // Mark as read (persists via SwiftData)
            if !item.isRead {
                item.isRead = true
                try? modelContext.save()
            }

            // Record expansion signal for personalization
            SignalCollector.recordExpand(item: item, modelContext: modelContext)

            // Trigger enrichment if needed (skip podcasts — they use source description)
            if item.enrichment == nil && item.contentType != .podcast {
                isEnrichmentLoading = true
                enrichmentTask?.cancel()
                enrichmentTask = Task {
                    await loadEnrichment(for: item, modelContext: modelContext)
                    isEnrichmentLoading = false
                }
            }
        }
    }

    // MARK: - Computed

    /// Whether any content is available to display.
    var hasContent: Bool {
        featuredItem != nil || !topReads.isEmpty
    }

    /// Whether market data is available.
    var hasMarketData: Bool {
        !marketSnapshot.isEmpty
    }

    // MARK: - Data Loading

    /// Loads all Home view data on initial appearance.
    ///
    /// Orchestrates parallel fetches for content and market data,
    /// then generates the time-of-day briefing.
    ///
    /// - Parameters:
    ///   - modelContext: The SwiftData context for queries.
    ///   - appState: The shared app state for tier and depth access.
    func loadData(modelContext: ModelContext, appState: AppState) async {
        guard isLoading else { return }

        // Wait for tier detection to complete before loading any data.
        // HermesApp.task runs detectTier() concurrently — without this gate,
        // data loading would proceed with a stale Tier 0 default.
        if !appState.tierResolved {
            Logger.ui.info("HomeViewModel: waiting for tier resolution…")
            await appState.awaitTierResolution()
        }

        Logger.ui.info("HomeViewModel: loading initial data (Tier \(appState.currentTier.rawValue))")

        // Phase 1: Show cached content immediately (if available)
        let hasCachedContent = loadCachedContent(
            modelContext: modelContext,
            appState: appState
        )
        if hasCachedContent {
            Logger.ui.info("HomeViewModel: displaying cached content while refreshing")
            isLoading = false
        }

        // Phase 2: Fetch fresh content in the background
        await performDataLoad(modelContext: modelContext, appState: appState)

        // Only dismiss skeleton if cache didn't already do it
        if !hasCachedContent {
            isLoading = false
        }
    }

    /// Refreshes all Home view data (triggered by pull-to-refresh).
    ///
    /// Clears the current session's briefing cache to force regeneration.
    ///
    /// - Parameters:
    ///   - modelContext: The SwiftData context for queries.
    ///   - appState: The shared app state for tier and depth access.
    func refreshData(modelContext: ModelContext, appState: AppState) async {
        Logger.ui.info("HomeViewModel: refreshing data")
        isRefreshing = true
        defer {
            isRefreshing = false
            HermesDesign.Haptic.success()
        }

        // Clear briefing cache for current session to force regeneration
        BriefingSession.current.clearCache()

        await performDataLoad(modelContext: modelContext, appState: appState)
    }

    // MARK: - Private — Cache-First Loading

    /// Loads previously-persisted content from SwiftData for instant display.
    ///
    /// This method queries the local database for `ContentItem`s and
    /// `MarketData` before any network request, allowing the UI to
    /// render immediately on subsequent launches.
    ///
    /// - Returns: `true` if cached content was found and populated.
    private func loadCachedContent(
        modelContext: ModelContext,
        appState: AppState
    ) -> Bool {
        do {
            let cachedContent = try ContentService.shared.contentItems(
                limit: 20,
                modelContext: modelContext
            )

            guard !cachedContent.isEmpty else {
                Logger.ui.debug("HomeViewModel: no cached content available")
                return false
            }

            // Populate content sections from cache
            let displayContent = cachedContent

            // Select featured article with 2-hour rotation
            featuredItem = selectFeaturedItem(from: displayContent)
            topReads = selectDiverseTopReads(from: displayContent.filter { $0.id != featuredItem?.id })

            // Market data from cache — only use mock at Tier 0
            let market = try ContentService.shared.marketData(modelContext: modelContext)
            if market.isEmpty {
                marketSnapshot = appState.currentTier == .tier0 ? MockDataProvider.marketData() : []
            } else {
                marketSnapshot = market
            }

            // Briefing — tier-aware: preview at Tier 0, loading indicator at Tier 1+.
            // IMPORTANT: Only set preview at Tier 0. At higher tiers we NEVER inject
            // mock data — the real briefing will be generated in performDataLoad().
            if morningBriefing == nil {
                if appState.currentTier == .tier0 {
                    morningBriefing = MorningBriefing.preview
                } else {
                    isBriefingLoading = true
                }
            } else if morningBriefing?.isPreview == true && appState.currentTier >= .tier1 {
                // Tier upgraded since the preview was set (e.g. user added API keys
                // but preview was cached from a previous Tier 0 load). Clear the stale
                // mock briefing and signal that a real one should be generated.
                morningBriefing = nil
                isBriefingLoading = true
            }

            Logger.ui.info("HomeViewModel: loaded \(cachedContent.count) cached items")
            return true
        } catch {
            Logger.ui.warning("HomeViewModel: cache load failed: \(error.localizedDescription)")
            return false
        }
    }

    // MARK: - Private — Core Data Load

    /// Coalescing wrapper for the core data load.
    ///
    /// If a data load is already in flight (e.g., from `.task` racing
    /// `.onChange(of: currentTier)`), the second caller awaits the
    /// existing task's result instead of spawning a duplicate.
    private func performDataLoad(modelContext: ModelContext, appState: AppState) async {
        if let existing = activeDataLoadTask {
            Logger.ui.info("HomeViewModel: data load already in progress — coalescing")
            await existing.value
            return
        }

        let task = Task<Void, Never> { @MainActor in
            await self.executeDataLoad(modelContext: modelContext, appState: appState)
        }
        activeDataLoadTask = task
        await task.value
        activeDataLoadTask = nil
    }

    /// Core data loading logic shared between initial load and refresh.
    private func executeDataLoad(modelContext: ModelContext, appState: AppState) async {
        do {
            // Step 0a: At Tier 1+, clear any residual mock/preview data that may
            // have been set during a previous Tier 0 session. This ensures the UI
            // never shows stale mock data once real API keys are configured.
            if appState.currentTier >= .tier1 {
                if morningBriefing?.isPreview == true {
                    morningBriefing = nil
                    isBriefingLoading = true
                }
            }

            // Step 0b: Purge stale content (>48h old, unsaved) to prevent
            // old dummy/mock items from outranking fresh content.
            if appState.currentTier >= .tier1 {
                let purged = ContentService.shared.purgeStaleContent(modelContext: modelContext)
                if purged > 0 {
                    Logger.ui.info("HomeViewModel: purged \(purged) stale items before fetch")
                }
            }

            // Attempt live content fetch
            let persona = fetchPersona(modelContext: modelContext)
            await ContentService.shared.fetchContent(for: persona, modelContext: modelContext)

            // Query ranked content
            let allContent = try ContentService.shared.contentItems(
                limit: 20,
                modelContext: modelContext
            )

            if allContent.isEmpty {
                // Only fall back to mock data when no AI keys are configured (Tier 0).
                // When AI providers are connected, an empty result means the pipeline
                // returned no items — show empty state rather than misleading mock data.
                if appState.currentTier < .tier1 {
                    loadMockData(appState: appState)
                } else {
                    Logger.ui.warning("HomeViewModel: no live content at Tier \(appState.currentTier.rawValue) — showing empty state")
                }
                return
            }

            // Select featured article with 2-hour rotation
            featuredItem = selectFeaturedItem(from: allContent)
            topReads = selectDiverseTopReads(from: allContent.filter { $0.id != featuredItem?.id })

            // Market data — fetch live data at Tier 3, mock fallback at Tier 0.
            if appState.currentTier >= .tier3 {
                await ContentService.shared.refreshMarketData(
                    symbols: Self.defaultMarketSymbols,
                    modelContext: modelContext
                )
            }
            let market = try ContentService.shared.marketData(modelContext: modelContext)
            if market.isEmpty {
                if appState.currentTier >= .tier1 {
                    marketSnapshot = []
                } else {
                    marketSnapshot = MockDataProvider.marketData()
                }
            } else {
                marketSnapshot = market
            }

            // Generate time-of-day briefing
            await generateBriefing(
                from: allContent,
                appState: appState,
                modelContext: modelContext
            )

            // Calculate trend topics (AI-enhanced at Tier 1+)
            await calculateTrendTopics(
                from: allContent,
                appState: appState,
                modelContext: modelContext
            )

            errorMessage = nil
        } catch {
            Logger.ui.error("HomeViewModel: data load failed: \(error.localizedDescription)")
            if appState.currentTier < .tier1 {
                // Graceful degradation at Tier 0 — load mock data
                loadMockData(appState: appState)
                errorMessage = nil
            } else {
                // At Tier 1+, surface a specific, actionable error message
                if let hermesError = error as? HermesError {
                    errorMessage = UserFacingError.from(hermesError).suggestion
                } else {
                    errorMessage = "Unable to load content. Pull to refresh."
                }
            }
        }
    }

    /// Loads mock data for offline development and preview.
    private func loadMockData(appState: AppState) {
        let mockContent = MockDataProvider.contentItems()
        featuredItem = mockContent.first
        topReads = Array(mockContent.dropFirst().prefix(5))
        marketSnapshot = MockDataProvider.marketData()
        morningBriefing = MorningBriefing.preview
        trendTopics = Self.mockTrendTopics
    }

    /// Fetches the current user persona from SwiftData.
    private func fetchPersona(modelContext: ModelContext) -> UserPersona? {
        let descriptor = FetchDescriptor<UserPersona>()
        return try? modelContext.fetch(descriptor).first
    }

    // MARK: - Top Reads Diversity Selection

    /// Selects top reads with content type diversity enforcement.
    ///
    /// Ensures no more than 2 items of the same content type appear
    /// in the Top Reads section, promoting a balanced mix of news,
    /// analysis, podcasts, etc.
    ///
    /// Algorithm:
    /// 1. Group candidates by content type
    /// 2. Round-robin pick from each type (highest ranked first)
    /// 3. Fill remaining slots with next-best items
    ///
    /// - Parameters:
    ///   - candidates: Ranked content items (excludes featured).
    ///   - maxItems: Maximum items to return (default 5).
    /// - Returns: A diverse selection of top reads.
    private func selectDiverseTopReads(
        from candidates: [ContentItem],
        maxItems: Int = 5
    ) -> [ContentItem] {
        guard !candidates.isEmpty else { return [] }

        let maxPerType = 2

        // Group by content type, preserving rank order within each group
        var buckets: [ContentType: [ContentItem]] = [:]
        for item in candidates {
            buckets[item.contentType, default: []].append(item)
        }

        var selected: [ContentItem] = []
        var selectedIDs = Set<UUID>()
        var typeCount: [ContentType: Int] = [:]

        // Round 1: Pick the top item from each content type (diversity pass)
        for type in buckets.keys.sorted(by: { ($0.rawValue) < ($1.rawValue) }) {
            guard selected.count < maxItems,
                  let topItem = buckets[type]?.first else { continue }
            selected.append(topItem)
            selectedIDs.insert(topItem.id)
            typeCount[type, default: 0] += 1
        }

        // Round 2: Fill remaining slots from ranked order, respecting max-per-type
        if selected.count < maxItems {
            for item in candidates where !selectedIDs.contains(item.id) {
                guard selected.count < maxItems else { break }
                let currentCount = typeCount[item.contentType, default: 0]
                guard currentCount < maxPerType else { continue }
                selected.append(item)
                selectedIDs.insert(item.id)
                typeCount[item.contentType, default: 0] += 1
            }
        }

        // Round 3: If still under limit (all types hit cap), fill with remaining
        if selected.count < maxItems {
            for item in candidates where !selectedIDs.contains(item.id) {
                guard selected.count < maxItems else { break }
                selected.append(item)
                selectedIDs.insert(item.id)
            }
        }

        // Re-sort by original rank (position in candidates array)
        let rankLookup = Dictionary(uniqueKeysWithValues: candidates.enumerated().map { ($1.id, $0) })
        selected.sort { (rankLookup[$0.id] ?? 0) < (rankLookup[$1.id] ?? 0) }

        return selected
    }

    // MARK: - Featured Article Selection

    /// Selects the featured article with a 2-hour rotation cycle.
    ///
    /// On each cycle:
    /// 1. If the rotation period has expired (or no previous selection),
    ///    picks the highest-ranked item that was NOT featured last time
    ///    to ensure users see new content.
    /// 2. If within the rotation window, tries to return the previously
    ///    featured item (if it still exists in the ranked list).
    /// 3. Falls back to the top-ranked item if all else fails.
    ///
    /// Persists the selection to UserDefaults so it survives app restarts
    /// within the rotation window.
    private func selectFeaturedItem(from rankedItems: [ContentItem]) -> ContentItem? {
        guard !rankedItems.isEmpty else { return nil }

        let lastRotation = UserDefaults.standard.object(forKey: Self.featuredRotationDateKey) as? Date
        let lastFeaturedIDString = UserDefaults.standard.string(forKey: Self.featuredItemIDKey)
        let lastFeaturedID = lastFeaturedIDString.flatMap { UUID(uuidString: $0) }

        let needsRotation: Bool
        if let lastRotation {
            needsRotation = Date.now.timeIntervalSince(lastRotation) >= Self.featuredRotationInterval
        } else {
            needsRotation = true
        }

        if !needsRotation, let lastFeaturedID,
           let existing = rankedItems.first(where: { $0.id == lastFeaturedID }) {
            // Within rotation window and previous featured item still exists
            Logger.ui.debug("HomeViewModel: reusing featured article (rotation window active)")
            return existing
        }

        // Time to rotate — pick a different article than last time
        let selected: ContentItem
        if let lastFeaturedID,
           rankedItems.count > 1,
           let alternative = rankedItems.first(where: { $0.id != lastFeaturedID }) {
            // Pick the highest-ranked item that ISN'T the previous featured
            selected = alternative
        } else {
            // No previous featured or only one item — pick the top item
            selected = rankedItems[0]
        }

        // Persist the selection
        UserDefaults.standard.set(Date.now, forKey: Self.featuredRotationDateKey)
        UserDefaults.standard.set(selected.id.uuidString, forKey: Self.featuredItemIDKey)

        Logger.ui.info("HomeViewModel: featured article rotated to '\(selected.title)'")
        return selected
    }

    // MARK: - Briefing Generation

    /// Generates a time-of-day briefing using Claude AI.
    ///
    /// Checks for a cached briefing for the current session first.
    /// Falls back to preview data at Tier 0 or on failure.
    ///
    /// **Reliability:** The actual Claude API call is launched in a
    /// detached task to survive SwiftUI view lifecycle cancellations
    /// (which cause NSURLErrorCancelled / HTTP -999). The detached
    /// task runs independently of the calling `.task` modifier, so
    /// navigating away from HomeView no longer kills the request.
    ///
    /// - Parameters:
    ///   - articles: The articles to synthesize into the briefing.
    ///   - appState: The shared app state for tier and depth.
    ///   - modelContext: The SwiftData context.
    private func generateBriefing(
        from articles: [ContentItem],
        appState: AppState,
        modelContext: ModelContext
    ) async {
        let session = BriefingSession.current

        // Tier 0: No Claude access — use preview
        guard appState.currentTier >= .tier1 else {
            morningBriefing = MorningBriefing.preview
            Logger.ui.info("HomeViewModel: Tier 0 — using preview briefing")
            return
        }

        // Check cache for this session
        if let cachedData = session.cachedBriefingData(),
           let cached = decodeBriefing(from: cachedData) {
            morningBriefing = cached
            Logger.ui.info("HomeViewModel: using cached \(session.displayName) briefing")
            return
        }

        // Dedup: if briefing generation is already in flight, await it
        // instead of issuing a duplicate Claude API call.
        if let existing = activeBriefingTask {
            Logger.ui.info("HomeViewModel: briefing generation in progress — awaiting")
            await existing.value
            return
        }

        // Generate via AI
        isBriefingLoading = true

        let briefingArticles = articles.prefix(10).map { item in
            BriefingArticle(
                title: item.title,
                sourceName: item.sourceName,
                excerpt: item.rawExcerpt,
                publishedAt: item.publishedAt
            )
        }

        let marketSnapshotText = formatMarketSnapshot()

        let persona = fetchPersona(modelContext: modelContext)
        let personaContext = persona.flatMap { PersonaContext.from($0) }

        let prompt = PromptManager.shared.buildPrompt(
            template: .briefing(
                articles: Array(briefingArticles),
                marketSnapshot: marketSnapshotText,
                session: session,
                depth: appState.currentDepthLevel
            ),
            persona: personaContext,
            depth: appState.currentDepthLevel.toContentDepth()
        )

        // Launch the API call in a detached task so it survives SwiftUI
        // view lifecycle cancellations (the root cause of HTTP -999).
        // The detached task captures value-type copies and actor references,
        // then posts results back to @MainActor via the completion handler.
        let maxRetries = 3
        let currentTier = appState.currentTier
        let sessionGreeting = session.greeting

        // Track the overall briefing generation (detached call + result
        // handling) so `activeBriefingTask` dedup works correctly.
        let wrappedTask = Task<Void, Never> { @MainActor [weak self] in
            guard let self else { return }

            // Use a detached task that won't be cancelled when the view disappears
            let briefingTask = Task.detached(priority: .userInitiated) { () -> Result<AIResponse, Error> in
                var lastError: Error?

                for attempt in 0..<maxRetries {
                    do {
                        if attempt > 0 {
                            let delay = pow(2.0, Double(attempt))
                            Logger.ui.info("HomeViewModel: briefing retry #\(attempt) after \(delay)s")
                            try await Task.sleep(for: .seconds(delay))
                        }

                        let response = try await ClaudeService.shared.complete(prompt: prompt)
                        return .success(response)

                    } catch {
                        lastError = error
                        Logger.ui.warning("HomeViewModel: briefing attempt \(attempt + 1)/\(maxRetries) failed: \(error.localizedDescription)")

                        // Don't retry on auth errors or malformed responses
                        if let hermesError = error as? HermesError {
                            switch hermesError {
                            case .apiKeyInvalid, .apiKeyMissing, .apiResponseMalformed:
                                return .failure(error)
                            default:
                                break
                            }
                        }
                    }
                }

                return .failure(lastError ?? HermesError.networkUnavailable)
            }

            // Await the detached task result on the main actor
            let result = await briefingTask.value

            switch result {
            case .success(let response):
                let briefing = self.parseBriefingResponse(response.text, session: session)
                self.morningBriefing = briefing
                self.isBriefingLoading = false

                // Cache for this session
                if let encoded = self.encodeBriefing(briefing) {
                    session.cacheBriefing(encoded)
                }

                Logger.ui.info("HomeViewModel: \(session.displayName) briefing generated (\(response.usage.totalTokens) tokens)")

            case .failure(let error):
                Logger.ui.error("HomeViewModel: briefing generation failed after \(maxRetries) attempts: \(error.localizedDescription)")
                self.isBriefingLoading = false

                if currentTier == .tier0, self.morningBriefing == nil {
                    self.morningBriefing = MorningBriefing.preview
                } else if currentTier >= .tier1 {
                    // At Tier 1+, show a minimal fallback briefing rather than nil
                    // so the banner doesn't disappear entirely.
                    let currentDate = Date.now.formatted(date: .complete, time: .omitted)
                    let fallbackMessage: String
                    if let hermesError = error as? HermesError {
                        fallbackMessage = UserFacingError.from(hermesError).suggestion
                    } else {
                        fallbackMessage = "Your briefing is temporarily unavailable. Pull to refresh to try again."
                    }
                    self.morningBriefing = MorningBriefing(
                        greeting: sessionGreeting,
                        date: currentDate,
                        executiveSummary: fallbackMessage,
                        themes: [],
                        strategicOutlook: ""
                    )
                }
            }
        }

        activeBriefingTask = wrappedTask
        await wrappedTask.value
        activeBriefingTask = nil
    }

    /// Formats market snapshot data into a text summary for prompt injection.
    private func formatMarketSnapshot() -> String? {
        guard !marketSnapshot.isEmpty else { return nil }
        return marketSnapshot.map { data in
            "\(data.symbol): \(data.formattedPrice) (\(data.formattedChange))"
        }.joined(separator: "\n")
    }

    // MARK: - Briefing Parsing

    /// Parses Claude's JSON response into a `MorningBriefing`.
    private func parseBriefingResponse(_ text: String, session: BriefingSession) -> MorningBriefing {
        // Extract JSON from potential markdown code block
        let jsonText = extractJSON(from: text)
        let currentDate = Date.now.formatted(date: .complete, time: .omitted)

        if let data = jsonText.data(using: .utf8),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {

            let executiveSummary = json["executiveSummary"] as? String ?? "Briefing data unavailable."
            let strategicOutlook = json["strategicOutlook"] as? String ?? ""

            var themes: [MorningBriefing.Theme] = []
            if let topThemes = json["topThemes"] as? [[String: Any]] {
                themes = topThemes.compactMap { themeDict in
                    guard let name = themeDict["theme"] as? String,
                          let summary = themeDict["summary"] as? String else { return nil }
                    let sentiment = themeDict["sentiment"] as? String ?? "Neutral"
                    return MorningBriefing.Theme(
                        name: name,
                        summary: summary,
                        sentiment: sentiment
                    )
                }
            }

            return MorningBriefing(
                greeting: session.greeting,
                date: currentDate,
                executiveSummary: executiveSummary,
                themes: themes,
                strategicOutlook: strategicOutlook
            )
        }

        // Fallback: use raw text as summary
        return MorningBriefing(
            greeting: session.greeting,
            date: currentDate,
            executiveSummary: text.prefix(500).description,
            themes: [],
            strategicOutlook: ""
        )
    }

    /// Extracts JSON content from a markdown-wrapped response.
    private func extractJSON(from text: String) -> String {
        if let startRange = text.range(of: "```json"),
           let endRange = text.range(of: "```", range: startRange.upperBound..<text.endIndex) {
            return String(text[startRange.upperBound..<endRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if let startRange = text.range(of: "```"),
           let endRange = text.range(of: "```", range: startRange.upperBound..<text.endIndex) {
            return String(text[startRange.upperBound..<endRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Briefing Caching (Codable)

    /// Encodes a `MorningBriefing` to JSON data for caching.
    private func encodeBriefing(_ briefing: MorningBriefing) -> Data? {
        let dict: [String: Any] = [
            "greeting": briefing.greeting,
            "date": briefing.date,
            "executiveSummary": briefing.executiveSummary,
            "themes": briefing.themes.map { [
                "name": $0.name,
                "summary": $0.summary,
                "sentiment": $0.sentiment
            ] },
            "strategicOutlook": briefing.strategicOutlook
        ]
        return try? JSONSerialization.data(withJSONObject: dict)
    }

    /// Decodes a `MorningBriefing` from cached JSON data.
    private func decodeBriefing(from data: Data) -> MorningBriefing? {
        guard let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let greeting = dict["greeting"] as? String,
              let date = dict["date"] as? String,
              let summary = dict["executiveSummary"] as? String else { return nil }

        let themes: [MorningBriefing.Theme] = (dict["themes"] as? [[String: String]] ?? []).compactMap { t in
            guard let name = t["name"], let summary = t["summary"] else { return nil }
            return MorningBriefing.Theme(name: name, summary: summary, sentiment: t["sentiment"] ?? "Neutral")
        }

        return MorningBriefing(
            greeting: greeting,
            date: date,
            executiveSummary: summary,
            themes: themes,
            strategicOutlook: dict["strategicOutlook"] as? String ?? ""
        )
    }

    // MARK: - AI-Powered Trend Topics

    /// Calculates trend topics from fetched content.
    ///
    /// Two-tier approach:
    /// - **Tier 0 (local):** Title word frequency + bigram extraction
    /// - **Tier 1+ (AI-enhanced):** Claude entity extraction with sentiment
    ///
    /// Results are cached for 6 hours to avoid redundant API calls.
    private func calculateTrendTopics(
        from articles: [ContentItem],
        appState: AppState,
        modelContext: ModelContext
    ) async {
        guard !articles.isEmpty else {
            // Only show mock trends at Tier 0 with no real content.
            // At Tier 1+ an empty article set means the pipeline returned nothing;
            // showing mock trends would be misleading.
            if appState.currentTier == .tier0, trendTopics.isEmpty {
                trendTopics = Self.mockTrendTopics
            }
            return
        }

        // Check AI trend cache (4-hour TTL)
        if appState.currentTier >= .tier1,
           let cachedTrends = loadCachedTrends() {
            trendTopics = cachedTrends
            Logger.ui.info("HomeViewModel: using cached AI trend topics")
            return
        }

        // Tier 1+: AI-enhanced trend extraction
        if appState.currentTier >= .tier1 {
            if let aiTrends = await extractTrendsViaAI(from: articles, modelContext: modelContext) {
                trendTopics = aiTrends
                cacheTrends(aiTrends)
                return
            }
            // AI extraction failed — fall back to local keyword extraction.
            // Logged so developers and telemetry can track AI degradation frequency.
            Logger.ai.info("HomeViewModel: AI trend extraction unavailable — falling back to local extraction")
        }

        // Tier 0: Local keyword extraction
        trendTopics = extractTrendsLocally(from: articles)
    }

    /// Extracts trends using Claude entity extraction and matches
    /// each trend to its associated articles from the source content.
    private func extractTrendsViaAI(
        from articles: [ContentItem],
        modelContext: ModelContext
    ) async -> [TrendTopic]? {
        let sourceArticles = Array(articles.prefix(20))
        let articleSummaries = sourceArticles.enumerated().map { index, item in
            "[\(index)] \(item.title) (\(item.sourceName))"
        }.joined(separator: "\n")

        let prompt = AIPrompt(
            systemPrompt: """
            You are a trend analyst. Extract the top 5 trending themes from the \
            article headlines below. For each theme, provide a brief description \
            explaining the trend and list which article numbers are related. \
            Return JSON only, no markdown.
            """,
            userMessage: """
            ARTICLES:
            \(articleSummaries)

            Return the top 5 themes as JSON:
            [
              {
                "name": "Theme Name (2-4 words)",
                "description": "One sentence explaining this trend and why it matters.",
                "articleCount": <number of articles related>,
                "relatedArticles": [0, 2, 6],
                "sentiment": "Bullish|Bearish|Neutral|Volatile",
                "icon": "<SF Symbol name>"
              }
            ]

            Use these SF Symbols: sparkles, cpu, chart.line.uptrend.xyaxis, \
            chart.line.downtrend.xyaxis, building.2, globe, leaf, \
            exclamationmark.triangle, bolt, shield
            """,
            maxTokens: 768,
            temperature: 0.2,
            operationType: .curation
        )

        do {
            // Detached task to survive SwiftUI view-lifecycle cancellation
            let trendPrompt = prompt
            let apiTask = Task.detached(priority: .userInitiated) { () -> AIResponse in
                try await ClaudeService.shared.complete(prompt: trendPrompt)
            }
            let response = try await apiTask.value
            let jsonText = extractJSON(from: response.text)

            guard let data = jsonText.data(using: .utf8),
                  let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
                return nil
            }

            let topics = array.compactMap { dict -> TrendTopic? in
                guard let name = dict["name"] as? String,
                      let count = dict["articleCount"] as? Int else { return nil }

                // Build associated article references from the related indices
                var articleRefs: [TrendArticleRef] = []
                if let relatedIndices = dict["relatedArticles"] as? [Int] {
                    for idx in relatedIndices {
                        guard idx >= 0, idx < sourceArticles.count else { continue }
                        let article = sourceArticles[idx]
                        articleRefs.append(TrendArticleRef(
                            id: article.id,
                            title: article.title,
                            sourceName: article.sourceName,
                            ageDescription: article.ageDescription
                        ))
                    }
                }

                return TrendTopic(
                    name: name,
                    articleCount: count,
                    sentiment: dict["sentiment"] as? String ?? "Neutral",
                    icon: dict["icon"] as? String ?? "sparkles",
                    description: dict["description"] as? String,
                    associatedArticles: articleRefs
                )
            }

            Logger.ui.info("HomeViewModel: AI extracted \(topics.count) trend topics")
            return topics.isEmpty ? nil : topics
        } catch {
            Logger.ui.error("HomeViewModel: AI trend extraction failed: \(error.localizedDescription)")
            return nil
        }
    }

    /// Extracts trends locally using title word frequency.
    private func extractTrendsLocally(from articles: [ContentItem]) -> [TrendTopic] {
        // Build word frequency from titles
        var wordFrequency: [String: Int] = [:]
        let stopWords: Set<String> = [
            "the", "a", "an", "and", "or", "but", "in", "on", "at", "to",
            "for", "of", "with", "by", "from", "is", "are", "was", "were",
            "be", "been", "being", "have", "has", "had", "do", "does", "did",
            "will", "would", "could", "should", "may", "might", "must", "shall",
            "that", "this", "these", "those", "it", "its", "how", "what",
            "when", "where", "why", "who", "which", "new", "says", "said",
            "as", "not", "no", "more", "than", "over", "into", "after",
            "about", "up", "out", "can", "just", "now", "also", "other"
        ]

        for article in articles {
            let words = article.title.lowercased()
                .components(separatedBy: .alphanumerics.inverted)
                .filter { $0.count > 2 && !stopWords.contains($0) }
            for word in words {
                wordFrequency[word, default: 0] += 1
            }
        }

        // Also build bigrams for multi-word topics
        for article in articles {
            let words = article.title.lowercased()
                .components(separatedBy: .alphanumerics.inverted)
                .filter { $0.count > 2 && !stopWords.contains($0) }
            for i in 0..<max(0, words.count - 1) {
                let bigram = "\(words[i]) \(words[i + 1])"
                wordFrequency[bigram, default: 0] += 1
            }
        }

        // Sort by frequency and take top 5
        let topTerms = wordFrequency
            .filter { $0.value >= 2 }  // At least 2 mentions
            .sorted { $0.value > $1.value }
            .prefix(5)

        guard !topTerms.isEmpty else { return [] }

        return topTerms.map { term, count in
            // Find articles whose title contains this term
            let matchingArticles = articles.filter {
                $0.title.lowercased().contains(term.lowercased())
            }.prefix(5).map { article in
                TrendArticleRef(
                    id: article.id,
                    title: article.title,
                    sourceName: article.sourceName,
                    ageDescription: article.ageDescription
                )
            }

            // Generate a basic description from the matching articles
            let matchingTitles = articles.filter {
                $0.title.lowercased().contains(term.lowercased())
            }.prefix(2).map { $0.title }
            let autoDescription: String
            if let firstTitle = matchingTitles.first {
                autoDescription = "Trending across \(count) articles, including \"\(firstTitle)\"."
            } else {
                autoDescription = "Trending topic discussed in \(count) articles."
            }

            return TrendTopic(
                name: term.capitalized,
                articleCount: count,
                sentiment: "Neutral",
                icon: iconForTerm(term),
                description: autoDescription,
                associatedArticles: Array(matchingArticles)
            )
        }
    }

    /// Maps a keyword to an appropriate SF Symbol.
    private func iconForTerm(_ term: String) -> String {
        let lower = term.lowercased()
        let mapping: [(keywords: [String], icon: String)] = [
            (["ai", "artificial", "intelligence", "machine", "learning", "model"], "sparkles"),
            (["chip", "semiconductor", "gpu", "cpu", "hardware"], "cpu"),
            (["market", "stock", "shares", "trading", "ipo"], "chart.line.uptrend.xyaxis"),
            (["rate", "fed", "central", "bank", "inflation", "monetary"], "chart.line.downtrend.xyaxis"),
            (["energy", "green", "solar", "wind", "climate", "carbon"], "leaf"),
            (["security", "cyber", "privacy", "breach", "hack"], "shield"),
            (["regulation", "law", "policy", "antitrust", "compliance"], "exclamationmark.triangle"),
            (["startup", "venture", "funding", "raise", "acquisition"], "building.2"),
            (["global", "international", "trade", "export", "import"], "globe"),
            (["crypto", "bitcoin", "blockchain", "defi", "web3"], "bolt"),
        ]

        for (keywords, icon) in mapping {
            if keywords.contains(where: { lower.contains($0) }) {
                return icon
            }
        }
        return "newspaper"
    }

    // MARK: - Trend Caching

    private static let trendCacheKey = "hermes.trends.cached"
    private static let trendCacheDateKey = "hermes.trends.date"
    private static let trendCacheTTL: TimeInterval = 6 * 60 * 60 // 6 hours

    private func cacheTrends(_ trends: [TrendTopic]) {
        let dicts: [[String: Any]] = trends.map { topic in
            var dict: [String: Any] = [
                "name": topic.name,
                "articleCount": topic.articleCount,
                "sentiment": topic.sentiment,
                "icon": topic.icon,
                "category": topic.category,
            ]
            if let desc = topic.description { dict["description"] = desc }
            if let summary = topic.aiSummary { dict["aiSummary"] = summary }
            if !topic.associatedArticles.isEmpty {
                dict["associatedArticles"] = topic.associatedArticles.map { [
                    "id": $0.id.uuidString,
                    "title": $0.title,
                    "sourceName": $0.sourceName,
                    "ageDescription": $0.ageDescription,
                ] }
            }
            return dict
        }
        if let data = try? JSONSerialization.data(withJSONObject: dicts) {
            UserDefaults.standard.set(data, forKey: Self.trendCacheKey)
            UserDefaults.standard.set(Date.now, forKey: Self.trendCacheDateKey)
        }
    }

    private func loadCachedTrends() -> [TrendTopic]? {
        guard let date = UserDefaults.standard.object(forKey: Self.trendCacheDateKey) as? Date,
              Date.now.timeIntervalSince(date) < Self.trendCacheTTL,
              let data = UserDefaults.standard.data(forKey: Self.trendCacheKey),
              let array = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return nil
        }

        let topics = array.compactMap { dict -> TrendTopic? in
            guard let name = dict["name"] as? String,
                  let count = dict["articleCount"] as? Int else { return nil }

            // Rebuild associated articles from cache
            var articles: [TrendArticleRef] = []
            if let articleDicts = dict["associatedArticles"] as? [[String: String]] {
                articles = articleDicts.compactMap { aDict in
                    guard let idStr = aDict["id"], let id = UUID(uuidString: idStr),
                          let title = aDict["title"] else { return nil }
                    return TrendArticleRef(
                        id: id,
                        title: title,
                        sourceName: aDict["sourceName"] ?? "",
                        ageDescription: aDict["ageDescription"] ?? ""
                    )
                }
            }

            // Require description to be present — if a cached entry lacks it,
            // the cache was written before we added descriptions, so discard it.
            guard dict["description"] != nil || dict["aiSummary"] != nil else {
                return nil
            }

            return TrendTopic(
                name: name,
                articleCount: count,
                sentiment: dict["sentiment"] as? String ?? "Neutral",
                icon: dict["icon"] as? String ?? "sparkles",
                category: dict["category"] as? String ?? "General",
                aiSummary: dict["aiSummary"] as? String,
                description: dict["description"] as? String,
                associatedArticles: articles
            )
        }
        return topics.isEmpty ? nil : topics
    }

    // MARK: - Enrichment Loading State

    /// Tracks which items are currently being enriched.
    private var enrichingItemIDs = Set<UUID>()

    // MARK: - Enrichment

    /// Loads AI enrichment for a content item on demand.
    ///
    /// Called when a user expands a card without cached enrichment.
    /// Fetches the persona and calls the ContentEnricher service
    /// to generate and cache enrichment data.
    ///
    /// - Parameters:
    ///   - item: The content item to enrich.
    ///   - modelContext: The SwiftData context for persistence.
    ///   - appState: The shared app state for depth level.
    func loadEnrichment(for item: ContentItem, modelContext: ModelContext, appState: AppState? = nil) async {
        // Skip enrichment for non-textual content types (e.g., podcasts)
        guard item.contentType != .podcast else {
            Logger.ui.info("HomeViewModel: skipping enrichment for podcast: \(item.title)")
            return
        }

        guard item.enrichment == nil else {
            Logger.ui.debug("Enrichment already exists for item: \(item.title)")
            return
        }

        guard !enrichingItemIDs.contains(item.id) else {
            Logger.ui.debug("Enrichment already in progress for item: \(item.title)")
            return
        }

        enrichingItemIDs.insert(item.id)
        defer { enrichingItemIDs.remove(item.id) }

        Logger.ui.info("HomeViewModel: requesting enrichment for \(item.title)")

        do {
            let persona = fetchPersona(modelContext: modelContext)
            let depth = appState?.currentDepthLevel ?? .standard

            // Call the ContentEnricher to generate enrichment
            _ = try await ContentEnricher.shared.enrich(
                item: item,
                persona: persona,
                depth: depth,
                modelContext: modelContext
            )

            // Note: The enrichment is persisted via ContentEnricher
            // SwiftUI should automatically update when the @Model changes
            Logger.ui.info("HomeViewModel: enrichment loaded for \(item.title)")
        } catch {
            Logger.ui.error("HomeViewModel: enrichment failed: \(error.localizedDescription)")
            // Don't show error message for content type rejection — it's expected behavior
            if item.contentType != .podcast {
                errorMessage = "Failed to generate AI analysis. Please try again."
            }
        }
    }

    // MARK: - Mock Trend Topics

    static let mockTrendTopics: [TrendTopic] = [
        TrendTopic(name: "AI Regulation", articleCount: 12, sentiment: "Volatile", icon: "exclamationmark.triangle", description: "Growing debate around AI safety standards and regulatory frameworks across major economies."),
        TrendTopic(name: "Rate Decisions", articleCount: 8, sentiment: "Bearish", icon: "chart.line.downtrend.xyaxis", description: "Central banks signal cautious approach to rate adjustments amid mixed economic indicators."),
        TrendTopic(name: "Chip Supply Chain", articleCount: 15, sentiment: "Bullish", icon: "cpu", description: "Semiconductor supply chains stabilize as new fabrication capacity comes online globally."),
        TrendTopic(name: "Green Energy", articleCount: 6, sentiment: "Neutral", icon: "leaf", description: "Renewable energy investments accelerate with policy support and declining technology costs."),
        TrendTopic(name: "Enterprise AI", articleCount: 22, sentiment: "Bullish", icon: "sparkles", description: "Enterprise adoption of AI tools surges as organizations pursue efficiency and competitive advantage."),
    ]
}

