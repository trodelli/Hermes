//
//  YouTubeAPIClient.swift
//  Hermes
//
//  Created for Phase 19: Content & AI Refinement.
//
//  Actor-isolated client for the YouTube Data API v3.
//  Fetches trending and keyword-matched videos using
//  API keys retrieved from the Keychain.
//
//  - SeeAlso: `AppConstants.API.YouTube` for endpoint configuration
//  - SeeAlso: `YouTubeSource` for normalization to `ContentItem`

import Foundation
import os.log

// MARK: - YouTube API Client

/// Fetches trending and search-matched videos from YouTube Data API v3.
///
/// Rate limited to 100 requests/day via `RateLimiter` with
/// `.youtube` provider (each search costs ~100 quota units of
/// the 10,000 daily allocation).
///
/// Usage:
/// ```swift
/// let videos = try await YouTubeAPIClient.shared.searchVideos(
///     keywords: ["artificial intelligence"],
///     maxResults: 10
/// )
/// ```
actor YouTubeAPIClient {

    // MARK: - Shared Instance

    static let shared = YouTubeAPIClient()

    // MARK: - Initialization

    private init() {}

    // MARK: - Public API

    /// Searches YouTube for videos matching the given keywords.
    ///
    /// Uses the `/youtube/v3/search` endpoint with `type=video`.
    /// Results are sorted by relevance by default.
    ///
    /// - Parameters:
    ///   - keywords: Search terms (joined with spaces).
    ///   - maxResults: Maximum number of results (max 50, default 10).
    ///   - order: Sort order — `relevance`, `date`, or `viewCount`.
    /// - Returns: Array of `YouTubeVideo` DTOs.
    /// - Throws: `HermesError.apiKeyMissing` if no YouTube key is configured.
    func searchVideos(
        keywords: [String],
        maxResults: Int = 10,
        order: String = "relevance"
    ) async throws -> [YouTubeVideo] {
        let apiKey = try await resolveAPIKey()
        let query = keywords.joined(separator: " ")

        let endpoint = Endpoint(
            baseURL: AppConstants.API.YouTube.baseURL,
            path: AppConstants.API.YouTube.searchPath,
            method: .get,
            headers: [:],
            queryParameters: [
                "part": "snippet",
                "q": query,
                "type": "video",
                "maxResults": String(min(maxResults, 50)),
                "order": order,
                "key": apiKey
            ],
            provider: .youtube
        )

        let response: YouTubeSearchResponse = try await NetworkClient.shared.request(endpoint)

        let videos = response.items.compactMap { item -> YouTubeVideo? in
            guard let videoId = item.id.videoId else { return nil }
            return YouTubeVideo(
                videoId: videoId,
                title: item.snippet.title,
                description: item.snippet.description,
                channelTitle: item.snippet.channelTitle,
                publishedAt: item.snippet.publishedAt,
                thumbnailURL: item.snippet.thumbnails.high?.url
                    ?? item.snippet.thumbnails.medium?.url
                    ?? item.snippet.thumbnails.defaultThumbnail?.url
            )
        }

        Logger.content.info("YouTube returned \(videos.count) videos for query: \(query)")
        return videos
    }

    // MARK: - Private Helpers

    /// Retrieves the YouTube API key from the Keychain.
    private func resolveAPIKey() async throws -> String {
        guard let key = try await KeychainService.shared.retrieveAPIKey(for: .youtube) else {
            throw HermesError.apiKeyMissing
        }
        return key
    }
}

// MARK: - YouTube Response DTOs

/// Top-level response from `/youtube/v3/search`.
struct YouTubeSearchResponse: Decodable, Sendable {
    let items: [YouTubeSearchItem]
    let pageInfo: YouTubePageInfo?
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        items = try container.decode([YouTubeSearchItem].self, forKey: .items)
        pageInfo = try container.decodeIfPresent(YouTubePageInfo.self, forKey: .pageInfo)
    }
    private enum CodingKeys: String, CodingKey { case items, pageInfo }
}

/// Page info from YouTube API response.
struct YouTubePageInfo: Decodable, Sendable {
    let totalResults: Int?
    let resultsPerPage: Int?
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        totalResults = try container.decodeIfPresent(Int.self, forKey: .totalResults)
        resultsPerPage = try container.decodeIfPresent(Int.self, forKey: .resultsPerPage)
    }
    private enum CodingKeys: String, CodingKey { case totalResults, resultsPerPage }
}

/// A single search result item.
struct YouTubeSearchItem: Decodable, Sendable {
    let id: YouTubeItemID
    let snippet: YouTubeSnippet
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(YouTubeItemID.self, forKey: .id)
        snippet = try container.decode(YouTubeSnippet.self, forKey: .snippet)
    }
    private enum CodingKeys: String, CodingKey { case id, snippet }
}

/// ID container for a YouTube resource.
struct YouTubeItemID: Decodable, Sendable {
    let kind: String?
    let videoId: String?
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        kind = try container.decodeIfPresent(String.self, forKey: .kind)
        videoId = try container.decodeIfPresent(String.self, forKey: .videoId)
    }
    private enum CodingKeys: String, CodingKey { case kind, videoId }
}

/// Snippet (metadata) for a YouTube resource.
struct YouTubeSnippet: Decodable, Sendable {
    let publishedAt: String
    let channelTitle: String
    let title: String
    let description: String
    let thumbnails: YouTubeThumbnails
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        publishedAt = try container.decode(String.self, forKey: .publishedAt)
        channelTitle = try container.decode(String.self, forKey: .channelTitle)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decode(String.self, forKey: .description)
        thumbnails = try container.decode(YouTubeThumbnails.self, forKey: .thumbnails)
    }
    private enum CodingKeys: String, CodingKey {
        case publishedAt, channelTitle, title, description, thumbnails
    }
}

/// Thumbnail collection for a YouTube video.
struct YouTubeThumbnails: Decodable, Sendable {
    let defaultThumbnail: YouTubeThumbnail?
    let medium: YouTubeThumbnail?
    let high: YouTubeThumbnail?

    enum CodingKeys: String, CodingKey {
        case defaultThumbnail = "default"
        case medium
        case high
    }

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        defaultThumbnail = try container.decodeIfPresent(YouTubeThumbnail.self, forKey: .defaultThumbnail)
        medium = try container.decodeIfPresent(YouTubeThumbnail.self, forKey: .medium)
        high = try container.decodeIfPresent(YouTubeThumbnail.self, forKey: .high)
    }
}

/// A single thumbnail image.
struct YouTubeThumbnail: Decodable, Sendable {
    let url: String
    let width: Int?
    let height: Int?
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        url = try container.decode(String.self, forKey: .url)
        width = try container.decodeIfPresent(Int.self, forKey: .width)
        height = try container.decodeIfPresent(Int.self, forKey: .height)
    }
    private enum CodingKeys: String, CodingKey { case url, width, height }
}

// MARK: - Normalized Video DTO

/// Simplified video representation after API response parsing.
///
/// Used by `YouTubeSource` for normalization into `ContentItem`.
struct YouTubeVideo: Sendable {
    let videoId: String
    let title: String
    let description: String
    let channelTitle: String
    let publishedAt: String
    let thumbnailURL: String?

    /// The full watch URL for this video.
    var watchURL: URL? {
        URL(string: "https://www.youtube.com/watch?v=\(videoId)")
    }
}
