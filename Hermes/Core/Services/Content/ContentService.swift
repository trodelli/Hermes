//
//  ContentService.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 — Added fetch deduplication to prevent
//  duplicate pipeline runs when multiple ViewModels trigger
//  concurrent fetches. Added minimum fetch interval throttle.
//

import Foundation
import SwiftData
import os.log

// MARK: - Content Service

/// Unified public interface for all content operations.
///
/// This actor is the single facade that ViewModels interact with
/// for content pipeline operations. It delegates to:
/// - `ContentPipeline` for ingestion and normalization
/// - `ContentRanker` for persona-based relevance scoring
/// - `ContentEnricher` for on-demand AI enrichment
///
/// ```
/// ┌───────────────────────────────────────────────┐
/// │               CONTENT SERVICE                  │
/// │             (public facade)                    │
/// │                                                │
/// │  fetchContent() ──→ ContentPipeline.ingest()  │
/// │                  ──→ ContentRanker.rank()      │
/// │                                                │
/// │  enrichItem()   ──→ ContentEnricher.enrich()  │
/// │                                                │
/// │  marketData()   ──→ ContentPipeline.refresh() │
/// └───────────────────────────────────────────────┘
/// ```
///
/// - SeeAlso: `ContentPipeline` for ingestion orchestration
/// - SeeAlso: `ContentRanker` for relevance scoring
/// - SeeAlso: `ContentEnricher` for AI-powered enrichment
@MainActor
final class ContentService {

    // MARK: - Shared Instance

    static let shared = ContentService()

    // MARK: - Dependencies

    private let pipeline: ContentPipeline
    private let ranker: ContentRanker
    private let enricher: ContentEnricher

    // MARK: - Fetch Deduplication

    /// In-flight fetch task, if any.
    ///
    /// Prevents duplicate pipeline runs when multiple ViewModels
    /// (Home, News) trigger `fetchContent()` concurrently.
    /// Subsequent callers await the existing task's result instead
    /// of spawning a redundant pipeline cycle.
    private var activeFetchTask: Task<Int, Never>?

    /// In-flight market fetch task, if any.
    ///
    /// Prevents duplicate market refresh calls when concurrent data loads
    /// both reach `refreshMarketData()`. Mirrors the `activeFetchTask` pattern.
    private var activeMarketFetchTask: Task<Int, Never>?

    /// Minimum interval between successive pipeline runs (seconds).
    ///
    /// Prevents rapid-fire re-fetches during view lifecycle events
    /// (e.g., tab switching, pull-to-refresh immediately after load).
    private let minimumFetchInterval: TimeInterval = 60

    /// Timestamp of the last successful pipeline completion.
    private var lastFetchCompletion: Date?

    // MARK: - Initialization

    private init() {
        self.pipeline = ContentPipeline.shared
        self.ranker = ContentRanker.shared
        self.enricher = ContentEnricher.shared
    }

    // MARK: - Content Fetching

    /// Triggers a full content pipeline refresh: fetch, normalize, rank.
    ///
    /// Runs the pipeline to ingest new content from all configured
    /// sources, then scores and ranks results based on the user's
    /// persona and learned affinities.
    ///
    /// - Parameters:
    ///   - persona: The user's persona for source and ranking configuration.
    ///   - modelContext: The SwiftData context for persistence and queries.
    /// - Returns: Number of new items ingested.
    @discardableResult
    func fetchContent(
        for persona: UserPersona?,
        modelContext: ModelContext
    ) async -> Int {
        // Deduplication: if a fetch is already in flight, await its result
        // instead of spawning a redundant pipeline cycle.
        if let existing = activeFetchTask {
            os.Logger.content.info("ContentService: fetch already in progress — joining existing task")
            return await existing.value
        }

        // Throttle: skip if we completed a fetch within the minimum interval.
        // This prevents rapid-fire re-fetches during view lifecycle events
        // (tab switching, pull-to-refresh immediately after initial load).
        if let lastCompletion = lastFetchCompletion,
           Date.now.timeIntervalSince(lastCompletion) < minimumFetchInterval {
            os.Logger.content.info("ContentService: skipping fetch — last completed \(Int(Date.now.timeIntervalSince(lastCompletion)))s ago (minimum \(Int(self.minimumFetchInterval))s)")
            // Still re-rank to reflect any affinity changes
            await rankAllItems(persona: persona, modelContext: modelContext)
            return 0
        }

        os.Logger.content.info("ContentService: starting content fetch")

        let task = Task<Int, Never> { @MainActor in
            // Step 1: Ingest from all sources
            let newCount = await pipeline.ingest(
                persona: persona,
                modelContext: modelContext
            )

            // Step 2: Rank all items (including new + existing)
            await rankAllItems(persona: persona, modelContext: modelContext)

            os.Logger.content.info("ContentService: fetch complete, \(newCount) new items")
            return newCount
        }

        activeFetchTask = task
        let result = await task.value

        // Clean up after completion
        activeFetchTask = nil
        lastFetchCompletion = .now

        return result
    }

    // MARK: - Content Querying

    /// Returns content items filtered and sorted by the given criteria.
    ///
    /// - Parameters:
    ///   - filter: Optional content type filter.
    ///   - limit: Maximum items to return (default 50).
    ///   - modelContext: The SwiftData context.
    /// - Returns: Filtered and sorted content items.
    func contentItems(
        filter: ContentType? = nil,
        limit: Int = 50,
        modelContext: ModelContext
    ) throws -> [ContentItem] {
        var descriptor = FetchDescriptor<ContentItem>(
            sortBy: [SortDescriptor(\.publishedAt, order: .reverse)]
        )
        descriptor.fetchLimit = limit

        if let filter {
            let filterRaw = filter.rawValue
            descriptor.predicate = #Predicate<ContentItem> {
                $0.contentTypeRaw == filterRaw
            }
        }

