//
//  MarketsViewModel.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import SwiftData
import Observation
import os.log

// MARK: - Markets Tab

/// Sub-tabs within the Markets view.
enum MarketsTab: String, CaseIterable, Sendable {
    case markets
    case maDeals

    var displayName: String {
        switch self {
        case .markets: "Markets"
        case .maDeals: "M&A Deals"
        }
    }

    var icon: String {
        switch self {
        case .markets: "chart.line.uptrend.xyaxis"
        case .maDeals: "arrow.triangle.merge"
        }
    }
}

// MARK: - Markets View Model

/// Orchestrates data for the Markets view.
///
/// Manages market data display with watch list, indexes grouped by
/// region, and industry stocks. Coordinates with `FinnhubClient` and
/// `AlphaVantageClient` for data loading, search, and refresh.
///
/// Features:
/// - Regional market index grouping (Americas, Europe, Asia-Pacific)
/// - API-powered search via Finnhub symbol lookup
/// - AI company universe with 50+ seeded companies
/// - Historical price data via Alpha Vantage time series
///
/// - SeeAlso: `ContentService` for market data operations
/// - SeeAlso: `MADeal` for the deals data model
@Observable
@MainActor
final class MarketsViewModel {

    // MARK: - State

    /// Selected sub-tab.
    var selectedTab: MarketsTab = .markets

    /// Watched market data items.
    var watchList: [MarketData] = []

    /// Index market data grouped by region.
    var indexesByRegion: [MarketRegion: [MarketData]] = [:]

    /// All indexes flattened (for search filtering).
    var indexes: [MarketData] = []

    /// Industry-relevant stocks (AI company universe).
    var industryStocks: [MarketData] = []

    /// Emerging/newly discovered companies.
    var emergingCompanies: [MarketData] = []

    /// M&A deals.
    var deals: [MADeal] = []

    /// Historical price data for charting (populated when viewing company details).
    var priceHistory: [PricePoint]?

    /// Whether the initial data load is in progress.
    var isLoading = true

    /// Whether a pull-to-refresh is in progress.
    var isRefreshing = false

    /// Search text for filtering companies/stocks.
    var searchText: String = ""

    /// Search results from API lookup.
    var apiSearchResults: [MarketData] = []

    /// Whether an API search is in flight.
    var isSearching = false

    /// Selected market data for navigation.
    var selectedMarketData: MarketData?

    /// Selected deal for navigation.
    var selectedDeal: MADeal?

    /// Error message surfaced to the view layer.
    var errorMessage: String?

    // MARK: - Computed Properties

    /// Filtered watch list based on search text.
    var filteredWatchList: [MarketData] {
        guard !searchText.isEmpty else { return watchList }
        let lowercased = searchText.lowercased()
        return watchList.filter { item in
            item.symbol.lowercased().contains(lowercased) ||
            item.name.lowercased().contains(lowercased)
        }
    }

    /// Filtered industry stocks based on search text.
    var filteredIndustryStocks: [MarketData] {
        guard !searchText.isEmpty else { return industryStocks }
        let lowercased = searchText.lowercased()
        return industryStocks.filter { item in
            item.symbol.lowercased().contains(lowercased) ||
            item.name.lowercased().contains(lowercased)
        }
    }

    /// Filtered indexes based on search text.
    var filteredIndexes: [MarketData] {
        guard !searchText.isEmpty else { return indexes }
        let lowercased = searchText.lowercased()
        return indexes.filter { item in
            item.symbol.lowercased().contains(lowercased) ||
            item.name.lowercased().contains(lowercased)
        }
    }

    /// Whether search is active and should show results.
    var isSearchActive: Bool {
        !searchText.isEmpty
    }

    // MARK: - Data Loading

    /// Loads all market data on initial appearance.
    func loadData(modelContext: ModelContext, appState: AppState) async {
        guard isLoading else { return }
        Logger.market.info("MarketsViewModel: loading initial data")

        await performMarketLoad(modelContext: modelContext, appState: appState)
        await loadDeals(modelContext: modelContext, appState: appState)

        isLoading = false
    }

