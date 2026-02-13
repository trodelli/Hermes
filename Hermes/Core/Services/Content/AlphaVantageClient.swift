//
//  AlphaVantageClient.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import os.log

// MARK: - Alpha Vantage Client

/// Actor-isolated client for the Alpha Vantage financial data API.
///
/// Fetches stock quotes and time series data from `alphavantage.co`.
/// API key is retrieved from the Keychain at call time.
///
/// Rate limited to 25 requests per day (free tier) via
/// `RateLimiter` with `.alphaVantage` provider.
///
/// Usage:
/// ```swift
/// let client = AlphaVantageClient.shared
/// let quote = try await client.fetchQuote(symbol: "AAPL")
/// ```
///
/// - SeeAlso: `AppConstants.API.AlphaVantage` for endpoint configuration
/// - SeeAlso: `AlphaVantageQuote` for response model
actor AlphaVantageClient {

    // MARK: - Shared Instance

    static let shared = AlphaVantageClient()

    // MARK: - Initialization

    private init() {}

    // MARK: - Public API

    /// Fetches the latest stock quote for a symbol.
    ///
    /// Uses the `GLOBAL_QUOTE` function to retrieve the most
    /// recent price, change, volume, and previous close.
    ///
    /// - Parameter symbol: The stock ticker symbol (e.g., "AAPL").
    /// - Returns: The parsed `AlphaVantageQuote`.
    /// - Throws: `HermesError.apiKeyMissing` if no Alpha Vantage key is configured.
    func fetchQuote(symbol: String) async throws -> AlphaVantageQuote {
        let apiKey = try await resolveAPIKey()

        let endpoint = Endpoint(
            baseURL: AppConstants.API.AlphaVantage.baseURL,
            path: AppConstants.API.AlphaVantage.queryPath,
            method: .get,
            queryParameters: [
                "function": "GLOBAL_QUOTE",
                "symbol": symbol,
                "apikey": apiKey
            ],
            provider: .alphaVantage
        )

        let response: AlphaVantageGlobalQuoteResponse = try await NetworkClient.shared.request(endpoint)

        Logger.market.info("Alpha Vantage quote for \(symbol): \(response.globalQuote.price)")
        return response.globalQuote
    }

    /// Fetches daily time series data for a symbol.
    ///
    /// Uses the `TIME_SERIES_DAILY` function for historical OHLCV data.
    /// Returns up to 100 days of data (compact output size).
    ///
    /// - Parameter symbol: The stock ticker symbol.
    /// - Returns: The parsed time series response with metadata and daily data.
    func fetchDailyTimeSeries(symbol: String) async throws -> AlphaVantageTimeSeriesResponse {
        let apiKey = try await resolveAPIKey()

        let endpoint = Endpoint(
            baseURL: AppConstants.API.AlphaVantage.baseURL,
            path: AppConstants.API.AlphaVantage.queryPath,
            method: .get,
            queryParameters: [
                "function": "TIME_SERIES_DAILY",
                "symbol": symbol,
                "outputsize": "compact",
                "apikey": apiKey
            ],
            provider: .alphaVantage
        )

        let response: AlphaVantageTimeSeriesResponse = try await NetworkClient.shared.request(endpoint)

        Logger.market.info("Alpha Vantage time series for \(symbol): \(response.timeSeries.count) days")
        return response
    }

    /// Converts an `AlphaVantageQuote` into a `MarketData` model.
    ///
    /// Called by `ContentPipeline` to normalize market data
    /// from Alpha Vantage into the unified `MarketData` format.
    ///
    /// - Parameters:
    ///   - quote: The Alpha Vantage quote to convert.
    ///   - name: Display name for the symbol (e.g., "Apple Inc.").
    ///   - dataType: The market data classification.
    /// - Returns: A new `MarketData` instance.
    nonisolated func normalizeToMarketData(
        quote: AlphaVantageQuote,
        name: String,
        dataType: MarketDataType = .stock
    ) -> MarketData {
        let price = Double(quote.price) ?? 0
        let previousClose = Double(quote.previousClose) ?? 0
        let change = Double(quote.change) ?? 0
        let changePercentString = quote.changePercent.replacingOccurrences(of: "%", with: "")
        let changePercent = Double(changePercentString) ?? 0
        let high = Double(quote.high) ?? 0
        let low = Double(quote.low) ?? 0
        let volume = Int64(quote.volume) ?? 0

        return MarketData(
            symbol: quote.symbol,
            name: name,
            dataType: dataType,
            currentPrice: price,
            previousClose: previousClose,
            change: change,
            changePercent: changePercent,
            dayHigh: high,
            dayLow: low,
            volume: volume
        )
    }

    // MARK: - Private Helpers

    private func resolveAPIKey() async throws -> String {
        guard let key = try await KeychainService.shared.retrieveAPIKey(for: .alphaVantage) else {
            throw HermesError.apiKeyMissing
        }
        return key
    }
}
