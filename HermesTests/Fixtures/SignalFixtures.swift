//
//  SignalFixtures.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Foundation
import SwiftData
@testable import Hermes

// MARK: - Signal Fixtures

/// Factory methods for `InteractionSignal` and `AffinityResult` test data.
///
/// Generates deterministic signals for personalization engine
/// and pattern analyzer testing.
@MainActor
enum SignalFixtures {

    // MARK: - Single Signal

    /// Creates a single `InteractionSignal` with configurable properties.
    static func makeSignal(
        contentItemId: UUID = UUID(),
        type: SignalType = .viewed,
        value: Double = 1.0,
        contentType: ContentType? = .news,
        keywords: [String] = ["technology", "artificial", "intelligence"],
        timestamp: Date = TestFixtures.referenceDate
    ) -> InteractionSignal {
        let signal = InteractionSignal(
            contentItemId: contentItemId,
            signalType: type,
            value: value,
            contentType: contentType,
            topicKeywords: keywords
        )
        // Override the auto-generated timestamp for deterministic tests
        signal.timestamp = timestamp
        return signal
    }

    // MARK: - Batches

    /// Creates a batch of signals across a range of hours for time pattern testing.
    ///
    /// Generates `count` signals spread across the given hour range,
    /// all on the same day as the reference date.
    static func makeHourlyBatch(
        count: Int = 24,
        peakHour: Int = 9,
        contentItemId: UUID = UUID()
    ) -> [InteractionSignal] {
        let calendar = Calendar.current
        let baseDate = calendar.startOfDay(for: TestFixtures.referenceDate)

        return (0..<count).map { i in
            let hour = i % 24
            // Give more weight to the peak hour
            let value: Double = (hour == peakHour) ? 3.0 : 1.0
            let date = calendar.date(bySettingHour: hour, minute: 30, second: 0, of: baseDate)!

            return makeSignal(
                contentItemId: contentItemId,
                type: .viewed,
                value: value,
                keywords: ["test"],
                timestamp: date
            )
        }
    }

    /// Creates a batch of signals concentrated in sessions for session analysis.
    ///
    /// Generates 3 sessions with gaps > 30 min between them.
    static func makeSessionBatch(
        contentItemId: UUID = UUID()
    ) -> [InteractionSignal] {
        let base = TestFixtures.referenceDate
        var signals: [InteractionSignal] = []

        // Session 1: 3 signals over 10 minutes
        for i in 0..<3 {
            signals.append(makeSignal(
                contentItemId: contentItemId,
                type: .viewed,
                keywords: ["session1"],
                timestamp: base.addingTimeInterval(Double(i) * 300) // 5-min gaps
            ))
        }

        // Session 2: 2 signals over 5 minutes (45 min gap from session 1)
        let session2Start = base.addingTimeInterval(45 * 60)
        for i in 0..<2 {
            signals.append(makeSignal(
                contentItemId: contentItemId,
                type: .expanded,
                keywords: ["session2"],
                timestamp: session2Start.addingTimeInterval(Double(i) * 300)
            ))
        }

        // Session 3: 4 signals over 15 minutes (60 min gap from session 2)
        let session3Start = session2Start.addingTimeInterval(65 * 60)
        for i in 0..<4 {
            signals.append(makeSignal(
                contentItemId: contentItemId,
                type: .saved,
                keywords: ["session3"],
                timestamp: session3Start.addingTimeInterval(Double(i) * 300)
            ))
        }

        return signals
    }

    // MARK: - Affinity Results

    /// Creates an `AffinityResult` for calculator tests.
    static func makeAffinityResult(
        category: AffinityCategory = .topic,
        key: String = "technology",
        score: Double = 0.8,
        signalCount: Int = 10
    ) -> AffinityResult {
        AffinityResult(
            category: category,
            key: key,
            score: score,
            signalCount: signalCount
        )
    }

    // MARK: - Multi-Source Signals

    /// Creates signals from multiple sources for source-affinity testing.
    ///
    /// Returns signals plus a contentItemId → sourceName mapping.
    static func makeMultiSourceSignals() -> (signals: [InteractionSignal], sourceMap: [UUID: String]) {
        let sources = ["reuters", "techcrunch", "arxiv"]
        var signals: [InteractionSignal] = []
        var sourceMap: [UUID: String] = [:]

        for (idx, source) in sources.enumerated() {
            let itemId = UUID()
            sourceMap[itemId] = source

            // Each source gets a different number of signals
            let signalCount = (idx + 1) * 2
            for j in 0..<signalCount {
                signals.append(makeSignal(
                    contentItemId: itemId,
                    type: SignalType.allCases[j % SignalType.allCases.count],
                    keywords: [source, "test"],
                    timestamp: TestFixtures.referenceDate.addingTimeInterval(Double(j) * -3600)
                ))
            }
        }

        return (signals, sourceMap)
    }
}
