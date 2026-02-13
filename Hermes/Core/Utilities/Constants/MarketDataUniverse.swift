//
//  MarketDataUniverse.swift
//  Hermes
//
//  Created on 13/02/2026.
//
//  Purpose: Single source of truth for all market symbols tracked
//  by the Markets View. Defines indexes (by region), AI industry
//  stocks, and emerging AI companies as structured symbol tuples
//  consumed by ContentPipeline.refreshMarketData().
//
//  Design decisions:
//  - ETF proxies for all international indexes (free-tier API compatibility)
//  - Emerging companies curated separately (eliminates redundancy with AI & Tech)
//  - SymbolEntry includes region for post-fetch classification enrichment
//  - asTuple bridges to existing ContentPipeline API contract
//

import Foundation

// MARK: - Market Data Universe

/// Canonical symbol definitions for the Markets View.
///
/// Every symbol the Markets View tracks is defined here — regional
/// indexes, established AI & Tech industry stocks, and recently
/// IPO'd emerging AI companies. This eliminates scattered symbol
/// definitions and provides a single reference point for:
///
/// 1. `MarketsViewModel.fetchLiveMarketData()` — fetches quotes
/// 2. `MarketsViewModel.assignRegionsFromUniverse()` — post-fetch enrichment
/// 3. `MarketsViewModel.categorizeMarketData()` — view-layer categorization
///
/// - SeeAlso: `ContentPipeline.refreshMarketData()` for the fetch pipeline
/// - SeeAlso: MARKETS_VIEW_IMPLEMENTATION_PLAN §3.1
enum MarketDataUniverse {

    // MARK: - Symbol Definition

    /// A symbol entry with all metadata needed for fetching and categorization.
    struct SymbolEntry: Sendable {
        let symbol: String
        let name: String
        let dataType: MarketDataType
        let region: MarketRegion

        /// Converts to the tuple format expected by `ContentPipeline.refreshMarketData()`.
        var asTuple: (symbol: String, name: String, type: MarketDataType) {
            (symbol: symbol, name: name, type: dataType)
        }
    }

    // MARK: - Regional Indexes

    /// Americas market indexes — US-traded ETFs tracking major US indexes.
    static let americasIndexes: [SymbolEntry] = [
        SymbolEntry(symbol: "DIA", name: "Dow Jones ETF", dataType: .index, region: .americas),
        SymbolEntry(symbol: "QQQ", name: "NASDAQ-100 ETF", dataType: .index, region: .americas),
        SymbolEntry(symbol: "SPY", name: "S&P 500 ETF", dataType: .index, region: .americas),
    ]

    /// European market indexes — US-traded ETF proxies for European markets.
    ///
    /// Raw index symbols (DAX, FTSE) do not resolve through Finnhub/Polygon
    /// free tiers. US-listed ETFs provide reliable proxy exposure.
    static let europeIndexes: [SymbolEntry] = [
        SymbolEntry(symbol: "VGK", name: "FTSE Europe ETF", dataType: .index, region: .europe),
        SymbolEntry(symbol: "EWG", name: "Germany (DAX) ETF", dataType: .index, region: .europe),
        SymbolEntry(symbol: "EWU", name: "United Kingdom ETF", dataType: .index, region: .europe),
        SymbolEntry(symbol: "FEZ", name: "Euro STOXX 50 ETF", dataType: .index, region: .europe),
    ]

    /// Asia-Pacific market indexes — US-traded ETF proxies.
    static let asiaPacificIndexes: [SymbolEntry] = [
        SymbolEntry(symbol: "EWJ", name: "Japan (Nikkei) ETF", dataType: .index, region: .asiaPacific),
        SymbolEntry(symbol: "EWH", name: "Hong Kong ETF", dataType: .index, region: .asiaPacific),
        SymbolEntry(symbol: "EWA", name: "Australia (ASX) ETF", dataType: .index, region: .asiaPacific),
        SymbolEntry(symbol: "AAXJ", name: "Asia ex-Japan ETF", dataType: .index, region: .asiaPacific),
    ]

    /// Global market indexes — broad international ETFs.
    static let globalIndexes: [SymbolEntry] = [
        SymbolEntry(symbol: "VEU", name: "All-World ex-US ETF", dataType: .index, region: .global),
        SymbolEntry(symbol: "ACWI", name: "All-Country World ETF", dataType: .index, region: .global),
        SymbolEntry(symbol: "EEM", name: "Emerging Markets ETF", dataType: .index, region: .global),
    ]

    /// All indexes across all regions.
    static let allIndexes: [SymbolEntry] = {
        americasIndexes + europeIndexes + asiaPacificIndexes + globalIndexes
    }()

