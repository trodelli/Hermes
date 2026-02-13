//
//  BreakingNewsDetector.swift
//  Hermes
//
//  Created for Phase 21: Advanced Notification Features.
//
//  Identifies trending/breaking stories by analyzing content
//  velocity and engagement signals. Works with the existing
//  `NotificationService` to trigger breaking news notifications
//  for Active-tier users.
//
//  Detection strategy:
//  1. Monitors recent content items for topic clusters
//  2. Detects rapid ingestion velocity (many items on same topic)
//  3. Scores by source credibility and topic relevance
//  4. Enforces daily cap to prevent notification fatigue
//
//  - SeeAlso: `NotificationService` for notification delivery
//  - SeeAlso: `ContentRanker` for relevance scoring
//  - SeeAlso: `SmartNotificationScheduler` for timing logic

import Foundation
import SwiftData
import os.log

// MARK: - Breaking News Detector

/// Detects breaking news events from content velocity and topic clustering.
///
/// The detector works by analyzing batches of recently ingested content
/// items. When multiple items from different sources converge on the
/// same topic within a short window, it signals a breaking story.
///
/// Usage:
/// ```swift
/// let detector = BreakingNewsDetector()
/// let alerts = detector.detect(from: recentItems)
/// for alert in alerts {
///     await notificationService.scheduleBreakingNews(alert)
/// }
/// ```
actor BreakingNewsDetector {

    // MARK: - Configuration

    /// Minimum number of items on the same topic to trigger breaking detection.
    private let clusterThreshold: Int

    /// Time window (in seconds) within which items must appear.
    private let velocityWindowSeconds: TimeInterval

    /// Maximum breaking alerts per day to prevent fatigue.
    private let dailyCap: Int

    /// Minimum score for an item to be considered a breaking alert.
    private let minimumBreakingScore: Double

    // MARK: - State

    /// Number of breaking alerts sent today.
    private var alertsSentToday: Int = 0

    /// Date of the last reset.
    private var lastResetDate: Date = .now

    // MARK: - Logger

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "breaking-news")

    // MARK: - Initialization

    init(
        clusterThreshold: Int = 3,
        velocityWindowSeconds: TimeInterval = 3600,  // 1 hour
        dailyCap: Int = 5,
        minimumBreakingScore: Double = 0.7
    ) {
        self.clusterThreshold = clusterThreshold
        self.velocityWindowSeconds = velocityWindowSeconds
        self.dailyCap = dailyCap
        self.minimumBreakingScore = minimumBreakingScore
    }

    // MARK: - Detection

    /// Analyzes a batch of recently ingested content items for breaking stories.
    ///
    /// Groups items by topic keywords, measures cluster velocity,
    /// and returns the most significant topic as a breaking alert
    /// if it exceeds the threshold.
    ///
    /// - Parameter items: Recently ingested content items.
    /// - Returns: Breaking news alerts (may be empty).
    func detect(from items: [ContentItem]) -> [BreakingNewsAlert] {
        resetDailyCountIfNeeded()

        guard alertsSentToday < dailyCap else {
            log.debug("Daily breaking news cap reached (\(self.dailyCap))")
            return []
        }

        let cutoff = Date.now.addingTimeInterval(-velocityWindowSeconds)
        let recentItems = items.filter { $0.publishedAt > cutoff }

        guard recentItems.count >= clusterThreshold else {
            return []
        }

        // Build topic clusters from content titles and categories
        let clusters = buildTopicClusters(from: recentItems)

        // Score each cluster
        var alerts: [BreakingNewsAlert] = []

        for (topic, clusterItems) in clusters {
            guard clusterItems.count >= clusterThreshold else { continue }

            let score = scoreCluster(topic: topic, items: clusterItems)

            guard score >= minimumBreakingScore else { continue }

            // Find the best representative item
            let representative = clusterItems
                .sorted { $0.sourceCredibilityScore > $1.sourceCredibilityScore }
                .first!

            let remainingToday = dailyCap - alertsSentToday
            guard remainingToday > 0 else { break }

            let sourceCount = uniqueSourceCount(clusterItems)
            let itemCount = clusterItems.count

            let alert = BreakingNewsAlert(
                topic: topic,
                headline: representative.title,
                sourceCount: sourceCount,
                score: score,
                representativeItemID: representative.persistentModelID,
                detectedAt: .now
            )

            alerts.append(alert)
            alertsSentToday += 1

            log.info(
                "Breaking news detected: \(topic) (score: \(String(format: "%.2f", score)), \(itemCount) items, \(sourceCount) sources)"
            )
        }

        return alerts
    }

    /// Returns the number of remaining alerts allowed today.
    var remainingAlertsToday: Int {
        resetDailyCountIfNeeded()
        return max(0, dailyCap - alertsSentToday)
    }

    // MARK: - Topic Clustering

    /// Groups items by extracting topic keywords from titles and categories.
    private func buildTopicClusters(from items: [ContentItem]) -> [String: [ContentItem]] {
        var clusters: [String: [ContentItem]] = [:]

        for item in items {
            let keywords = extractKeywords(from: item)

            for keyword in keywords {
                var existing = clusters[keyword] ?? []
                existing.append(item)
                clusters[keyword] = existing
            }
        }

        return clusters
    }

    /// Extracts significant keywords from a content item.
    ///
    /// Uses the item's category and title words, filtering out
    /// common stop words and short tokens.
    private func extractKeywords(from item: ContentItem) -> [String] {
        var keywords: [String] = []

        // Use content type as a primary keyword
        keywords.append(item.contentTypeRaw.lowercased())

        // Extract significant words from the title
        let titleWords = item.title.lowercased()
            .components(separatedBy: .alphanumerics.inverted)
            .filter { $0.count > 4 && !Self.stopWords.contains($0) }

        keywords.append(contentsOf: titleWords.prefix(3))

        return keywords
    }

    /// Common stop words to exclude from keyword extraction.
    private nonisolated static let stopWords: Set<String> = [
        "about", "after", "again", "before", "being", "between",
        "could", "despite", "during", "every", "first", "found",
        "going", "great", "having", "month", "never", "other",
        "people", "should", "still", "their", "there", "these",
        "thing", "think", "those", "today", "under", "using",
        "which", "while", "world", "would", "years"
    ]

    // MARK: - Cluster Scoring

    /// Scores a topic cluster based on velocity, source diversity,
    /// and content quality.
    private func scoreCluster(topic: String, items: [ContentItem]) -> Double {
        let velocityScore = min(1.0, Double(items.count) / Double(clusterThreshold * 3))
        let diversityScore = min(1.0, Double(uniqueSourceCount(items)) / 3.0)
        let qualityAvg = items
            .map { Double($0.sourceCredibilityScore) / 100.0 }
            .reduce(0.0, +) / max(1.0, Double(items.count))

        // Weighted combination
        return velocityScore * 0.4 + diversityScore * 0.35 + qualityAvg * 0.25
    }

    private func uniqueSourceCount(_ items: [ContentItem]) -> Int {
        Set(items.map(\.sourceName)).count
    }

    // MARK: - Daily Reset

    private func resetDailyCountIfNeeded() {
        let calendar = Calendar.current
        if !calendar.isDate(lastResetDate, inSameDayAs: .now) {
            alertsSentToday = 0
            lastResetDate = .now
        }
    }
}

// MARK: - Breaking News Alert

/// A detected breaking news event.
struct BreakingNewsAlert: Sendable, Identifiable {
    let id = UUID()

    /// The topic keyword that triggered detection.
    let topic: String

    /// The headline of the most representative article.
    let headline: String

    /// Number of distinct sources reporting this topic.
    let sourceCount: Int

    /// Breaking news score (0.0–1.0).
    let score: Double

    /// The SwiftData persistent model ID of the representative item.
    let representativeItemID: PersistentIdentifier

    /// When the breaking event was detected.
    let detectedAt: Date
}
