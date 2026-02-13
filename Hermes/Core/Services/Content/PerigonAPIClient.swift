//
//  PerigonAPIClient.swift
//  Hermes
//
//  Created on 11/02/2026.
//
//  Actor-isolated client for the Perigon News API.
//  Fetches AI-curated news articles with enriched metadata
//  and clustering. API key is retrieved from the Keychain
//  at call time.
//
//  - SeeAlso: `AppConstants.API.Perigon` for endpoint configuration
//  - SeeAlso: `PerigonSource` for normalization to `ContentItem`

import Foundation
import os.log

// MARK: - Perigon API Client

/// Fetches AI-curated news articles from the Perigon News API.
///
/// Perigon provides enriched article metadata including topics,
/// sentiment, categories, and source quality indicators.
///
/// Rate limited to 100 requests/day (free tier) via `RateLimiter`
/// with `.perigon` provider. Requires a Perigon API key stored
/// in the Keychain.
///
/// Usage:
/// ```swift
/// let articles = try await PerigonAPIClient.shared.fetchArticles(
///     keywords: ["artificial intelligence"],
///     limit: 20
/// )
/// ```
actor PerigonAPIClient {

    // MARK: - Shared Instance

    static let shared = PerigonAPIClient()

    // MARK: - Initialization

    private init() {}

    // MARK: - Public API

    /// Fetches news articles matching the given keywords.
    ///
    /// Uses the `/v1/all` endpoint to retrieve articles sorted
    /// by relevance with optional keyword filtering.
    ///
    /// - Parameters:
    ///   - keywords: Search terms to filter articles.
    ///   - limit: Maximum number of articles to return (default 20, max 100).
    ///   - category: Optional category filter (e.g., "Tech", "Business").
    /// - Returns: Array of `PerigonArticle` DTOs.
    /// - Throws: `HermesError.apiKeyMissing` if no Perigon key is configured.
    func fetchArticles(
        keywords: [String] = [],
        limit: Int = 20,
        category: String? = nil
    ) async throws -> [PerigonArticle] {
        let apiKey = try await resolveAPIKey()

        var queryParams: [String: String] = [
            "apiKey": apiKey,
            "sortBy": "date",
            "size": "\(min(limit, 100))",
            "showReprints": "false"
        ]

        if !keywords.isEmpty {
            queryParams["q"] = keywords.joined(separator: " OR ")
        }

        if let category = category {
            queryParams["category"] = category
        }

        let endpoint = Endpoint(
            baseURL: AppConstants.API.Perigon.baseURL,
            path: AppConstants.API.Perigon.allNewsPath,
            method: .get,
            queryParameters: queryParams,
            provider: .perigon
        )

        let response: PerigonResponse = try await NetworkClient.shared.request(endpoint)

        Logger.content.info("Perigon: fetched \(response.articles.count) articles")
        return response.articles
    }

    /// Fetches clustered news stories (grouped related articles).
    ///
    /// Uses the `/v1/stories/all` endpoint for topic-clustered coverage.
    ///
    /// - Parameters:
    ///   - keywords: Search terms to filter stories.
    ///   - limit: Maximum number of stories to return.
    /// - Returns: Array of `PerigonStory` DTOs.
    /// - Throws: `HermesError.apiKeyMissing` if no Perigon key is configured.
    func fetchStories(
        keywords: [String] = [],
        limit: Int = 10
    ) async throws -> [PerigonStory] {
        let apiKey = try await resolveAPIKey()

        var queryParams: [String: String] = [
            "apiKey": apiKey,
            "size": "\(min(limit, 100))"
        ]

        if !keywords.isEmpty {
            queryParams["q"] = keywords.joined(separator: " OR ")
        }

        let endpoint = Endpoint(
            baseURL: AppConstants.API.Perigon.baseURL,
            path: AppConstants.API.Perigon.storiesPath,
            method: .get,
            queryParameters: queryParams,
            provider: .perigon
        )

        let response: PerigonStoriesResponse = try await NetworkClient.shared.request(endpoint)

        Logger.content.info("Perigon: fetched \(response.stories.count) stories")
        return response.stories
    }

    // MARK: - Private Helpers

    private func resolveAPIKey() async throws -> String {
        guard let key = try await KeychainService.shared.retrieveAPIKey(for: .perigon) else {
            throw HermesError.apiKeyMissing
        }
        return key
    }
}

// MARK: - Response Models

