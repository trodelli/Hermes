//
//  AffinityCalculatorTests.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Affinity Calculator Tests

/// Tests for `AffinityCalculator` — pure computation service
/// for source and topic affinity scoring.
///
/// The calculator is a `Sendable` value type, so tests don't
/// need SwiftData or actor isolation — they run against plain
/// arrays of `InteractionSignal`.
@Suite("AffinityCalculator")
@MainActor
struct AffinityCalculatorTests {

    private let calculator = AffinityCalculator()

    // MARK: - Source Affinities

    @Test("computeSourceAffinities groups signals by source name")
    func sourceGrouping() {
        let (signals, sourceMap) = SignalFixtures.makeMultiSourceSignals()

        let results = calculator.computeSourceAffinities(from: signals, sourceNames: sourceMap)

        // Should have one result per unique source
        #expect(results.count == 3)
        let keys = Set(results.map(\.key))
        #expect(keys.contains("reuters"))
        #expect(keys.contains("techcrunch"))
        #expect(keys.contains("arxiv"))
    }

    @Test("computeSourceAffinities returns empty for empty input")
    func sourceEmpty() {
        let results = calculator.computeSourceAffinities(from: [], sourceNames: [:])
        #expect(results.isEmpty)
    }

    @Test("computeSourceAffinities normalizes scores to [0,1]")
    func sourceNormalization() {
        let (signals, sourceMap) = SignalFixtures.makeMultiSourceSignals()

        let results = calculator.computeSourceAffinities(from: signals, sourceNames: sourceMap)
        for result in results {
            #expect(result.score >= 0.0)
            #expect(result.score <= 1.0)
        }
    }

    @Test("Source with most signals gets highest score")
    func sourceHighestScore() {
        let (signals, sourceMap) = SignalFixtures.makeMultiSourceSignals()

        let results = calculator.computeSourceAffinities(from: signals, sourceNames: sourceMap)
        let sorted = results.sorted { $0.score > $1.score }

        // arxiv has 6 signals, techcrunch 4, reuters 2 → arxiv should score highest
        #expect(sorted.first?.key == "arxiv")
    }

    // MARK: - Topic Affinities

    @Test("computeTopicAffinities groups by keyword")
    func topicGrouping() {
        let signals = [
            SignalFixtures.makeSignal(keywords: ["ai", "finance"]),
            SignalFixtures.makeSignal(keywords: ["ai", "robotics"]),
            SignalFixtures.makeSignal(keywords: ["finance"])
        ]

        let results = calculator.computeTopicAffinities(from: signals)
        let keys = Set(results.map(\.key))

        #expect(keys.contains("ai"))
        #expect(keys.contains("finance"))
        #expect(keys.contains("robotics"))
    }

    @Test("computeTopicAffinities returns empty for signals with no keywords")
    func topicEmptyKeywords() {
        let signals = [
            SignalFixtures.makeSignal(keywords: []),
            SignalFixtures.makeSignal(keywords: [])
        ]

        let results = calculator.computeTopicAffinities(from: signals)
        #expect(results.isEmpty)
    }

    @Test("Topic affinities normalize to [0,1]")
    func topicNormalization() {
        let signals = [
            SignalFixtures.makeSignal(type: .saved, keywords: ["ai"]),
            SignalFixtures.makeSignal(type: .viewed, keywords: ["ai"]),
            SignalFixtures.makeSignal(type: .viewed, keywords: ["crypto"])
        ]

        let results = calculator.computeTopicAffinities(from: signals)
        for result in results {
            #expect(result.score >= 0.0)
            #expect(result.score <= 1.0)
        }
    }

    // MARK: - Determinism

    @Test("Same input produces same output")
    func determinism() {
        let signals = [
            SignalFixtures.makeSignal(keywords: ["ai", "ml"]),
            SignalFixtures.makeSignal(keywords: ["ai", "finance"])
        ]

        let run1 = calculator.computeTopicAffinities(from: signals)
        let run2 = calculator.computeTopicAffinities(from: signals)

        // Sort by key for comparison
        let sorted1 = run1.sorted { $0.key < $1.key }
        let sorted2 = run2.sorted { $0.key < $1.key }

        #expect(sorted1.count == sorted2.count)
        for (a, b) in zip(sorted1, sorted2) {
            #expect(a.key == b.key)
            #expect(a.score == b.score)
            #expect(a.signalCount == b.signalCount)
        }
    }

    // MARK: - Tier Merging

    @Test("mergeTiers blends with correct weights")
    func tierMerging() {
        let recentResults = [
            SignalFixtures.makeAffinityResult(key: "ai", score: 1.0, signalCount: 10)
        ]
        let monthlyResults = [
            SignalFixtures.makeAffinityResult(key: "ai", score: 0.5, signalCount: 5)
        ]
        let quarterlyResults = [
            SignalFixtures.makeAffinityResult(key: "ai", score: 0.2, signalCount: 2)
        ]

        let merged = calculator.mergeTiers([
            .recent: recentResults,
            .monthly: monthlyResults,
            .quarterly: quarterlyResults
        ])

        #expect(merged.count == 1)
        let aiResult = merged.first!
        // Expected: 1.0 * 0.50 + 0.5 * 0.35 + 0.2 * 0.15 = 0.50 + 0.175 + 0.03 = 0.705
        #expect(aiResult.score > 0.69)
        #expect(aiResult.score < 0.72)
    }

    @Test("mergeTiers handles single tier")
    func singleTier() {
        let results = [
            SignalFixtures.makeAffinityResult(key: "finance", score: 0.8, signalCount: 5)
        ]

        let merged = calculator.mergeTiers([.recent: results])

        #expect(merged.count == 1)
        // 0.8 * 0.5 = 0.4
        #expect(merged.first!.score > 0.39)
        #expect(merged.first!.score < 0.41)
    }

    @Test("mergeTiers handles empty tiers")
    func emptyTiers() {
        let merged = calculator.mergeTiers([:])
        #expect(merged.isEmpty)
    }
}
