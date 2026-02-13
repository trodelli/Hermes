//
//  NewsViewModel.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 — Fixed reloadForCategory() to use local
//  filtering instead of triggering a full network fetch. Category
//  switching now reads from SwiftData without redundant API calls.
//

import Foundation
import SwiftData
import Observation
import os.log

// MARK: - Date Group

/// A group of content items sharing the same calendar date,
/// sorted newest-first for display in the News feed.
struct DateGroup: Identifiable, Sendable {
    let id: Date
    let date: Date
    let items: [ContentItem]
}

// MARK: - News View Model

/// Orchestrates data for the News view.
///
/// Manages category selection, date-grouped content, search filtering,
/// and card expansion state. Coordinates with `ContentService` for
/// data loading and `ContentEnricher` for on-demand enrichment when
/// a card is expanded.
///
/// - SeeAlso: `ContentService` for data fetching
/// - SeeAlso: `ContentEnricher` for on-demand AI enrichment
@Observable
@MainActor
final class NewsViewModel {

    // MARK: - State

    /// Currently selected content category.
    var selectedCategory: NewsCategory = .news

    /// Date-grouped content for the selected category.
    var groupedContent: [DateGroup] = []

    /// ID of the currently expanded card (nil = all collapsed).
    var expandedItemID: UUID?

    /// Whether the initial data load is in progress.
    var isLoading = true

    /// Whether a pull-to-refresh is in progress.
    var isRefreshing = false

    /// Search text filter.
    var searchText = ""

    /// Whether enrichment is loading for the expanded item.
    var isEnrichmentLoading = false

    /// Currently selected region filter (nil = all regions).
    var selectedRegion: ContentRegion? = nil

    /// Error message, if any.
    var errorMessage: String?

    // MARK: - Task Lifecycle

    /// In-flight enrichment task for card expansion.
    ///
    /// Only one enrichment request runs at a time. Expanding a new card
    /// cancels any previous in-flight enrichment to avoid orphaned tasks.
    private var enrichmentTask: Task<Void, Never>?

    // MARK: - Scroll Position Cache

    /// Preserved scroll positions per category for smooth tab switching.
    private var scrollPositions: [NewsCategory: CGFloat] = [:]

    // MARK: - Computed

    /// Whether any content is available to display.
    var hasContent: Bool {
        !groupedContent.isEmpty
    }

    /// Total item count across all date groups.
    var totalItemCount: Int {
        groupedContent.reduce(0) { $0 + $1.items.count }
    }

    // MARK: - Data Loading

    /// Loads content on initial appearance.
    func loadContent(modelContext: ModelContext, appState: AppState) async {
        guard isLoading else { return }
        Logger.ui.info("NewsViewModel: loading initial content")

        await performContentLoad(modelContext: modelContext, appState: appState)
        isLoading = false
    }

    /// Refreshes content on pull-to-refresh.
    func refreshContent(modelContext: ModelContext, appState: AppState) async {
        Logger.ui.info("NewsViewModel: refreshing content")
        isRefreshing = true
        defer {
            isRefreshing = false
            HermesDesign.Haptic.success()
        }

        await performContentLoad(modelContext: modelContext, appState: appState)
    }

    /// Re-filters content for the current category from local storage.
    ///
    /// Called when `selectedCategory` changes. Reads from SwiftData
    /// and re-groups without triggering a network fetch — content
    /// was already fetched during initial load or pull-to-refresh.
    func reloadForCategory(modelContext: ModelContext, appState: AppState) {
        Logger.ui.info("NewsViewModel: filtering locally for category \(self.selectedCategory.displayName)")
        filterContentLocally(modelContext: modelContext, appState: appState)
    }

    /// Filters existing content locally without triggering a network fetch.
    ///
    /// Used by search, category, and region change handlers to avoid
    /// redundant network requests. Reads from SwiftData, applies
    /// retroactive region classification, then filters and groups.
    ///
    /// When search text is active, the category filter is dissolved
    /// to show results across all content types.
    func filterContentLocally(modelContext: ModelContext, appState: AppState) {
        do {
            let allContent = try ContentService.shared.contentItems(
                limit: 100,
                modelContext: modelContext
            )

            let itemsToGroup: [ContentItem]
            if allContent.isEmpty && appState.currentTier == .tier0 {
                itemsToGroup = MockDataProvider.contentItems()
            } else {
                itemsToGroup = allContent
            }

            // Retroactive region classification
            classifyUnclassifiedRegions(itemsToGroup)

            // When searching, skip category filter to show results across all types
            let categoryFiltered: [ContentItem]
            if searchText.isEmpty {
                categoryFiltered = filterByCategory(itemsToGroup)
            } else {
                categoryFiltered = itemsToGroup
            }

            let regionFiltered = filterByRegion(categoryFiltered)
            let searched = applySearch(regionFiltered)
            groupedContent = groupByDate(searched)
            errorMessage = nil
        } catch {
            Logger.ui.error("NewsViewModel: local filter failed: \(error.localizedDescription)")
            if let hermesError = error as? HermesError {
                errorMessage = UserFacingError.from(hermesError).suggestion
            } else {
                errorMessage = "Unable to filter content. Please try again."
            }
        }
    }

    // MARK: - Card Expansion

