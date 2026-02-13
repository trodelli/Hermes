//
//  SocialTrendDetectorTests.swift
//  HermesTests
//
//  Tests for the SocialTrendDetector actor.
//
//  Verifies:
//  - Keyword extraction from titles
//  - Trend scoring with recency decay
//  - Topic clustering across sources
//  - Minimum mention threshold

import XCTest
@testable import Hermes

@MainActor
final class SocialTrendDetectorTests: XCTestCase {

    // MARK: - Keyword Extraction

    func testExtractKeywordsFiltersShortWords() async {
        let detector = SocialTrendDetector()
        let keywords = await detector.extractKeywords(from: "The AI revolution is here")

        // "revolution" has 10 chars → included
        // "The" (3), "AI" (2), "is" (2), "here" (4) → excluded (< 5 chars)
        XCTAssertTrue(keywords.contains("revolution"), "Expected 'revolution' to be extracted")
        XCTAssertFalse(keywords.contains("here"), "Expected 'here' (4 chars) to be excluded")
    }

    func testExtractKeywordsFiltersStopWords() async {
        let detector = SocialTrendDetector()
        let keywords = await detector.extractKeywords(from: "People should think about things world")

        // All these are stop words
        XCTAssertTrue(keywords.isEmpty, "Expected all stop words to be filtered out")
    }

    func testExtractKeywordsLimitsCount() async {
        let detector = SocialTrendDetector()
        let keywords = await detector.extractKeywords(
            from: "Kubernetes Docker Container Microservice Architecture Infrastructure Deployment"
        )

        XCTAssertLessThanOrEqual(keywords.count, 4, "Expected at most 4 keywords")
    }

    // MARK: - Trend Detection

    func testDetectTrendsRequiresMinimumMentions() async {
        let detector = SocialTrendDetector()

        // Single item — should not produce trends (needs >= 2 mentions)
        let items: [SocialFeedItem] = [
            SocialFeedItem(
                title: "Quantum computing breakthrough",
                url: nil,
                publishedAt: .now,
                source: .hackerNews
            )
        ]

        let trends = await detector.detectTrends(from: items)
        XCTAssertTrue(trends.isEmpty, "Expected no trends from a single item")
    }

    func testDetectTrendsFindsClusteredTopics() async {
        let detector = SocialTrendDetector(minimumTrendScore: 0.1)

        // Multiple items sharing the keyword "kubernetes"
        let items: [SocialFeedItem] = [
            SocialFeedItem(
                title: "Kubernetes 2.0 released with major improvements",
                url: URL(string: "https://hn.example.com/1"),
                publishedAt: .now,
                source: .hackerNews
            ),
            SocialFeedItem(
                title: "Why Kubernetes matters for enterprise cloud",
                url: URL(string: "https://reddit.example.com/1"),
                publishedAt: Date.now.addingTimeInterval(-1800),
                source: .redditTechnology
            ),
            SocialFeedItem(
                title: "Getting started with Kubernetes deployment",
                url: URL(string: "https://reddit.example.com/2"),
                publishedAt: Date.now.addingTimeInterval(-3600),
                source: .redditProgramming
            ),
        ]

        let trends = await detector.detectTrends(from: items)

        // Should find "kubernetes" as a trending keyword
        let kubernetesMatch = trends.first(where: { $0.keyword == "kubernetes" })
        XCTAssertNotNil(kubernetesMatch, "Expected 'kubernetes' to be a trending topic")
        XCTAssertEqual(kubernetesMatch?.mentionCount, 3)
    }

    func testDetectTrendsAppliesRecencyDecay() async {
        let detector = SocialTrendDetector(
            minimumTrendScore: 0.1,
            decayHalfLifeHours: 6.0
        )

        // Recent items
        let recentItems: [SocialFeedItem] = [
            SocialFeedItem(title: "Quantum computing recent update", url: nil, publishedAt: .now, source: .hackerNews),
            SocialFeedItem(title: "Quantum computing latest news", url: nil, publishedAt: Date.now.addingTimeInterval(-300), source: .redditTechnology),
        ]

        // Old items (24 hours ago — well past the 6-hour half-life)
        let oldItems: [SocialFeedItem] = [
            SocialFeedItem(title: "Machine learning ancient history", url: nil, publishedAt: Date.now.addingTimeInterval(-86400), source: .hackerNews),
            SocialFeedItem(title: "Machine learning yesterday topic", url: nil, publishedAt: Date.now.addingTimeInterval(-86400), source: .redditTechnology),
        ]

        let recentTrends = await detector.detectTrends(from: recentItems)
        let oldTrends = await detector.detectTrends(from: oldItems)

        let recentScore = recentTrends.first(where: { $0.keyword == "quantum" })?.score ?? 0
        let oldScore = oldTrends.first(where: { $0.keyword == "machine" })?.score ?? 0

        XCTAssertGreaterThan(recentScore, oldScore, "Recent items should score higher than old items due to decay")
    }

    // MARK: - Social Source

    func testHackerNewsWeightsHigher() {
        XCTAssertGreaterThan(
            SocialSource.hackerNews.trendWeight,
            SocialSource.redditTechnology.trendWeight,
            "HackerNews should have higher trend weight than Reddit"
        )
    }

    func testAllSourcesHavePositiveWeight() {
        for source in SocialSource.allCases {
            XCTAssertGreaterThan(source.trendWeight, 0, "\(source.rawValue) should have positive weight")
        }
    }
}
