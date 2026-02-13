//
//  PolygonAPIClient.swift
//  Hermes
//
//  Created on 11/02/2026.
//
//  Actor-isolated client for the Polygon.io Financial API.
//  Fetches real-time and historical stock market data including
//  snapshots, previous close, and aggregate bars. API key is
//  retrieved from the Keychain at call time.
//
//  - SeeAlso: `AppConstants.API.Polygon` for endpoint configuration
//  - SeeAlso: `ContentPipeline` for market data integration

import Foundation
import os.log

// MARK: - Polygon API Client

/// Fetches financial market data from Polygon.io.
///
/// Provides real-time and historical stock quotes, previous close
/// data, and market snapshots. Serves as an alternative financial
/// data provider alongside Finnhub and Alpha Vantage.
///
/// Rate limited to 5 requests/minute (free tier) via `RateLimiter`
/// with `.polygon` provider. Requires a Polygon.io API key stored
/// in the Keychain.
///
/// Usage:
/// ```swift
/// let quote = try await PolygonAPIClient.shared.fetchPreviousClose(symbol: "AAPL")
/// let marketData = PolygonAPIClient.shared.normalizeToMarketData(
///     bar: quote, symbol: "AAPL", name: "Apple Inc.", dataType: .stock
/// )
/// ```
actor PolygonAPIClient {

    // MARK: - Shared Instance

    static let shared = PolygonAPIClient()

    // MARK: - Initialization

    private init() {}

    // MARK: - Public API

    /// Fetches the previous day's OHLCV data for a symbol.
    ///
    /// Uses the `/v2/aggs/ticker/{ticker}/prev` endpoint.
    /// This is the most reliable endpoint for the free tier and
    /// provides previous close, open, high, low, and volume.
    ///
    /// - Parameter symbol: The stock ticker symbol (e.g., "AAPL").
    /// - Returns: The parsed `PolygonPreviousClose`.
    /// - Throws: `HermesError.apiKeyMissing` if no Polygon key is configured.
    func fetchPreviousClose(symbol: String) async throws -> PolygonBar {
        let apiKey = try await resolveAPIKey()

        let endpoint = Endpoint(
            baseURL: AppConstants.API.Polygon.baseURL,
            path: "\(AppConstants.API.Polygon.previousClosePath)/\(symbol)/prev",
            method: .get,
            queryParameters: [
                "adjusted": "true",
                "apiKey": apiKey
            ],
            provider: .polygon
        )

        let response: PolygonAggsResponse = try await NetworkClient.shared.request(endpoint)

        guard let bar = response.results.first else {
            Logger.market.warning("Polygon: no previous close data for \(symbol)")
            throw HermesError.dataNotAvailable
        }

        Logger.market.info("Polygon previous close for \(symbol): \(bar.c)")
        return bar
    }

    /// Fetches a snapshot for a single ticker.
    ///
    /// Uses the `/v2/snapshot/locale/us/markets/stocks/tickers/{ticker}` endpoint.
    /// Note: Requires a paid plan for real-time snapshot access.
    ///
    /// - Parameter symbol: The stock ticker symbol.
    /// - Returns: The parsed `PolygonTickerSnapshot`.
    /// - Throws: `HermesError.apiKeyMissing` if no Polygon key is configured.
    func fetchSnapshot(symbol: String) async throws -> PolygonTickerSnapshot {
        let apiKey = try await resolveAPIKey()

        let endpoint = Endpoint(
            baseURL: AppConstants.API.Polygon.baseURL,
            path: "\(AppConstants.API.Polygon.snapshotPath)/\(symbol)",
            method: .get,
            queryParameters: [
                "apiKey": apiKey
            ],
            provider: .polygon
        )

        let response: PolygonSnapshotResponse = try await NetworkClient.shared.request(endpoint)

        guard let ticker = response.ticker else {
            Logger.market.warning("Polygon: no snapshot data for \(symbol)")
            throw HermesError.dataNotAvailable
        }

        Logger.market.info("Polygon snapshot for \(symbol): \(ticker.lastTrade?.p ?? 0)")
        return ticker
    }

    /// Converts a `PolygonBar` (previous close) into a `MarketData` model.
    ///
    /// Called by `ContentPipeline` to normalize Polygon data
    /// into the unified `MarketData` format.
    ///
    /// - Parameters:
    ///   - bar: The Polygon bar data to convert.
    ///   - symbol: The ticker symbol.
    ///   - name: Display name for the company.
    ///   - dataType: The market data classification.
    /// - Returns: A new `MarketData` instance.
    nonisolated func normalizeToMarketData(
        bar: PolygonBar,
        symbol: String,
        name: String,
        dataType: MarketDataType = .stock
    ) -> MarketData {
        MarketData(
            symbol: symbol,
            name: name,
            dataType: dataType,
            currentPrice: bar.c,
            previousClose: bar.c, // Previous close bar: close IS the previous close
            change: 0, // Change computed at display time from current vs previous
            changePercent: 0,
            dayHigh: bar.h,
            dayLow: bar.l,
            volume: Int64(bar.v)
        )
    }

    // MARK: - Private Helpers

    private func resolveAPIKey() async throws -> String {
        guard let key = try await KeychainService.shared.retrieveAPIKey(for: .polygon) else {
            throw HermesError.apiKeyMissing
        }
        return key
    }
}

