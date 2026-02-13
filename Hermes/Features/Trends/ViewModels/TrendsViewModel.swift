//
//  TrendsViewModel.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import SwiftData
import Observation
import os.log

// MARK: - Trend Category

/// Content categories for the Trends feed.
///
/// Each category maps to a set of content types and visual treatments,
/// driving the filter pills at the top of the Trends view and the
/// category badges on individual cards.
enum TrendCategory: String, CaseIterable, Sendable, Identifiable {
    case all
    case aiProducts = "ai_products"
    case research
    case media
    case viralTrends = "viral_trends"
    case productLaunches = "product_launches"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .all: "All"
        case .aiProducts: "AI Products"
        case .research: "Research"
        case .media: "Media"
        case .viralTrends: "Viral Trends"
        case .productLaunches: "Product Launches"
        }
    }

    /// SF Symbol for category badge and filter pill.
    var icon: String {
        switch self {
        case .all: "sparkles"
        case .aiProducts: "cpu"
        case .research: "flask"
        case .media: "play.rectangle"
        case .viralTrends: "flame"
        case .productLaunches: "shippingbox"
        }
    }

    /// Tint color for the category badge background.
    var tintColor: String {
        switch self {
        case .all: "HermesAmber"
        case .aiProducts: "HermesTier4Blue"
        case .research: "HermesTier3Bronze"
        case .media: "HermesTier1Gold"
        case .viralTrends: "HermesAmber"
        case .productLaunches: "HermesTier2Silver"
        }
    }
}

// MARK: - Trend Card Variant

/// Visual variant for trend cards in the masonry layout.
///
/// Defines three layout roles that create the visual rhythm of the
/// Trends feed: full-width hero, half-width grid, and full-width
/// compact banner.
enum TrendCardVariant: Sendable {
    /// Full-width card with prominent hero image and full content stack.
    /// Used for featured/lead items in the layout rhythm.
    case large

    /// Half-width card for two-column grid rows.
    /// Displays square image (when available) or text-only layout.
    case half

    /// Full-width compact card with horizontal layout.
    /// Lighter visual weight than .large — used for breathing room in the feed.
    case banner
}

// MARK: - Category Keywords

/// Keyword sets for semantic category assignment.
///
/// Used by `TrendsViewModel.assignCategory(for:)` to classify
/// `.news` and ambiguous content types into trend categories
/// based on title and excerpt signals.
private enum CategoryKeywords {
    static let productLaunch: Set<String> = [
        "launch", "release", "unveil", "introduce", "announce",
        "new product", "now available", "rolls out", "debuts",
        "ships", "generally available", "public preview"
    ]
    static let research: Set<String> = [
        "study", "paper", "researchers", "findings", "breakthrough",
        "experiment", "peer-reviewed", "journal", "preprint",
        "arxiv", "published in", "scientists"
    ]
    static let media: Set<String> = [
        "video", "interview", "podcast", "watch", "listen",
        "documentary", "series", "episode", "streaming", "youtube"
    ]
    static let aiProduct: Set<String> = [
        "app", "tool", "platform", "model", "api", "sdk",
        "framework", "update", "version", "feature", "integration",
        "plugin", "extension", "service"
    ]
}

// MARK: - Trends View Model

/// Orchestrates data for the Trends view.
///
/// Manages trend content loading, category filtering, search,
/// card variant assignment, and expansion state. The Trends feed
/// is the most visual and dynamic content surface in Hermes — a
/// curated social-style feed rather than a structured news stream.
///
/// - SeeAlso: `TrendsFeedView` for layout rendering
/// - SeeAlso: UI/UX Design Document §13 — Trends View
@Observable
@MainActor
final class TrendsViewModel {

    // MARK: - Dependencies

    /// App-wide state for tier detection.
    private let appState: AppState

    // MARK: - State

    /// All loaded trend items (unfiltered).
    var trendItems: [ContentItem] = []

    /// Cached category assignment for each content item.
    ///
    /// Populated during content load via `assignCategory(for:)`. Each item
    /// receives exactly one category — no overlapping sets.
    private var categoryAssignments: [UUID: TrendCategory] = [:]

    /// ID of the currently expanded card (nil = all collapsed).
    var expandedItemID: UUID?

    /// Currently selected category filter.
    var selectedCategory: TrendCategory = .all

    /// Whether the initial data load is in progress.
    var isLoading = true

    /// Whether a pull-to-refresh is in progress.
    var isRefreshing = false

