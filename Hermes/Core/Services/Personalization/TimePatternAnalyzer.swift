//
//  TimePatternAnalyzer.swift
//  Hermes
//
//  Created for Phase 16: Personalization & Data Engine.
//
//  Analyzes interaction signals to compute temporal engagement
//  patterns — when the user is most active by hour and day.
//

import Foundation
import SwiftData
import os.log

// MARK: - Time Pattern Analyzer

/// Computes temporal engagement patterns from interaction signals.
///
/// Analyzes signal timestamps to build hourly (24-bin) and weekly
/// (7-bin) engagement distributions, plus session duration statistics.
///
/// - SeeAlso: `TimePatternData` for the output model
/// - SeeAlso: `PersonalizationEngine` for orchestration
@MainActor
final class TimePatternAnalyzer {

    // MARK: - Shared Instance

    static let shared = TimePatternAnalyzer()

    // MARK: - Initialization

    private init() {}

    // MARK: - Analysis

    /// Analyzes signals within a time window and produces a time pattern.
    ///
    /// - Parameters:
    ///   - tier: The consolidation window to analyze.
    ///   - modelContext: SwiftData context for signal queries.
    /// - Returns: The computed time pattern, or nil if insufficient data.
    func analyze(
        tier: ConsolidationTier,
        modelContext: ModelContext
    ) -> TimePatternData? {
        let windowStart = tier.windowStart
        let signals = fetchSignals(since: windowStart, modelContext: modelContext)

        guard signals.count >= 3 else {
            Logger.personalization.debug("Insufficient signals (\(signals.count)) for time pattern in \(tier.rawValue)")
            return nil
        }

        // Compute hourly distribution
        let hourlyDist = computeHourlyDistribution(from: signals)

        // Compute day-of-week distribution
        let dayDist = computeDayOfWeekDistribution(from: signals)

        // Compute session statistics
        let (avgDuration, sessionCount) = computeSessionStats(from: signals)

        return TimePatternData(
            tier: tier,
            hourlyDistribution: hourlyDist,
            dayOfWeekDistribution: dayDist,
            averageSessionDuration: avgDuration,
            sessionCount: sessionCount
        )
    }

    // MARK: - Signal Fetching

    private func fetchSignals(
        since windowStart: Date,
        modelContext: ModelContext
    ) -> [InteractionSignal] {
        let predicate = #Predicate<InteractionSignal> { signal in
            signal.timestamp >= windowStart
        }

        let descriptor = FetchDescriptor<InteractionSignal>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.timestamp)]
        )

        do {
            return try modelContext.fetch(descriptor)
        } catch {
            Logger.personalization.error("TimePatternAnalyzer fetch failed: \(error.localizedDescription)")
            return []
        }
    }

    // MARK: - Hourly Distribution

    /// Builds a 24-bin distribution of engagement by hour of day.
    private func computeHourlyDistribution(from signals: [InteractionSignal]) -> [Double] {
        var bins = Array(repeating: 0.0, count: 24)
        let calendar = Calendar.current

        for signal in signals {
            let hour = calendar.component(.hour, from: signal.timestamp)
            bins[hour] += signal.weightedValue
        }

        // Normalize to sum to 1.0
        return normalize(bins)
    }

    // MARK: - Day-of-Week Distribution

    /// Builds a 7-bin distribution of engagement by day of week.
    /// Sunday = 0, Saturday = 6 (Calendar.current.component(.weekday) is 1-indexed, Sunday=1).
    private func computeDayOfWeekDistribution(from signals: [InteractionSignal]) -> [Double] {
        var bins = Array(repeating: 0.0, count: 7)
        let calendar = Calendar.current

        for signal in signals {
            let weekday = calendar.component(.weekday, from: signal.timestamp) - 1 // 0-indexed
            bins[weekday] += signal.weightedValue
        }

        return normalize(bins)
    }

    // MARK: - Session Statistics

    /// Estimates session duration by clustering signals that are close in time.
    ///
    /// A "session" is a cluster of signals where no gap exceeds 30 minutes.
    /// Returns (averageDuration, sessionCount).
    private func computeSessionStats(from signals: [InteractionSignal]) -> (Double, Int) {
        guard !signals.isEmpty else { return (0, 0) }

        let sessionGapThreshold: TimeInterval = 30 * 60 // 30 minutes

        var sessions: [(start: Date, end: Date)] = []
        var currentStart = signals[0].timestamp
        var currentEnd = currentStart

        for signal in signals.dropFirst() {
            if signal.timestamp.timeIntervalSince(currentEnd) > sessionGapThreshold {
                // New session
                sessions.append((start: currentStart, end: currentEnd))
                currentStart = signal.timestamp
                currentEnd = signal.timestamp
            } else {
                currentEnd = signal.timestamp
            }
        }
        sessions.append((start: currentStart, end: currentEnd))

        let totalDuration = sessions.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }
        let avgDuration = sessions.isEmpty ? 0 : totalDuration / Double(sessions.count)

        return (avgDuration, sessions.count)
    }

    // MARK: - Normalization

    /// Normalizes an array of values to sum to 1.0.
    private func normalize(_ values: [Double]) -> [Double] {
        let total = values.reduce(0, +)
        guard total > 0 else { return values }
        return values.map { $0 / total }
    }
}
