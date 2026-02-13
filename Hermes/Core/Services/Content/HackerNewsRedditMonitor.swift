//
//  HackerNewsRedditMonitor.swift
//  Hermes
//
//  Created for Phase 21: Social Signal Monitoring Foundation.
//
//  RSS-based social feed monitor for HackerNews and Reddit.
//  Uses the existing `RSSFeedClient` to fetch and parse feeds,
//  mapping them into `SocialFeedItem` for trend detection.
//
//  Feed sources:
//  - HackerNews front page: https://hnrss.org/frontpage
//  - Reddit r/technology: https://www.reddit.com/r/technology/.rss
//  - Reddit r/programming: https://www.reddit.com/r/programming/.rss
//
//  - SeeAlso: `RSSFeedClient` for feed parsing
//  - SeeAlso: `SocialSignalMonitor` for coordination
//  - SeeAlso: `SocialTrendDetector` for trend analysis

import Foundation
import os.log

// MARK: - HackerNews Reddit Monitor

/// Fetches and normalizes content from HackerNews and Reddit RSS feeds.
///
/// Delegates all RSS parsing to the existing `RSSFeedClient.shared` actor
/// and maps results into `SocialFeedItem` for trend analysis.
actor HackerNewsRedditMonitor {

    // MARK: - Feed Definitions

    /// RSS feed endpoints grouped by social source.
    private nonisolated static let feedDefinitions: [(url: URL, sourceName: String, source: SocialSource)] = [
        (URL(string: "https://hnrss.org/frontpage")!, "Hacker News", .hackerNews),
        (URL(string: "https://www.reddit.com/r/technology/.rss")!, "r/technology", .redditTechnology),
        (URL(string: "https://www.reddit.com/r/programming/.rss")!, "r/programming", .redditProgramming),
    ]

    // MARK: - Logger

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "social-feeds")

    // MARK: - Fetching

    /// Fetches items from all social RSS feeds.
    ///
    /// Uses `RSSFeedClient.shared.fetchFeeds` for concurrent fetching,
    /// then maps each `RSSItem` to a `SocialFeedItem` with proper
    /// source attribution.
    ///
    /// - Returns: Social feed items from all sources.
    func fetchAll() async -> [SocialFeedItem] {
        // Build the source lookup: sourceName → SocialSource
        let sourceLookup = Dictionary(
            uniqueKeysWithValues: Self.feedDefinitions.map { ($0.sourceName, $0.source) }
        )

        // Build the feeds array for RSSFeedClient
        let feeds = Self.feedDefinitions.map { (url: $0.url, sourceName: $0.sourceName) }

        // Fetch all feeds concurrently via the shared client
        let rssItems = await RSSFeedClient.shared.fetchFeeds(feeds)

        // Map RSSItem → SocialFeedItem
        let socialItems = rssItems.compactMap { item -> SocialFeedItem? in
            guard let source = sourceLookup[item.sourceName] else { return nil }

            return SocialFeedItem(
                title: item.title,
                url: URL(string: item.link),
                publishedAt: item.pubDate ?? .now,
                source: source
            )
        }

        log.info("Fetched \(socialItems.count) social items from \(Self.feedDefinitions.count) feeds")
        return socialItems
    }
}
