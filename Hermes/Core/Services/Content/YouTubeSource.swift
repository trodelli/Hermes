//
//  YouTubeSource.swift
//  Hermes
//
//  Created for Phase 19: Content & AI Refinement.
//
//  Normalizes YouTube DTOs into `ContentItem` models
//  for integration with the content pipeline.
//
//  - SeeAlso: `YouTubeAPIClient` for fetching
//  - SeeAlso: `ContentPipeline` for pipeline integration

import Foundation

// MARK: - YouTube Source Normalizer

/// Converts YouTube videos into `ContentItem` models.
///
/// Maps YouTube fields → ContentItem:
/// - `title` → `title`
/// - `description` → `rawExcerpt`
/// - `watchURL` → `sourceURL`
/// - `channelTitle` → `sourceName` / `author`
/// - `publishedAt` → `publishedAt`
/// - `thumbnailURL` → `imageURL`
enum YouTubeSource {

    /// Normalizes an array of YouTube videos into content items.
    ///
    /// - Parameter videos: YouTube videos to normalize.
    /// - Returns: Array of `ContentItem` models.
    @MainActor
    static func normalize(videos: [YouTubeVideo]) -> [ContentItem] {
        videos.compactMap { video -> ContentItem? in
            guard let url = video.watchURL else { return nil }
            guard !video.title.isEmpty else { return nil }

            return ContentItem(
                title: video.title,
                sourceURL: url,
                sourceName: "YouTube — \(video.channelTitle)",
                sourceTier: .social,
                sourceCredibilityScore: 50,
                author: video.channelTitle,
                publishedAt: parseISO8601(video.publishedAt) ?? .now,
                contentType: .commentary,
                rawExcerpt: String(video.description.prefix(500)),
                rawContent: nil,
                imageURL: video.thumbnailURL.flatMap { URL(string: $0) }
            )
        }
    }

    // MARK: - Helpers

    private static func parseISO8601(_ string: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: string)
            ?? ISO8601DateFormatter().date(from: string)
    }
}