    /// Refreshes market data on pull-to-refresh.
    ///
    /// At Tier 1+, always forces a live refresh from financial APIs
    /// regardless of staleness — this is the user's explicit request
    /// for fresh data. At Tier 0, delegates to `performMarketLoad()`
    /// which falls back to mock data.
    func refreshData(modelContext: ModelContext, appState: AppState) async {
        Logger.market.info("MarketsViewModel: refreshing data")
        isRefreshing = true
        defer {
            isRefreshing = false
            HermesDesign.Haptic.success()
        }

        if appState.currentTier >= .tier1 {
            // Force live refresh — bypass staleness check
            await fetchLiveMarketData(modelContext: modelContext)
        } else {
            await performMarketLoad(modelContext: modelContext, appState: appState)
        }

        await loadDeals(modelContext: modelContext, appState: appState)
    }

    /// Toggles the watched state of a market data item.
    ///
    /// Uses explicit `originalState` capture for atomic rollback —
    /// if the SwiftData save fails, the in-memory state is restored
    /// to exactly what it was before the toggle attempt.
    func toggleWatch(item: MarketData, modelContext: ModelContext) {
        let originalState = item.isWatched
        item.isWatched.toggle()

        do {
            try modelContext.save()
        } catch {
            // Atomic rollback to captured original state
            item.isWatched = originalState
            errorMessage = "Failed to update watchlist. Please try again."
            Logger.market.error("MarketsViewModel: save failed for \(item.symbol): \(error.localizedDescription)")
            return
        }

        // Rebuild lists
        categorizeMarketData(allData(modelContext: modelContext))

        HermesDesign.Haptic.medium()
        Logger.market.info("MarketsViewModel: \(item.isWatched ? "watched" : "unwatched") \(item.symbol)")
    }

    /// Fetches historical price data for a given symbol and time range.
    ///
    /// Attempts to use Alpha Vantage time series API first. Falls back to
    /// mock data styled to the actual stock's price range.
    func fetchPriceHistory(for symbol: String, basePrice: Double, dayCount: Int) async {
        // Attempt real API data from Alpha Vantage
        do {
            let timeSeries = try await AlphaVantageClient.shared.fetchDailyTimeSeries(symbol: symbol)

            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd"

            let points = timeSeries.timeSeries
                .sorted { $0.key < $1.key }
                .suffix(dayCount)
                .compactMap { dateString, data -> PricePoint? in
                    guard let date = dateFormatter.date(from: dateString),
                          let close = Double(data.close) else { return nil }
                    return PricePoint(date: date, close: close)
                }

            if !points.isEmpty {
                priceHistory = points
                Logger.market.info("MarketsViewModel: loaded \(points.count) real price points for \(symbol)")
                return
            }
        } catch {
            Logger.market.debug("MarketsViewModel: Alpha Vantage unavailable for \(symbol), using simulated data")
        }

        // Fallback: generate realistic mock data based on actual price
        var points: [PricePoint] = []
        var currentPrice = basePrice * 0.9

        for i in (0..<dayCount).reversed() {
            let date = Calendar.current.date(byAdding: .day, value: -i, to: Date.now) ?? Date.now
            let change = Double.random(in: -0.015...0.018) * currentPrice
            currentPrice += change
            currentPrice = max(currentPrice, basePrice * 0.6)
            points.append(PricePoint(date: date, close: currentPrice))
        }

        // Ensure last point matches actual current price
        if let last = points.last {
            points[points.count - 1] = PricePoint(date: last.date, close: basePrice)
        }

        priceHistory = points
        Logger.market.info("MarketsViewModel: generated \(points.count) simulated price points for \(symbol)")
    }

    // MARK: - Private

    /// Core market data loading — fetches from ContentService or mock data,
    /// then categorizes into watch list, indexes, and stocks.
    ///
    /// At Tier 1+, triggers a live fetch from financial APIs when data
    /// is empty or all records are stale. At Tier 0, falls back to
    /// mock data for preview purposes.
    private func performMarketLoad(modelContext: ModelContext, appState: AppState) async {
        let data = allData(modelContext: modelContext)

        if data.isEmpty || data.allSatisfy(\.isStale) {
            if appState.currentTier == .tier0 {
                // Tier 0: Fall back to mock data (no API keys configured)
                let mockData = MockDataProvider.marketData()
                categorizeMarketData(mockData)
            } else {
                // Tier 1+: Fetch live data from financial APIs
                await fetchLiveMarketData(modelContext: modelContext)
            }
        } else {
            categorizeMarketData(data)
        }
    }

