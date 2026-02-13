//
//  MarketData.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 12/02/2026 — Added schema-level defaults for migration
//  safety. @unchecked Sendable retained: required for cross-actor
//  usage in ContentPipeline.fetchMarketDataForSymbol() via Task.detached.
//

import Foundation
import SwiftData

// MARK: - Market Region

/// Geographic region classification for organizing market indices.
enum MarketRegion: String, CaseIterable, Sendable {
    case americas = "Americas"
    case europe = "Europe"
    case asiaPacific = "Asia-Pacific"
    case global = "Global"

    var icon: String {
        switch self {
        case .americas: "globe.americas"
        case .europe: "globe.europe.africa"
        case .asiaPacific: "globe.asia.australia"
        case .global: "globe"
        }
    }
}

// MARK: - Market Data Type

/// Classification of financial data.
enum MarketDataType: String, Codable, CaseIterable, Sendable {
    case index      // S&P 500, NASDAQ, Dow Jones
    case stock      // Individual equities
    case economic   // GDP, CPI, employment

    var displayName: String {
        switch self {
        case .index: "Index"
        case .stock: "Stock"
        case .economic: "Economic"
        }
    }

    var icon: String {
        switch self {
        case .index: "chart.line.uptrend.xyaxis"
        case .stock: "chart.bar"
        case .economic: "building.columns"
        }
    }
}

// MARK: - Market Data

/// Real-time and historical market data for a single symbol.
///
/// Updated periodically from Alpha Vantage (end-of-day/intraday)
/// and Finnhub (real-time quotes). Market data is refreshed
/// per `AppConstants.Cache.marketDataRefreshSeconds`.
///
/// - SeeAlso: Technical Architecture Document §5.1
/// - SeeAlso: `WatchListItem` for user-curated watch lists
@Model
final class MarketData: @unchecked Sendable {

    // MARK: Identity

    @Attribute(.unique) var id: UUID = UUID()
    var symbol: String = ""
    var name: String = ""

    // MARK: Classification

    /// Type of market data (index, stock, economic).
    var dataTypeRaw: String = "stock"

    // MARK: Price Data

    var currentPrice: Double = 0
    var previousClose: Double = 0
    var change: Double = 0
    var changePercent: Double = 0
    var dayHigh: Double = 0
    var dayLow: Double = 0
    var volume: Int64 = 0

    // MARK: Extended Metrics

    /// Market capitalization in millions (e.g., 3200000 = $3.2T).
    var marketCap: Double = 0
    /// Price-to-earnings ratio.
    var peRatio: Double = 0
    /// 52-week high price.
    var week52High: Double = 0
    /// 52-week low price.
    var week52Low: Double = 0

    // MARK: Classification

    /// Geographic region for regional grouping.
    var regionRaw: String = "Americas"

    // MARK: Timestamps

    var lastUpdated: Date = Date.now

    // MARK: User State

    var isWatched: Bool = false

    // MARK: Initialization

    init(
        symbol: String,
        name: String,
        dataType: MarketDataType = .stock,
        currentPrice: Double = 0,
        previousClose: Double = 0,
        change: Double = 0,
        changePercent: Double = 0,
        dayHigh: Double = 0,
        dayLow: Double = 0,
        volume: Int64 = 0,
        marketCap: Double = 0,
        peRatio: Double = 0,
        week52High: Double = 0,
        week52Low: Double = 0,
        region: MarketRegion = .americas,
        isWatched: Bool = false
    ) {
        self.id = UUID()
        self.symbol = symbol
        self.name = name
        self.dataTypeRaw = dataType.rawValue
        self.currentPrice = currentPrice
        self.previousClose = previousClose
        self.change = change
        self.changePercent = changePercent
        self.dayHigh = dayHigh
        self.dayLow = dayLow
        self.volume = volume
        self.marketCap = marketCap
        self.peRatio = peRatio
        self.week52High = week52High
        self.week52Low = week52Low
        self.regionRaw = region.rawValue
        self.lastUpdated = .now
        self.isWatched = isWatched
    }
}

// MARK: - Computed Properties

extension MarketData {

    /// Typed market data type.
    nonisolated var dataType: MarketDataType {
        MarketDataType(rawValue: dataTypeRaw) ?? .stock
    }

    /// Typed region.
    var region: MarketRegion {
        MarketRegion(rawValue: regionRaw) ?? .americas
    }

    /// Whether the price change is positive.
    var isPositive: Bool {
        change >= 0
    }

    /// Formatted change with sign (e.g., "+2.35" or "-1.12").
    var formattedChange: String {
        let sign = change >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.2f", change))"
    }

    /// Formatted percentage change (e.g., "+1.23%").
    var formattedChangePercent: String {
        let sign = changePercent >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.2f", changePercent))%"
    }

    /// Formatted current price.
    var formattedPrice: String {
        String(format: "%.2f", currentPrice)
    }

    /// Formatted market cap (e.g., "$3.2T", "$450.1B").
    var formattedMarketCap: String {
        guard marketCap > 0 else { return "—" }
        if marketCap >= 1_000_000 {
            return String(format: "$%.1fT", marketCap / 1_000_000)
        } else if marketCap >= 1_000 {
            return String(format: "$%.1fB", marketCap / 1_000)
        } else {
            return String(format: "$%.1fM", marketCap)
        }
    }

    /// Formatted P/E ratio.
    var formattedPERatio: String {
        guard peRatio > 0 else { return "—" }
        return String(format: "%.1f", peRatio)
    }

    /// Formatted 52-week range.
    var formatted52WeekRange: String {
        guard week52High > 0 else { return "—" }
        return String(format: "$%.2f – $%.2f", week52Low, week52High)
    }

    /// Whether the data is stale (older than refresh interval).
    var isStale: Bool {
        Date.now.timeIntervalSince(lastUpdated) > AppConstants.Cache.marketDataRefreshSeconds
    }
}
