//
//  TimePatternAnalyzerTests.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Testing
import Foundation
import SwiftData
@testable import Hermes

// MARK: - Time Pattern Analyzer Tests

/// Tests for `TimePatternAnalyzer` — temporal engagement pattern analysis.
///
/// The analyzer reads `InteractionSignal` records from SwiftData
/// and computes hourly/weekly distributions and session statistics.
@Suite("TimePatternAnalyzer")
@MainActor
struct TimePatternAnalyzerTests {

    private let analyzer = TimePatternAnalyzer.shared

    // MARK: - Insufficient Signals

    @Test("Returns nil for insufficient signals")
    func insufficientSignals() throws {
        let context = try TestContainer.createContext()

        // Insert only 2 signals (below threshold of 3)
        let signals = [
            SignalFixtures.makeSignal(timestamp: .now),
            SignalFixtures.makeSignal(timestamp: .now.addingTimeInterval(-60))
        ]
        for signal in signals {
            context.insert(signal)
        }
        try context.save()

        let result = analyzer.analyze(tier: .recent, modelContext: context)
        #expect(result == nil)
    }

    // MARK: - Hourly Distribution

    @Test("Hourly distribution has 24 bins")
    func hourlyBinCount() throws {
        let context = try TestContainer.createContext()

        let signals = SignalFixtures.makeHourlyBatch(count: 24)
        for signal in signals {
            context.insert(signal)
        }
        try context.save()

        let result = analyzer.analyze(tier: .quarterly, modelContext: context)
        #expect(result != nil)
        #expect(result?.hourlyDistribution.count == 24)
    }

    @Test("Hourly distribution sums to approximately 1.0")
    func hourlyDistributionNormalized() throws {
        let context = try TestContainer.createContext()

        let signals = SignalFixtures.makeHourlyBatch(count: 24)
        for signal in signals {
            context.insert(signal)
        }
        try context.save()

        let result = analyzer.analyze(tier: .quarterly, modelContext: context)
        guard let dist = result?.hourlyDistribution else {
            Issue.record("Should have hourly distribution")
            return
        }

        let sum = dist.reduce(0, +)
        #expect(sum > 0.95 && sum < 1.05, "Sum should be ~1.0, got \(sum)")
    }

    // MARK: - Day of Week

    @Test("Day-of-week distribution has 7 bins")
    func weeklyBinCount() throws {
        let context = try TestContainer.createContext()

        let signals = SignalFixtures.makeHourlyBatch(count: 24)
        for signal in signals {
            context.insert(signal)
        }
        try context.save()

        let result = analyzer.analyze(tier: .quarterly, modelContext: context)
        #expect(result?.dayOfWeekDistribution.count == 7)
    }

    // MARK: - Session Analysis

    @Test("Session count detected from gap-based clustering")
    func sessionCounting() throws {
        let context = try TestContainer.createContext()

        let signals = SignalFixtures.makeSessionBatch()
        for signal in signals {
            context.insert(signal)
        }
        try context.save()

        // Use quarterly tier so the reference date signals fall within the window
        let result = analyzer.analyze(tier: .quarterly, modelContext: context)
        guard let data = result else {
            Issue.record("Should have result")
            return
        }

        #expect(data.sessionCount >= 1, "Should detect at least 1 session")
    }

    @Test("Average session duration is non-negative")
    func sessionDuration() throws {
        let context = try TestContainer.createContext()

        let signals = SignalFixtures.makeSessionBatch()
        for signal in signals {
            context.insert(signal)
        }
        try context.save()

        let result = analyzer.analyze(tier: .quarterly, modelContext: context)
        if let data = result, data.sessionCount > 0 {
            #expect(data.averageSessionDuration >= 0, "Duration should be non-negative")
        }
    }
}