        return try modelContext.fetch(descriptor)
    }

    // MARK: - Market Data

    /// Refreshes market data for the given symbol list.
    ///
    /// - Parameters:
    ///   - symbols: Array of (symbol, name, type) tuples.
    ///   - modelContext: The SwiftData context.
    /// - Returns: Number of symbols successfully updated.
    @discardableResult
    func refreshMarketData(
        symbols: [(symbol: String, name: String, type: MarketDataType)],
        modelContext: ModelContext
    ) async -> Int {
        // Deduplication: if a market refresh is already in flight,
        // await its result instead of spawning a redundant cycle.
        if let existing = activeMarketFetchTask {
            os.Logger.content.info("ContentService: market refresh already in progress — joining")
            return await existing.value
        }

        let task = Task<Int, Never> { @MainActor in
            await pipeline.refreshMarketData(
                symbols: symbols,
                modelContext: modelContext
            )
        }

        activeMarketFetchTask = task
        let result = await task.value
        activeMarketFetchTask = nil
        return result
    }

    /// Returns all market data, optionally filtered to watched items.
    ///
    /// - Parameters:
    ///   - watchedOnly: If true, return only watched symbols.
    ///   - modelContext: The SwiftData context.
    /// - Returns: Array of `MarketData` models.
    func marketData(
        watchedOnly: Bool = false,
        modelContext: ModelContext
    ) throws -> [MarketData] {
        var descriptor = FetchDescriptor<MarketData>(
            sortBy: [SortDescriptor(\.symbol)]
        )

        if watchedOnly {
            descriptor.predicate = #Predicate<MarketData> { $0.isWatched }
        }

        return try modelContext.fetch(descriptor)
    }

    // MARK: - Enrichment

    /// Triggers on-demand AI enrichment for a content item.
    ///
    /// Delegates to `ContentEnricher` which checks the cache,
    /// applies depth-responsive enrichment, and attaches the
    /// result to the content item.
    ///
    /// - Parameters:
    ///   - item: The content item to enrich.
    ///   - persona: The user's persona for context injection.
    ///   - depth: The enrichment depth level.
    ///   - modelContext: The SwiftData context.
    /// - Returns: The generated `EnrichmentData`.
    @discardableResult
    func enrichItem(
        _ item: ContentItem,
        persona: UserPersona?,
        depth: DepthLevel = .standard,
        modelContext: ModelContext
    ) async throws -> EnrichmentData {
        try await enricher.enrich(
            item: item,
            persona: persona,
            depth: depth,
            modelContext: modelContext
        )
    }

    // MARK: - Content Cleanup

    /// Purges stale content items older than `maxAge` that the user
    /// has not explicitly saved. This prevents old dummy/mock data
    /// or outdated articles from persisting indefinitely and
    /// outranking fresh content.
    ///
    /// - Parameters:
    ///   - maxAge: Maximum age in seconds (default 48 hours).
    ///   - modelContext: The SwiftData context.
    /// - Returns: Number of items purged.
    @discardableResult
    func purgeStaleContent(
        maxAge: TimeInterval = 48 * 3600,
        modelContext: ModelContext
    ) -> Int {
        do {
            let cutoff = Date.now.addingTimeInterval(-maxAge)
            let descriptor = FetchDescriptor<ContentItem>()
            let allItems = try modelContext.fetch(descriptor)

            var purgedCount = 0
            for item in allItems {
                // Never purge user-saved items
                guard !item.isSaved else { continue }
                // Purge items older than the cutoff
                guard item.publishedAt < cutoff else { continue }

                modelContext.delete(item)
                purgedCount += 1
            }

            if purgedCount > 0 {
                try modelContext.save()
                os.Logger.content.info("ContentService: purged \(purgedCount) stale items (older than \(Int(maxAge / 3600))h)")
            }

            return purgedCount
        } catch {
            os.Logger.content.warning("ContentService: stale content purge failed: \(error.localizedDescription)")
            return 0
        }
    }

    // MARK: - Private Helpers

    /// Re-ranks all content items in the database.
    private func rankAllItems(
        persona: UserPersona?,
        modelContext: ModelContext
    ) async {
        do {
            let descriptor = FetchDescriptor<ContentItem>()
            let allItems = try modelContext.fetch(descriptor)

            // Fetch learned affinities
            let affinityDescriptor = FetchDescriptor<TopicAffinity>()
            let affinities = (try? modelContext.fetch(affinityDescriptor)) ?? []

            // Fetch learned source affinities
            let sourceAffinityDescriptor = FetchDescriptor<Affinity>()
            let allAffinityRecords = (try? modelContext.fetch(sourceAffinityDescriptor)) ?? []
            let sourceAffinities = allAffinityRecords.filter { $0.category == .source }

            let _ = ranker.rank(
                items: allItems,
                persona: persona,
                affinities: affinities,
                sourceAffinities: sourceAffinities
            )

            try modelContext.save()
            os.Logger.content.info("ContentService: ranked \(allItems.count) items")
        } catch {
            os.Logger.content.warning("ContentService: ranking failed: \(error.localizedDescription)")
        }
    }
}