    /// Toggles expansion state for a content item.
    ///
    /// If the item has no enrichment yet, triggers on-demand
    /// enrichment via `ContentService`.
    func toggleExpand(item: ContentItem, modelContext: ModelContext) {
        if expandedItemID == item.id {
            // Collapse — cancel any in-flight enrichment
            expandedItemID = nil
            enrichmentTask?.cancel()
            isEnrichmentLoading = false
        } else {
            // Expand
            expandedItemID = item.id

            // Mark as read (persists via SwiftData)
            if !item.isRead {
                item.isRead = true
                try? modelContext.save()
            }

            // Record expansion signal
            SignalCollector.recordExpand(item: item, modelContext: modelContext)

            // Trigger enrichment if needed (skip podcasts — they use source description)
            if item.enrichment == nil && item.contentType != .podcast {
                isEnrichmentLoading = true
                enrichmentTask?.cancel()
                enrichmentTask = Task {
                    await requestEnrichment(for: item, modelContext: modelContext)
                }
            }
        }
    }

    // MARK: - Private

    /// Core content loading — fetches from ContentService or mock data,
    /// filters by category, and groups by publication date.
    private func performContentLoad(modelContext: ModelContext, appState: AppState) async {
        do {
            let persona = fetchPersona(modelContext: modelContext)
            await ContentService.shared.fetchContent(for: persona, modelContext: modelContext)

            let allContent = try ContentService.shared.contentItems(
                limit: 50,
                modelContext: modelContext
            )

            let itemsToGroup: [ContentItem]
            if allContent.isEmpty {
                if appState.currentTier == .tier0 {
                    itemsToGroup = MockDataProvider.contentItems()
                } else {
                    itemsToGroup = []
                    // Empty state handled by the view — shows "No articles yet" message
                }
            } else {
                itemsToGroup = allContent
            }

            // Retroactive region classification for items missing it
            classifyUnclassifiedRegions(itemsToGroup)

            // Filter by category
            let filtered = filterByCategory(itemsToGroup)

            // Apply region filter
            let regionFiltered = filterByRegion(filtered)

            // Apply search filter
            let searched = applySearch(regionFiltered)

            // Group by date
            groupedContent = groupByDate(searched)

            errorMessage = nil
        } catch {
            Logger.ui.error("NewsViewModel: content load failed: \(error.localizedDescription)")
            if appState.currentTier == .tier0 {
                // Graceful degradation at Tier 0 — show mock data as preview
                let mockItems = MockDataProvider.contentItems()
                let filtered = filterByCategory(mockItems)
                groupedContent = groupByDate(filtered)
                errorMessage = nil
            } else {
                // At Tier 1+, surface the error rather than showing mock data
                errorMessage = "Unable to load news: \(error.localizedDescription)"
                groupedContent = []
            }
        }
    }

    /// Filters content items by the selected category's content types.
    private func filterByCategory(_ items: [ContentItem]) -> [ContentItem] {
        let allowedTypes = selectedCategory.contentTypes
        return items.filter { allowedTypes.contains($0.contentType) }
    }

    /// Filters content items by the selected region.
    /// Items with `.global` region pass through all region filters.
    private func filterByRegion(_ items: [ContentItem]) -> [ContentItem] {
        guard let region = selectedRegion else { return items }
        return items.filter { item in
            item.region == region || item.region == .global
        }
    }

    /// Ensures all items have region classification.
    ///
    /// Items with `.global` region (default when classification wasn't run
    /// at ingest time) get retroactive keyword classification. Only updates
    /// if the classifier finds a specific (non-global) region.
    private func classifyUnclassifiedRegions(_ items: [ContentItem]) {
        for item in items where item.region == .global {
            let classified = ContentRegion.classify(
                title: item.title,
                excerpt: item.rawExcerpt,
                source: item.sourceName
            )
            if classified != .global {
                item.region = classified
            }
        }
    }

    /// Applies the search text filter to items.
    ///
    /// Searches across title, source name, excerpt, author,
    /// and enrichment fields (summary, key insight) for comprehensive results.
    private func applySearch(_ items: [ContentItem]) -> [ContentItem] {
        guard !searchText.isEmpty else { return items }
        let query = searchText.lowercased()
        return items.filter { item in
            item.title.lowercased().contains(query) ||
            item.sourceName.lowercased().contains(query) ||
            item.rawExcerpt.lowercased().contains(query) ||
            (item.author?.lowercased().contains(query) ?? false) ||
            (item.enrichment?.summary?.lowercased().contains(query) ?? false) ||
            (item.enrichment?.keyInsight?.lowercased().contains(query) ?? false)
        }
    }

    /// Groups items by calendar date (day granularity), sorted newest-first.
    private func groupByDate(_ items: [ContentItem]) -> [DateGroup] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: items) { item in
            calendar.startOfDay(for: item.publishedAt)
        }
        return grouped
            .sorted { $0.key > $1.key }
            .map { DateGroup(id: $0.key, date: $0.key, items: $0.value.sorted { $0.publishedAt > $1.publishedAt }) }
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
            Logger.ui.error("NewsViewModel: enrichment failed: \(error.localizedDescription)")
            isEnrichmentLoading = false
        }
    }

    /// Fetches the current user persona from SwiftData.
    private func fetchPersona(modelContext: ModelContext) -> UserPersona? {
        let descriptor = FetchDescriptor<UserPersona>()
        return try? modelContext.fetch(descriptor).first
    }
}
