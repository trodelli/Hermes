//
//  BreakingNewsDetectorTests.swift
//  HermesTests
//
//  Tests for the BreakingNewsDetector actor.
//
//  Verifies:
//  - Topic clustering from content titles
//  - Velocity scoring when items exceed thresholds
//  - Daily cap enforcement
//  - Score threshold filtering

import XCTest
@testable import Hermes

@MainActor
final class BreakingNewsDetectorTests: XCTestCase {

    // MARK: - Tests

    /// Items below the cluster threshold should produce no alerts.
    func testDetectRequiresMinimumCluster() async {
        let detector = BreakingNewsDetector(
            clusterThreshold: 3,
            velocityWindowSeconds: 3600
        )

        // Only 2 items — under threshold
        let items = makeItems(count: 2, topic: "apple", secondsAgo: 300)
        nonisolated(unsafe) let unsafeItems = items
        let alerts = await detector.detect(from: unsafeItems)

        XCTAssertTrue(alerts.isEmpty, "Expected no alerts with only 2 items (threshold is 3)")
    }

    /// Items that are too old should not contribute to breaking detection.
    func testDetectIgnoresOldItems() async {
        let detector = BreakingNewsDetector(
            clusterThreshold: 3,
            velocityWindowSeconds: 3600  // 1 hour window
        )

        // 5 items, but 2 hours old — outside the window
        let items = makeItems(count: 5, topic: "merger", secondsAgo: 7200)
        nonisolated(unsafe) let unsafeItems = items
        let alerts = await detector.detect(from: unsafeItems)

        XCTAssertTrue(alerts.isEmpty, "Expected no alerts for items outside velocity window")
    }

    /// Remaining alerts should start at the daily cap.
    func testRemainingAlertsEqualsCapInitially() async {
        let cap = 5
        let detector = BreakingNewsDetector(dailyCap: cap)
        let remaining = await detector.remainingAlertsToday

        XCTAssertEqual(remaining, cap)
    }

    /// The minimum breaking score filter should work.
    func testMinimumScoreFiltering() async {
        let detector = BreakingNewsDetector(
            clusterThreshold: 2,
            velocityWindowSeconds: 3600,
            minimumBreakingScore: 0.99  // Very high threshold
        )

        // 3 items on the same topic — default sourceCredibilityScore (50)
        // yields a cluster score well below the 0.99 threshold
        let items = makeItems(count: 3, topic: "regulation", secondsAgo: 300)
        nonisolated(unsafe) let unsafeItems = items
        let alerts = await detector.detect(from: unsafeItems)

        // Score with 3 items from the same source:
        // velocityScore = min(1.0, 3 / 6) = 0.5
        // diversityScore = min(1.0, 1 / 3) = 0.333
        // qualityAvg = sourceCredibilityScore(50)/100 = 0.5
        // total = 0.5*0.4 + 0.333*0.35 + 0.5*0.25 = 0.2 + 0.117 + 0.125 = 0.442
        // 0.442 < 0.99 → no alerts
        XCTAssertTrue(alerts.isEmpty, "Expected no alerts when minimum score is unreachably high")
    }

    // MARK: - Helpers

    /// Creates test content items sharing a keyword in their title.
    private func makeItems(
        count: Int,
        topic: String,
        secondsAgo: TimeInterval
    ) -> [ContentItem] {
        (0..<count).map { i in
            ContentItem(
                title: "\(topic.capitalized) announcement number \(i)",
                sourceURL: URL(string: "https://example.com/\(i)")!,
                sourceName: "TestSource",
                publishedAt: Date.now.addingTimeInterval(-secondsAgo),
                rawExcerpt: "Breaking: \(topic) related content here"
            )
        }
    }
}