    /// Search text filter.
    var searchText = ""

    /// Whether enrichment is loading for the expanded item.
    var isEnrichmentLoading = false

    /// Error message, if any.
    var errorMessage: String?



    // MARK: - Initialization

    init(appState: AppState = AppState()) {
        self.appState = appState
    }

    /// Active enrichment task handle for cancellation.
    private var enrichmentTask: Task<Void, Never>?

    /// Callback invoked when the user taps an arXiv research item,
    /// signaling the parent to switch to the Research tab.
    var onRouteToResearch: ((ContentItem) -> Void)?

    // MARK: - Computed

    /// Filtered items based on selected category and search text.
    ///
    /// Category filtering uses the cached `categoryAssignments` — each item
    /// has exactly one assigned category, ensuring badge/filter consistency.
    /// Items are already sorted by relevance when loaded from ContentService.
    var filteredItems: [ContentItem] {
        var items = trendItems

        // Apply category filter via cached assignments
        if selectedCategory != .all {
            items = items.filter { categoryAssignments[$0.id] == selectedCategory }
        }

        // Apply search filter
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            items = items.filter {
                $0.title.lowercased().contains(query) ||
                $0.sourceName.lowercased().contains(query) ||
                $0.rawExcerpt.lowercased().contains(query)
            }
        }

