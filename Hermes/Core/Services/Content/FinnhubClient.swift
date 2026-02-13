//
//  FinnhubClient.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import os.log

// MARK: - Finnhub Client

/// Actor-isolated client for the Finnhub financial data API.
///
/// Fetches real-time stock quotes, company profiles, and symbol
/// search results from `finnhub.io`. API key is retrieved from
/// the Keychain at call time.
///
/// Rate limited to 60 requests per minute (free tier) via
/// `RateLimiter` with `.finnhub` provider.
///
/// - SeeAlso: `AppConstants.API.Finnhub` for endpoint configuration
/// - SeeAlso: `FinnhubQuote`, `FinnhubCompanyProfile` for response models
actor FinnhubClient {

    // MARK: - Shared Instance

    static let shared = FinnhubClient()

    // MARK: - Initialization

    private init() {}

    // MARK: - Public API

    /// Fetches a real-time stock quote for a symbol.
    ///
    /// - Parameter symbol: The stock ticker symbol (e.g., "AAPL").
    /// - Returns: The parsed `FinnhubQuote`.
    /// - Throws: `HermesError.apiKeyMissing` if no Finnhub key is configured.
    func fetchQuote(symbol: String) async throws -> FinnhubQuote {
        let apiKey = try await resolveAPIKey()

        let endpoint = Endpoint(
            baseURL: AppConstants.API.Finnhub.baseURL,
            path: AppConstants.API.Finnhub.quotePath,
            method: .get,
            queryParameters: [
                "symbol": symbol,
                "token": apiKey
            ],
            provider: .finnhub
        )

        let quote: FinnhubQuote = try await NetworkClient.shared.request(endpoint)

        Logger.market.info("Finnhub quote for \(symbol): \(quote.c)")
        return quote
    }

    /// Fetches a company profile for a symbol.
    ///
    /// - Parameter symbol: The stock ticker symbol.
    /// - Returns: The parsed `FinnhubCompanyProfile`.
    func fetchCompanyProfile(symbol: String) async throws -> FinnhubCompanyProfile {
        let apiKey = try await resolveAPIKey()

        let endpoint = Endpoint(
            baseURL: AppConstants.API.Finnhub.baseURL,
            path: AppConstants.API.Finnhub.profilePath,
            method: .get,
            queryParameters: [
                "symbol": symbol,
                "token": apiKey
            ],
            provider: .finnhub
        )

        let profile: FinnhubCompanyProfile = try await NetworkClient.shared.request(endpoint)

        Logger.market.info("Finnhub profile for \(symbol): \(profile.name ?? "unknown")")
        return profile
    }

    /// Searches for stock symbols matching a query.
    ///
    /// - Parameter query: The search term (company name or symbol fragment).
    /// - Returns: Array of `FinnhubSearchResult`.
    func searchSymbols(query: String) async throws -> [FinnhubSearchResult] {
        let apiKey = try await resolveAPIKey()

        let endpoint = Endpoint(
            baseURL: AppConstants.API.Finnhub.baseURL,
            path: AppConstants.API.Finnhub.searchPath,
            method: .get,
            queryParameters: [
                "q": query,
                "token": apiKey
            ],
            provider: .finnhub
        )

        let response: FinnhubSearchResponse = try await NetworkClient.shared.request(endpoint)

        Logger.market.info("Finnhub search '\(query)' returned \(response.result.count) results")
        return response.result
    }

    /// Converts a `FinnhubQuote` into a `MarketData` model.
    ///
    /// Called by `ContentPipeline` to normalize Finnhub data
    /// into the unified `MarketData` format.
    ///
    /// - Parameters:
    ///   - quote: The Finnhub quote to convert.
    ///   - symbol: The ticker symbol.
    ///   - name: Display name for the company.
    ///   - dataType: The market data classification.
    /// - Returns: A new `MarketData` instance.
    nonisolated func normalizeToMarketData(
        quote: FinnhubQuote,
        symbol: String,
        name: String,
        dataType: MarketDataType = .stock
    ) -> MarketData {
        MarketData(
            symbol: symbol,
            name: name,
            dataType: dataType,
            currentPrice: quote.c,
            previousClose: quote.pc,
            change: quote.d ?? 0,
            changePercent: quote.dp ?? 0,
            dayHigh: quote.h,
            dayLow: quote.l,
            volume: 0  // Finnhub quote endpoint doesn't return volume
        )
    }

    // MARK: - Private Helpers

    private func resolveAPIKey() async throws -> String {
        guard let key = try await KeychainService.shared.retrieveAPIKey(for: .finnhub) else {
            throw HermesError.apiKeyMissing
        }
        return key
    }
}
