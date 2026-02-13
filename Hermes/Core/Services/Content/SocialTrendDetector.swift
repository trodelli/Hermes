//
//  SocialTrendDetector.swift
//  Hermes
//
//  Created for Phase 21: Social Signal Monitoring Foundation.
//
//  Trend scoring algorithm that analyzes social feed items for
//  trending topics. Uses mention frequency, recency decay, and
//  topic clustering to identify what's gaining momentum.
//
//  - SeeAlso: `SocialSignalMonitor` for coordination
//  - SeeAlso: `HackerNewsRedditMonitor` for feed items

import Foundation
import os.log

// MARK: - Social Trend Detector

/// Detects trending topics from social feed items.
///
/// The algorithm:
/// 1. Extracts keywords from item titles
/// 2. Groups by keyword (topic clustering)
/// 3. Scores each cluster by frequency × recency decay
/// 4. Returns top-N topics above a minimum threshold
actor SocialTrendDetector {

    // MARK: - Configuration

    /// Maximum number of trending topics to return.
    private let maxTopics: Int

    /// Minimum score threshold for a topic to be considered trending.
    private let minimumTrendScore: Double

    /// Half-life for recency decay (in hours). Items older than
    /// this contribute half the weight.
    private let decayHalfLifeHours: Double

    // MARK: - Logger

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "trend-detector")

    // MARK: - Initialization

    init(
        maxTopics: Int = 10,
        minimumTrendScore: Double = 2.0,
        decayHalfLifeHours: Double = 6.0
    ) {
        self.maxTopics = maxTopics
        self.minimumTrendScore = minimumTrendScore
        self.decayHalfLifeHours = decayHalfLifeHours
    }

    // MARK: - Detection

    /// Detects trending topics from social feed items.
    ///
    /// - Parameter items: Social feed items from RSS sources.
    /// - Returns: Sorted list of trending topics (highest score first).
    func detectTrends(from items: [SocialFeedItem]) -> [TrendingTopic] {
        guard !items.isEmpty else { return [] }

        // Step 1: Extract keywords and build clusters
        var clusters: [String: [SocialFeedItem]] = [:]

        for item in items {
            let keywords = extractKeywords(from: item.title)
            for keyword in keywords {
                var existing = clusters[keyword] ?? []
                existing.append(item)
                clusters[keyword] = existing
            }
        }

        // Step 2: Score each cluster
        var topics: [TrendingTopic] = []

        for (keyword, clusterItems) in clusters {
            guard clusterItems.count >= 2 else { continue }  // Need at least 2 mentions

            let score = computeTrendScore(items: clusterItems)
            guard score >= minimumTrendScore else { continue }

            // Find the most recent item as representative
            let latest = clusterItems
                .sorted { $0.publishedAt > $1.publishedAt }
                .first!

            let sources = Set(clusterItems.map(\.source))

            let topic = TrendingTopic(
                keyword: keyword,
                score: score,
                mentionCount: clusterItems.count,
                sources: Array(sources),
                firstSeen: clusterItems.map(\.publishedAt).min() ?? .now,
                latestHeadline: latest.title,
                latestURL: latest.url
            )

            topics.append(topic)
        }

        // Step 3: Sort by score and return top N
        return topics
            .sorted { $0.score > $1.score }
            .prefix(maxTopics)
            .map { $0 }
    }

    // MARK: - Scoring

    /// Computes a trend score for a cluster of items.
    ///
    /// Score = Σ (recency_weight × source_weight)
    ///
    /// Items closer to the present get higher weight via exponential decay.
    private func computeTrendScore(items: [SocialFeedItem]) -> Double {
        let now = Date.now
        let decayLambda = log(2.0) / (decayHalfLifeHours * 3600)  // Decay constant

        var totalScore: Double = 0

        for item in items {
            let ageSeconds = max(0, now.timeIntervalSince(item.publishedAt))
            let recencyWeight = exp(-decayLambda * ageSeconds)
            let sourceWeight = item.source.trendWeight

            totalScore += recencyWeight * sourceWeight
        }

        return totalScore
    }

    // MARK: - Keyword Extraction

    /// Extracts significant keywords from a title.
    ///
    /// Filters out common stop words, short words, and returns
    /// the most significant terms.
    nonisolated func extractKeywords(from title: String) -> [String] {
        title.lowercased()
            .components(separatedBy: .alphanumerics.inverted)
            .filter { word in
                word.count > 4
                && !Self.stopWords.contains(word)
                && !Self.numberPattern.contains(where: { word.contains($0) })
            }
            .prefix(4)
            .map { String($0) }
    }

    /// Common stop words to exclude.
    private nonisolated static let stopWords: Set<String> = [
        "about", "after", "again", "asked", "based", "before",
        "being", "between", "could", "despite", "doing", "during",
        "every", "first", "found", "going", "great", "having",
        "https", "launch", "makes", "media", "month", "never",
        "other", "people", "place", "point", "really", "right",
        "should", "since", "still", "story", "their", "there",
        "these", "thing", "things", "think", "those", "three",
        "today", "under", "using", "wants", "watch", "where",
        "which", "while", "world", "would", "years", "you're"
    ]

    /// Number-like characters to exclude.
    private nonisolated static let numberPattern: [Character] = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]

    /// Helper for natural log.
    private nonisolated func log(_ x: Double) -> Double {
        Foundation.log(x)
    }
}

// MARK: - Trending Topic

/// A detected trending topic from social signals.
struct TrendingTopic: Sendable, Identifiable {
    let id = UUID()

    /// The primary keyword for this trend.
    let keyword: String

    /// Trend score (higher = more trending).
    let score: Double

    /// Number of mentions across sources.
    let mentionCount: Int

    /// Sources where this topic was mentioned.
    let sources: [SocialSource]

    /// When this topic was first detected.
    let firstSeen: Date

    /// Headline of the most recent item.
    let latestHeadline: String

    /// URL of the most recent item.
    let latestURL: URL?
}

// MARK: - Social Feed Item

/// A single item from a social RSS feed.
struct SocialFeedItem: Sendable {
    let title: String
    let url: URL?
    let publishedAt: Date
    let source: SocialSource
}

// MARK: - Social Source

/// Identifies the social platform source.
enum SocialSource: String, Sendable, CaseIterable {
    case hackerNews = "Hacker News"
    case redditTechnology = "r/technology"
    case redditProgramming = "r/programming"

    /// Weight for trend scoring (HN = higher quality signal).
    nonisolated var trendWeight: Double {
        switch self {
        case .hackerNews: 1.5
        case .redditTechnology: 1.0
        case .redditProgramming: 1.0
        }
    }
}
