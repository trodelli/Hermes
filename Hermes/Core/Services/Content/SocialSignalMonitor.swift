//
//  SocialSignalMonitor.swift
//  Hermes
//
//  Created for Phase 21: Social Signal Monitoring Foundation.
//
//  Base service that coordinates social trend detection from
//  community-driven sources. Aggregates signals from HackerNews
//  and Reddit RSS feeds, delegates trend scoring to
//  `SocialTrendDetector`, and provides trending topics to the
//  content ranking system.
//
//  - SeeAlso: `HackerNewsRedditMonitor` for feed fetching
//  - SeeAlso: `SocialTrendDetector` for trend scoring
//  - SeeAlso: `ContentRanker` for trend boost integration

import Foundation
import os.log

// MARK: - Social Signal Monitor

/// Coordinates social trend monitoring from RSS-based community sources.
///
/// Fetches content from HackerNews and Reddit via RSS, feeds items
/// into `SocialTrendDetector` for velocity analysis, and exposes
/// trending topics for the content ranking pipeline.
///
/// ```
/// ┌───────────────┐     ┌──────────────────────┐     ┌───────────────┐
/// │ HN/Reddit RSS │ ──▶ │ SocialSignalMonitor  │ ──▶ │ TrendingTopic │
/// │   (feeds)     │     │   (coordination)     │     │   (output)    │
/// └───────────────┘     └──────────────────────┘     └───────────────┘
///         │                       │
///         ▼                       ▼
///   RSSFeedClient        SocialTrendDetector
/// ```
actor SocialSignalMonitor {

    // MARK: - Dependencies

    private let feedMonitor: HackerNewsRedditMonitor
    private let trendDetector: SocialTrendDetector

    // MARK: - State

    /// The most recently computed trending topics.
    private(set) var trendingTopics: [TrendingTopic] = []

    /// Last refresh timestamp.
    private var lastRefresh: Date?

    /// Minimum interval between refreshes (15 minutes).
    private let refreshInterval: TimeInterval

    // MARK: - Logger

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "social-monitor")

    // MARK: - Initialization

    init(
        feedMonitor: HackerNewsRedditMonitor = HackerNewsRedditMonitor(),
        trendDetector: SocialTrendDetector = SocialTrendDetector(),
        refreshInterval: TimeInterval = 900  // 15 minutes
    ) {
        self.feedMonitor = feedMonitor
        self.trendDetector = trendDetector
        self.refreshInterval = refreshInterval
    }

    // MARK: - Public API

    /// Refreshes trending topics from social feeds.
    ///
    /// Skips refresh if called within the refresh interval unless
    /// `force` is true.
    ///
    /// - Parameter force: If true, refreshes regardless of interval.
    /// - Returns: Current trending topics.
    @discardableResult
    func refresh(force: Bool = false) async -> [TrendingTopic] {
        // Check cooldown
        if let lastRefresh, !force {
            let elapsed = Date.now.timeIntervalSince(lastRefresh)
            guard elapsed >= refreshInterval else {
                log.debug("Skipping social refresh — \(Int(self.refreshInterval - elapsed))s remaining")
                return trendingTopics
            }
        }

        log.info("Refreshing social signals...")

        // Fetch items from RSS feeds
        let socialItems = await feedMonitor.fetchAll()

        guard !socialItems.isEmpty else {
            log.debug("No social items fetched")
            return trendingTopics
        }

        log.debug("Fetched \(socialItems.count) social items")

        // Detect trends
        let topics = await trendDetector.detectTrends(from: socialItems)

        trendingTopics = topics
        lastRefresh = .now

        log.info("Detected \(topics.count) trending topics")

        return topics
    }

    /// Returns trending topics without refreshing.
    var currentTrends: [TrendingTopic] {
        trendingTopics
    }

    /// Whether enough time has elapsed for a refresh.
    var needsRefresh: Bool {
        guard let lastRefresh else { return true }
        return Date.now.timeIntervalSince(lastRefresh) >= refreshInterval
    }
}