// MARK: - Response Models

/// Aggregates response from Polygon `/v2/aggs/ticker/{ticker}/prev`.
struct PolygonAggsResponse: Decodable, Sendable {
    let ticker: String?
    let queryCount: Int?
    let resultsCount: Int?
    let adjusted: Bool?
    let results: [PolygonBar]
    let status: String?
    let requestId: String?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        ticker = try container.decodeIfPresent(String.self, forKey: .ticker)
        queryCount = try container.decodeIfPresent(Int.self, forKey: .queryCount)
        resultsCount = try container.decodeIfPresent(Int.self, forKey: .resultsCount)
        adjusted = try container.decodeIfPresent(Bool.self, forKey: .adjusted)
        results = try container.decodeIfPresent([PolygonBar].self, forKey: .results) ?? []
        status = try container.decodeIfPresent(String.self, forKey: .status)
        requestId = try container.decodeIfPresent(String.self, forKey: .requestId)
    }

    private enum CodingKeys: String, CodingKey {
        case ticker, queryCount, resultsCount, adjusted, results, status
        case requestId = "request_id"
    }
}

/// A single OHLCV bar from Polygon.
struct PolygonBar: Decodable, Sendable {
    /// Open price
    let o: Double
    /// High price
    let h: Double
    /// Low price
    let l: Double
    /// Close price
    let c: Double
    /// Volume (weighted)
    let v: Double
    /// Volume-weighted average price
    let vw: Double?
    /// Timestamp (Unix ms)
    let t: Int64?
    /// Number of transactions
    let n: Int?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        o = try container.decode(Double.self, forKey: .o)
        h = try container.decode(Double.self, forKey: .h)
        l = try container.decode(Double.self, forKey: .l)
        c = try container.decode(Double.self, forKey: .c)
        v = try container.decode(Double.self, forKey: .v)
        vw = try container.decodeIfPresent(Double.self, forKey: .vw)
        t = try container.decodeIfPresent(Int64.self, forKey: .t)
        n = try container.decodeIfPresent(Int.self, forKey: .n)
    }

    private enum CodingKeys: String, CodingKey {
        case o, h, l, c, v, vw, t, n
    }
}

/// Snapshot response from Polygon.
struct PolygonSnapshotResponse: Decodable, Sendable {
    let status: String?
    let ticker: PolygonTickerSnapshot?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        ticker = try container.decodeIfPresent(PolygonTickerSnapshot.self, forKey: .ticker)
    }

    private enum CodingKeys: String, CodingKey {
        case status, ticker
    }
}

/// Ticker snapshot from Polygon.
struct PolygonTickerSnapshot: Decodable, Sendable {
    let day: PolygonBar?
    let lastTrade: PolygonLastTrade?
    let prevDay: PolygonBar?
    let todaysChange: Double?
    let todaysChangePerc: Double?
    let updated: Int64?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        day = try container.decodeIfPresent(PolygonBar.self, forKey: .day)
        lastTrade = try container.decodeIfPresent(PolygonLastTrade.self, forKey: .lastTrade)
        prevDay = try container.decodeIfPresent(PolygonBar.self, forKey: .prevDay)
        todaysChange = try container.decodeIfPresent(Double.self, forKey: .todaysChange)
        todaysChangePerc = try container.decodeIfPresent(Double.self, forKey: .todaysChangePerc)
        updated = try container.decodeIfPresent(Int64.self, forKey: .updated)
    }

    private enum CodingKeys: String, CodingKey {
        case day, lastTrade, prevDay, todaysChange, todaysChangePerc, updated
    }
}

/// Last trade data from Polygon snapshot.
struct PolygonLastTrade: Decodable, Sendable {
    /// Price
    let p: Double?
    /// Size
    let s: Int?
    /// Timestamp
    let t: Int64?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        p = try container.decodeIfPresent(Double.self, forKey: .p)
        s = try container.decodeIfPresent(Int.self, forKey: .s)
        t = try container.decodeIfPresent(Int64.self, forKey: .t)
    }

    private enum CodingKeys: String, CodingKey {
        case p, s, t
    }
}