/// Top-level response from Perigon `/v1/all`.
struct PerigonResponse: Decodable, Sendable {
    let status: Int
    let numResults: Int
    let articles: [PerigonArticle]

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decodeIfPresent(Int.self, forKey: .status) ?? 200
        numResults = try container.decodeIfPresent(Int.self, forKey: .numResults) ?? 0
        articles = try container.decodeIfPresent([PerigonArticle].self, forKey: .articles) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case status, numResults, articles
    }
}

/// A single article from the Perigon API.
struct PerigonArticle: Decodable, Sendable {
    let url: String
    let title: String
    let description: String?
    let content: String?
    let source: PerigonSource?
    let imageUrl: String?
    let pubDate: String?
    let authorsByline: String?
    let categories: [PerigonCategory]?
    let sentiment: PerigonSentiment?
    let topics: [PerigonTopic]?
    let country: String?
    let language: String?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        url = try container.decode(String.self, forKey: .url)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        content = try container.decodeIfPresent(String.self, forKey: .content)
        source = try container.decodeIfPresent(PerigonSource.self, forKey: .source)
        imageUrl = try container.decodeIfPresent(String.self, forKey: .imageUrl)
        pubDate = try container.decodeIfPresent(String.self, forKey: .pubDate)
        authorsByline = try container.decodeIfPresent(String.self, forKey: .authorsByline)
        categories = try container.decodeIfPresent([PerigonCategory].self, forKey: .categories)
        sentiment = try container.decodeIfPresent(PerigonSentiment.self, forKey: .sentiment)
        topics = try container.decodeIfPresent([PerigonTopic].self, forKey: .topics)
        country = try container.decodeIfPresent(String.self, forKey: .country)
        language = try container.decodeIfPresent(String.self, forKey: .language)
    }

    private enum CodingKeys: String, CodingKey {
        case url, title, description, content, source, imageUrl
        case pubDate, authorsByline, categories, sentiment, topics
        case country, language
    }
}

/// Source metadata from Perigon.
struct PerigonSource: Decodable, Sendable {
    let domain: String?
    let name: String?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        domain = try container.decodeIfPresent(String.self, forKey: .domain)
        name = try container.decodeIfPresent(String.self, forKey: .name)
    }

    private enum CodingKeys: String, CodingKey {
        case domain, name
    }
}

/// Category label from Perigon.
struct PerigonCategory: Decodable, Sendable {
    let name: String?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decodeIfPresent(String.self, forKey: .name)
    }

    private enum CodingKeys: String, CodingKey {
        case name
    }
}

/// Sentiment analysis from Perigon.
struct PerigonSentiment: Decodable, Sendable {
    let positive: Double?
    let negative: Double?
    let neutral: Double?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        positive = try container.decodeIfPresent(Double.self, forKey: .positive)
        negative = try container.decodeIfPresent(Double.self, forKey: .negative)
        neutral = try container.decodeIfPresent(Double.self, forKey: .neutral)
    }

    private enum CodingKeys: String, CodingKey {
        case positive, negative, neutral
    }
}

/// Topic label from Perigon.
struct PerigonTopic: Decodable, Sendable {
    let name: String?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        name = try container.decodeIfPresent(String.self, forKey: .name)
    }

    private enum CodingKeys: String, CodingKey {
        case name
    }
}

/// Top-level response from Perigon `/v1/stories/all`.
struct PerigonStoriesResponse: Decodable, Sendable {
    let status: Int
    let stories: [PerigonStory]

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decodeIfPresent(Int.self, forKey: .status) ?? 200
        stories = try container.decodeIfPresent([PerigonStory].self, forKey: .stories) ?? []
    }

    private enum CodingKeys: String, CodingKey {
        case status, stories
    }
}

/// A clustered story from Perigon.
struct PerigonStory: Decodable, Sendable {
    let title: String?
    let summary: String?
    let articles: [PerigonArticle]?
    let createdAt: String?
    let updatedAt: String?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        summary = try container.decodeIfPresent(String.self, forKey: .summary)
        articles = try container.decodeIfPresent([PerigonArticle].self, forKey: .articles)
        createdAt = try container.decodeIfPresent(String.self, forKey: .createdAt)
        updatedAt = try container.decodeIfPresent(String.self, forKey: .updatedAt)
    }

    private enum CodingKeys: String, CodingKey {
        case title, summary, articles, createdAt, updatedAt
    }
}