    /// Fetches all market data from SwiftData.
    private func allData(modelContext: ModelContext) -> [MarketData] {
        let descriptor = FetchDescriptor<MarketData>(
            sortBy: [SortDescriptor(\.symbol)]
        )
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    /// Fetches live market data for the full symbol universe via ContentService.
    ///
    /// Uses `MarketDataUniverse` as the single source of truth for which
    /// symbols to fetch. After the pipeline completes:
    /// 1. Assigns region and type from universe definitions (APIs don't return this)
    /// 2. Re-reads from SwiftData to pick up upserted records
    /// 3. Categorizes into view-layer arrays
    ///
    /// The underlying `ContentPipeline` handles health-aware provider fallback
    /// (Finnhub → Alpha Vantage → Polygon) and concurrent fetching.
    private func fetchLiveMarketData(modelContext: ModelContext) async {
        let symbolCount = MarketDataUniverse.allSymbols.count
        Logger.market.info("MarketsViewModel: fetching live market data for \(symbolCount) symbols")

        let symbolTuples = MarketDataUniverse.allSymbolTuples
        let updated = await ContentService.shared.refreshMarketData(
            symbols: symbolTuples,
            modelContext: modelContext
        )

        Logger.market.info("MarketsViewModel: \(updated)/\(symbolCount) symbols updated")

        // Assign regions from universe definitions (providers don't return region info)
        assignRegionsFromUniverse(modelContext: modelContext)

        // Re-read and categorize
        let data = allData(modelContext: modelContext)
        categorizeMarketData(data)
    }

    /// Assigns `MarketRegion` and `MarketDataType` to MarketData records
    /// based on `MarketDataUniverse` definitions.
    ///
    /// Financial APIs return price data but not region or classification
    /// metadata. This method enriches each record with the correct region
    /// and type from our curated universe using O(1) lookups.
    private func assignRegionsFromUniverse(modelContext: ModelContext) {
        let data = allData(modelContext: modelContext)

        for item in data {
            if let region = MarketDataUniverse.regionMap[item.symbol] {
                item.regionRaw = region.rawValue
            }
            if let type = MarketDataUniverse.typeMap[item.symbol] {
                item.dataTypeRaw = type.rawValue
            }
        }

        try? modelContext.save()
    }

    /// Categorizes market data into watch list, indexes (by region), and stocks.
    private func categorizeMarketData(_ data: [MarketData]) {
        watchList = data.filter(\.isWatched).sorted { $0.symbol < $1.symbol }

        let allIndexes = data.filter { $0.dataType == .index }
        indexes = allIndexes.sorted { $0.symbol < $1.symbol }

        // Group indexes by region
        var regionGroups: [MarketRegion: [MarketData]] = [:]
        for index in allIndexes {
            regionGroups[index.region, default: []].append(index)
        }
        // Sort each group by symbol
        for (region, items) in regionGroups {
            regionGroups[region] = items.sorted { $0.symbol < $1.symbol }
        }
        indexesByRegion = regionGroups

        // Emerging companies — curated from MarketDataUniverse
        emergingCompanies = data
            .filter { MarketDataUniverse.emergingSymbolSet.contains($0.symbol) }
            .sorted { abs($0.changePercent) > abs($1.changePercent) }

        // Industry stocks — universe-defined, exclude watched items
        industryStocks = data
            .filter { MarketDataUniverse.industrySymbolSet.contains($0.symbol) && !$0.isWatched }
            .sorted { $0.changePercent > $1.changePercent }
    }

    /// Loads M&A deals from SwiftData or mock data.
    ///
    /// For Tier 1+, pre-fetches data on `@MainActor` (SwiftData requirement),
    /// sends it to the extractor actor for AI processing, then persists
    /// the returned deals. The extractor is idempotent — deduplication by
    /// acquirer+target prevents duplicate records on repeated runs.
    private func loadDeals(modelContext: ModelContext, appState: AppState) async {
        if appState.currentTier == .tier0 {
            deals = MockDataProvider.maDeals()
            return
        }

        // Pre-fetch SwiftData on @MainActor
        let cutoffDate = UserDefaults.standard.object(
            forKey: "MADealExtractor.lastExtractionDate"
        ) as? Date ?? .distantPast

        var maItems: [ContentItem] = []
        var fallbackItems: [ContentItem] = []
        var existingDealPairs: Set<String> = []

        do {
            var maDescriptor = FetchDescriptor<ContentItem>(
                predicate: #Predicate<ContentItem> { item in
                    item.contentTypeRaw == "ma_activity" && item.ingestedAt > cutoffDate
                },
                sortBy: [SortDescriptor(\.publishedAt, order: .reverse)]
            )
            maDescriptor.fetchLimit = 20
            maItems = try modelContext.fetch(maDescriptor)

            var fallbackDescriptor = FetchDescriptor<ContentItem>(
                predicate: #Predicate<ContentItem> { item in
                    item.contentTypeRaw != "ma_activity" && item.ingestedAt > cutoffDate
                },
                sortBy: [SortDescriptor(\.publishedAt, order: .reverse)]
            )
            fallbackDescriptor.fetchLimit = 50
            fallbackItems = try modelContext.fetch(fallbackDescriptor)

            let existingDeals = try modelContext.fetch(FetchDescriptor<MADeal>())
            existingDealPairs = Set(existingDeals.map { "\($0.acquirerName)|\($0.targetName)" })
        } catch {
            Logger.market.warning("MarketsViewModel: M&A data fetch failed: \(error.localizedDescription)")
        }