        return items
    }

    /// Whether any content is available to display.
    var hasContent: Bool {
        !filteredItems.isEmpty
    }

    // MARK: - Category Assignment

    /// Returns the trend category assigned to an item.
    ///
    /// Reads from the cached `categoryAssignments` populated during content load.
    /// Falls back to computing the category on-the-fly if no cached assignment
    /// exists (e.g., in unit tests or for items not yet loaded).
    func trendCategory(for item: ContentItem) -> TrendCategory {
        categoryAssignments[item.id] ?? assignCategory(for: item)
    }

    /// Checks if an item originates from arXiv and should route to Research tab on tap.
    func isArXivContent(_ item: ContentItem) -> Bool {
        item.sourceURL.host()?.contains("arxiv.org") == true ||
        item.sourceName.lowercased().contains("arxiv")
    }

    /// Handles tap on an arXiv item — routes to Research tab via callback.
    func handleArXivRoute(_ item: ContentItem) {
        guard isArXivContent(item) else { return }
        onRouteToResearch?(item)
    }

    // MARK: - Data Loading

    /// Loads content on initial appearance.
    func loadContent(modelContext: ModelContext) async {
        guard isLoading else { return }
        Logger.ui.info("TrendsViewModel: loading initial content")

        await performContentLoad(modelContext: modelContext)
        isLoading = false
    }

    /// Refreshes content on pull-to-refresh.
    func refreshContent(modelContext: ModelContext) async {
        Logger.ui.info("TrendsViewModel: refreshing content")
        isRefreshing = true
        defer {
            isRefreshing = false
            HermesDesign.Haptic.success()
        }

        await performContentLoad(modelContext: modelContext)
    }

    // MARK: - Card Expansion

    /// Toggles expansion state for a content item.
    ///
    /// If the item has no enrichment yet, triggers on-demand
    /// enrichment via `ContentService`.
    func toggleExpand(item: ContentItem, modelContext: ModelContext) {
        if expandedItemID == item.id {
            expandedItemID = nil
            isEnrichmentLoading = false
        } else {
            expandedItemID = item.id

            // Record expansion signal
            SignalCollector.recordExpand(item: item, modelContext: modelContext)

            // Trigger enrichment if needed (skip podcasts — they use source description)
            if item.enrichment == nil && item.contentType != .podcast {
                isEnrichmentLoading = true
                enrichmentTask?.cancel()
                enrichmentTask = Task {
                    await requestEnrichment(for: item, modelContext: modelContext)
                    enrichmentTask = nil
                }
            }
        }
    }

    // MARK: - Private

    /// Core content loading — fetches from ContentService or mock data,
    /// then sorts by relevance score for the trend feed.
    ///
    /// After loading, assigns a `TrendCategory` to each item via the
    /// semantic heuristic, populating `categoryAssignments`.
    private func performContentLoad(modelContext: ModelContext) async {
        do {
            let persona = fetchPersona(modelContext: modelContext)
            await ContentService.shared.fetchContent(for: persona, modelContext: modelContext)

            let allContent = try ContentService.shared.contentItems(
                limit: 50,
                modelContext: modelContext
            )

            if allContent.isEmpty, appState.currentTier == .tier0 {
                // Fall back to mock trend data at Tier 0 only (demo mode)
                trendItems = MockDataProvider.trendItems()
            } else {
                // Items are already sorted by relevance from ContentService
                trendItems = allContent
            }

            // Assign categories using semantic heuristic
            populateCategoryAssignments()

            errorMessage = nil
        } catch {
            Logger.ui.error("TrendsViewModel: content load failed: \(error.localizedDescription)")
            if appState.currentTier == .tier0 {
                trendItems = MockDataProvider.trendItems()
            }
            // Assign categories even for fallback mock data
            populateCategoryAssignments()
            errorMessage = "Unable to load trends: \(error.localizedDescription)"
        }
    }

    /// Populates `categoryAssignments` for all loaded trend items.
    private func populateCategoryAssignments() {
        categoryAssignments = [:]
        for item in trendItems {
            categoryAssignments[item.id] = assignCategory(for: item)
        }
    }

    // MARK: - Semantic Category Assignment

    /// Assigns a single `TrendCategory` to a content item using a multi-signal heuristic.
    ///
    /// The heuristic evaluates signals in priority order:
    /// 1. **Source-based rules** (highest confidence): arXiv, ProductHunt, podcast, etc.
    /// 2. **Content-type + keyword heuristic**: tech → AI Products, analysis + launch keywords → launches, etc.
    /// 3. **Keyword-based fallback** for `.news` items: scans title/excerpt against keyword sets.
    /// 4. **Default**: `.viralTrends` for unclassified items.
    ///
    /// Each item receives exactly one category — no overlapping sets.
    ///
    /// - SeeAlso: TRENDS_VIEW_MASONRY_GRID_IMPLEMENTATION_PLAN §6.2
    private func assignCategory(for item: ContentItem) -> TrendCategory {
        let text = (item.title + " " + item.rawExcerpt).lowercased()

        // 1. Source-based rules (highest confidence)
        if item.sourceURL.host()?.contains("arxiv.org") == true {
            return .research
        }
        if item.sourceURL.host()?.contains("producthunt.com") == true {
            return .productLaunches
        }
        if item.contentType == .podcast {
            return .media
        }
        if item.contentType == .research {
            return .research
        }
        if item.contentType == .earnings {
            return .productLaunches
        }

        // 2. Content-type + keyword heuristic
        switch item.contentType {
        case .tech:
            return .aiProducts

        case .analysis:
            // Analysis with launch keywords → product launches
            if matchesAnyKeyword(text, from: CategoryKeywords.productLaunch) {
                return .productLaunches
            }
            return .aiProducts

        case .commentary:
            return item.imageURL != nil ? .media : .viralTrends

        case .regulatory, .maActivity:
            return .aiProducts

        case .news:
            // 3. Keyword-based fallback for .news items
            if matchesAnyKeyword(text, from: CategoryKeywords.productLaunch) {
                return .productLaunches
            }
            if matchesAnyKeyword(text, from: CategoryKeywords.research) {
                return .research
            }
            if matchesAnyKeyword(text, from: CategoryKeywords.media) {
                return .media
            }
            if matchesAnyKeyword(text, from: CategoryKeywords.aiProduct) {
                return .aiProducts
            }
            // Default for unclassified news
            return .viralTrends

        default:
            return .viralTrends
        }
    }

    /// Checks whether the text contains any keyword from the given set.
    ///
    /// Uses case-insensitive containment. The text should already be lowercased.
    private func matchesAnyKeyword(_ text: String, from keywords: Set<String>) -> Bool {
        keywords.contains { text.contains($0) }
    }

    /// Requests on-demand AI enrichment for an item.
    private func requestEnrichment(for item: ContentItem, modelContext: ModelContext) async {
        do {
            let persona = fetchPersona(modelContext: modelContext)
            try await ContentService.shared.enrichItem(
                item,
                persona: persona,
                modelContext: modelContext
            )
            isEnrichmentLoading = false
        } catch {
            Logger.ui.error("TrendsViewModel: enrichment failed: \(error.localizedDescription)")
            isEnrichmentLoading = false
        }
    }

    /// Fetches the current user persona from SwiftData.
    private func fetchPersona(modelContext: ModelContext) -> UserPersona? {
        let descriptor = FetchDescriptor<UserPersona>()
        return try? modelContext.fetch(descriptor).first
    }
}
