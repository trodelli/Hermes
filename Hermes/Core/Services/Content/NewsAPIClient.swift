//
//  NewsAPIClient.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import os.log

// MARK: - NewsAPI Client

/// Actor-isolated client for the NewsAPI service.
///
/// Fetches news articles from `newsapi.org` using the
/// `/v2/everything` and `/v2/top-headlines` endpoints.
/// API key is retrieved from the Keychain at call time.
///
/// Rate limited to 100 requests per day (free tier) via
/// `RateLimiter` with `.newsAPI` provider.
///
/// Usage:
/// ```swift
/// let client = NewsAPIClient.shared
/// let articles = try await client.fetchArticles(
///     keywords: ["artificial intelligence", "semiconductors"],
///     pageSize: 25
/// )
/// ```
///
/// - SeeAlso: `AppConstants.API.NewsAPI` for endpoint configuration
/// - SeeAlso: `NewsAPIResponse` for response models
actor NewsAPIClient {

    // MARK: - Shared Instance

    static let shared = NewsAPIClient()

    // MARK: - Initialization

    private init() {}

    // MARK: - Logging

    private let logger = Logger(subsystem: "theway.ink.Hermes", category: "content")

    // MARK: - Public API

    /// Fetches articles from NewsAPI matching the given keywords.
    ///
    /// Uses `/v2/everything` for keyword-based search across diverse, high-quality sources.
    /// Results are sorted by relevancy by default.
    ///
    /// - Parameters:
    ///   - keywords: Search terms to query (joined with OR logic).
    ///   - pageSize: Number of articles to return (max 100, default 25).
    ///   - sortBy: Sort order — `relevancy`, `publishedAt`, or `popularity`.
    ///   - language: Language code (default `en`).
    /// - Returns: Array of parsed `NewsAPIArticle` DTOs.
    /// - Throws: `HermesError.apiKeyMissing` if no NewsAPI key is configured.
    func fetchArticles(
        keywords: [String],
        pageSize: Int = 25,
        sortBy: String = "relevancy",
        language: String = "en"
    ) async throws -> [NewsAPIArticle] {
        let apiKey = try await resolveAPIKey()
        let query = keywords.joined(separator: " OR ")

        // Curated list of diverse, high-quality tech and AI sources
        let domains = "techcrunch.com,arstechnica.com,theverge.com,wired.com,reuters.com,technologyreview.com,venturebeat.com"

        let endpoint = Endpoint(
            baseURL: AppConstants.API.NewsAPI.baseURL,
            path: AppConstants.API.NewsAPI.everythingPath,
            method: .get,
            headers: ["X-Api-Key": apiKey],
            queryParameters: [
                "q": query,
                "domains": domains,
                "pageSize": String(min(pageSize, 100)),
                "sortBy": sortBy,
                "language": language
            ],
            provider: .newsAPI
        )

        let response: NewsAPIResponse = try await NetworkClient.shared.request(endpoint)

        logger.info("NewsAPI returned \(response.articles.count) articles for query: \(query)")
        return response.articles
    }

    /// Fetches top headlines from NewsAPI for a specific category or country.
    ///
    /// Uses `/v2/top-headlines` for breaking news and editorial picks.
    ///
    /// - Parameters:
    ///   - category: Category filter (e.g., `business`, `technology`).
    ///   - country: Country code (default `us`).
    ///   - pageSize: Number of articles to return (max 100, default 20).
    /// - Returns: Array of parsed `NewsAPIArticle` DTOs.
    func fetchTopHeadlines(
        category: String? = nil,
        country: String = "us",
        pageSize: Int = 20
    ) async throws -> [NewsAPIArticle] {
        let apiKey = try await resolveAPIKey()

        var queryParams: [String: String] = [
            "country": country,
            "pageSize": String(min(pageSize, 100))
        ]
        if let category {
            queryParams["category"] = category
        }

        let endpoint = Endpoint(
            baseURL: AppConstants.API.NewsAPI.baseURL,
            path: AppConstants.API.NewsAPI.topHeadlinesPath,
            method: .get,
            headers: ["X-Api-Key": apiKey],
            queryParameters: queryParams,
            provider: .newsAPI
        )

        let response: NewsAPIResponse = try await NetworkClient.shared.request(endpoint)

        logger.info("NewsAPI headlines returned \(response.articles.count) articles")
        return response.articles
    }

    /// Fetches articles specifically about M&A activity.
    ///
    /// Uses `/v2/everything` with M&A-specific keywords and broader
    /// financial domains (Reuters, Bloomberg, FT, CNBC) to source
    /// acquisition, merger, and takeover news that general tech
    /// feeds typically miss.
    ///
    /// Sorted by `publishedAt` because M&A news is time-sensitive —
    /// deal announcements lose relevance faster than analysis pieces.
    ///
    /// - Parameter pageSize: Number of articles to return (max 100, default 15).
    /// - Returns: Array of parsed `NewsAPIArticle` DTOs.
    /// - Throws: `HermesError.apiKeyMissing` if no NewsAPI key is configured.
    func fetchMAArticles(pageSize: Int = 15) async throws -> [NewsAPIArticle] {
        let apiKey = try await resolveAPIKey()

        // M&A-specific query — covers the primary deal terminology
        let query = "acquisition OR merger OR takeover OR buyout OR divestiture"

        // Broader financial domains than the general tech feed
        let domains = "reuters.com,bloomberg.com,ft.com,wsj.com,techcrunch.com,cnbc.com,theinformation.com"

        let endpoint = Endpoint(
            baseURL: AppConstants.API.NewsAPI.baseURL,
            path: AppConstants.API.NewsAPI.everythingPath,
            method: .get,
            headers: ["X-Api-Key": apiKey],
            queryParameters: [
                "q": query,
                "domains": domains,
                "pageSize": String(min(pageSize, 100)),
                "sortBy": "publishedAt",
                "language": "en"
            ],
            provider: .newsAPI
        )

        let response: NewsAPIResponse = try await NetworkClient.shared.request(endpoint)

        logger.info("NewsAPI M&A returned \(response.articles.count) articles")
        return response.articles
    }

    // MARK: - Private Helpers

    /// Retrieves the NewsAPI key from the Keychain.
    private func resolveAPIKey() async throws -> String {
        guard let key = try await KeychainService.shared.retrieveAPIKey(for: .newsAPI) else {
            throw HermesError.apiKeyMissing
        }
        return key
    }
}