        // Create Sendable snapshots on @MainActor before crossing to actor
        let maSnapshots = maItems.map { item in
            MADealExtractor.ArticleSnapshot(
                title: item.title,
                sourceName: item.sourceName,
                rawExcerpt: item.rawExcerpt,
                rawContent: item.rawContent ?? "",
                publishedAt: item.publishedAt
            )
        }
        let fallbackSnapshots = fallbackItems.map { item in
            MADealExtractor.ArticleSnapshot(
                title: item.title,
                sourceName: item.sourceName,
                rawExcerpt: item.rawExcerpt,
                rawContent: item.rawContent ?? "",
                publishedAt: item.publishedAt
            )
        }

        // Send pre-fetched data to extractor actor for AI processing
        do {
            let newDeals = try await MADealExtractor.shared.extractDeals(
                maSnapshots: maSnapshots,
                fallbackSnapshots: fallbackSnapshots,
                existingDealPairs: existingDealPairs
            )
            if !newDeals.isEmpty {
                // Insert on @MainActor
                for deal in newDeals {
                    modelContext.insert(deal)
                }
                try? modelContext.save()
                Logger.market.info("MarketsViewModel: extracted \(newDeals.count) new M&A deals")
            }
        } catch {
            Logger.market.warning("MarketsViewModel: M&A extraction failed: \(error.localizedDescription)")
        }

        // Fetch all persisted deals (existing + newly extracted)
        let descriptor = FetchDescriptor<MADeal>(
            sortBy: [SortDescriptor(\.announcedDate, order: .reverse)]
        )
        deals = (try? modelContext.fetch(descriptor)) ?? []
    }

    // MARK: - Search

    /// Searches for symbols using local data and optionally queries financial APIs
    /// if local results are insufficient.
    ///
    /// First searches the local watch list, indexes, and industry stocks.
    /// If results are sparse, attempts to query Finnhub APIs for symbol lookups.
    func searchSymbols(query: String, modelContext: ModelContext) async {
        guard !query.isEmpty else {
            apiSearchResults = []
            isSearching = false
            return
        }

        let lowercased = query.lowercased()

        // Check local results
        let localMatches = allData(modelContext: modelContext)
            .filter { item in
                item.symbol.lowercased().contains(lowercased) ||
                item.name.lowercased().contains(lowercased)
            }

        // If we have local matches, use them
        if !localMatches.isEmpty {
            apiSearchResults = localMatches
            Logger.market.debug("Found \(localMatches.count) local matches for '\(query)'")
            return
        }

        // Query Finnhub for symbol lookup
        isSearching = true
        defer { isSearching = false }

        do {
            let results = try await FinnhubClient.shared.searchSymbols(query: query)
            apiSearchResults = results.prefix(10).map { result in
                MarketData(
                    symbol: result.symbol,
                    name: result.description,
                    dataType: .stock
                )
            }
            Logger.market.info("Finnhub search '\(query)' returned \(results.count) results")
        } catch {
            Logger.market.warning("Finnhub search failed for '\(query)': \(error.localizedDescription)")
            apiSearchResults = []
        }
    }
}