    // MARK: - AI & Tech Industry Stocks

    /// Core AI and technology companies tracked in the industry stocks section.
    ///
    /// Expanded from the original 6 to 10 per user feedback. These are
    /// established, large-cap companies with significant AI exposure.
    static let industryStocks: [SymbolEntry] = [
        SymbolEntry(symbol: "AAPL", name: "Apple Inc.", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "MSFT", name: "Microsoft Corp.", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "NVDA", name: "NVIDIA Corp.", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "GOOGL", name: "Alphabet Inc.", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "META", name: "Meta Platforms", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "AMZN", name: "Amazon.com", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "TSLA", name: "Tesla Inc.", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "AMD", name: "Advanced Micro Devices", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "CRM", name: "Salesforce", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "PLTR", name: "Palantir Technologies", dataType: .stock, region: .americas),
    ]

    // MARK: - Emerging AI Companies

    /// Recently IPO'd AI-industry companies (2023–2026).
    ///
    /// Curated separately from `industryStocks` to eliminate the
    /// redundancy where both sections showed the same companies.
    ///
    /// Selection criteria:
    /// - IPO date within the last 3 years
    /// - Directly relevant to the AI industry
    /// - Publicly traded on US exchanges
    static let emergingCompanies: [SymbolEntry] = [
        SymbolEntry(symbol: "ARM", name: "Arm Holdings", dataType: .stock, region: .global),
        SymbolEntry(symbol: "CART", name: "Instacart (Maplebear)", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "RDDT", name: "Reddit Inc.", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "ALAB", name: "Astera Labs", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "CRWV", name: "CoreWeave", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "SMCI", name: "Super Micro Computer", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "IOT", name: "Samsara Inc.", dataType: .stock, region: .americas),
        SymbolEntry(symbol: "TOST", name: "Toast Inc.", dataType: .stock, region: .americas),
    ]

    /// One-sentence descriptions for emerging companies, keyed by symbol.
    ///
    /// Used by the emerging company cards in `MarketDataView` to fill
    /// the visual space between company name and price data.
    static let descriptionMap: [String: String] = [
        "ARM": "Designs CPU architectures powering most smartphones and edge AI devices.",
        "CART": "On-demand grocery delivery and retail technology platform.",
        "RDDT": "Social news platform monetizing community-driven content and AI data licensing.",
        "ALAB": "Builds high-speed connectivity chips for AI data centers and cloud infrastructure.",
        "CRWV": "GPU cloud provider specializing in AI/ML workload infrastructure.",
        "SMCI": "Designs high-performance servers optimized for AI and GPU computing.",
        "IOT": "Industrial IoT platform connecting vehicles, equipment, and operations data.",
        "TOST": "Cloud-based restaurant management and point-of-sale platform.",
    ]

    // MARK: - Full Universe

    /// All symbols in the market universe — used for full refresh cycles.
    ///
    /// Total: 32 symbols (14 indexes + 10 industry + 8 emerging).
    static let allSymbols: [SymbolEntry] = {
        allIndexes + industryStocks + emergingCompanies
    }()

    /// Returns the tuple array format expected by `ContentPipeline.refreshMarketData()`.
    static var allSymbolTuples: [(symbol: String, name: String, type: MarketDataType)] {
        allSymbols.map(\.asTuple)
    }

    // MARK: - Lookup Helpers

    /// Returns symbol entries for a specific region.
    static func indexes(for region: MarketRegion) -> [SymbolEntry] {
        switch region {
        case .americas: americasIndexes
        case .europe: europeIndexes
        case .asiaPacific: asiaPacificIndexes
        case .global: globalIndexes
        }
    }

    /// Pre-computed symbol set for emerging company lookups.
    ///
    /// Used by `MarketsViewModel.categorizeMarketData()` to separate
    /// emerging companies from industry stocks in O(1) per item.
    static let emergingSymbolSet: Set<String> = {
        Set(emergingCompanies.map(\.symbol))
    }()

    /// Pre-computed symbol set for industry stock lookups.
    static let industrySymbolSet: Set<String> = {
        Set(industryStocks.map(\.symbol))
    }()

    /// Pre-computed lookup maps for region and type assignment.
    ///
    /// Used by `MarketsViewModel.assignRegionsFromUniverse()` for O(1)
    /// region/type assignment after the fetch pipeline completes.
    static let regionMap: [String: MarketRegion] = {
        Dictionary(uniqueKeysWithValues: allSymbols.map { ($0.symbol, $0.region) })
    }()

    static let typeMap: [String: MarketDataType] = {
        Dictionary(uniqueKeysWithValues: allSymbols.map { ($0.symbol, $0.dataType) })
    }()
}
