//
//  TimePatternData.swift
//  Hermes
//
//  Created for Phase 16: Personalization & Data Engine.
//  Updated on 12/02/2026 — Added schema-level defaults for migration safety.
//
//  Stores the user's temporal engagement patterns — when they
//  use the app most, which days are heaviest, and how long
//  typical sessions last. Used by ContentPipeline to time
//  content delivery and notification scheduling.
//

import Foundation
import SwiftData

// MARK: - Time Pattern Data

/// Learned patterns about when the user engages with Hermes.
///
/// Tracks hourly distribution (24 bins), day-of-week distribution
/// (7 bins), and session duration statistics. Updated during
/// the PersonalizationEngine's daily recalculation pass.
///
/// Array fields are stored as JSON-encoded `Data` because SwiftData
/// doesn't natively support `[Double]` properties.
///
/// - SeeAlso: `TimePatternAnalyzer` for computation
/// - SeeAlso: `PersonalizationEngine` for orchestration
@Model
final class TimePatternData {

    // MARK: Identity

    var id: UUID = UUID()

    /// The consolidation tier this pattern was computed from.
    var tierRaw: String = "recent"

    // MARK: Hourly Distribution

    /// Engagement distribution across hours of the day (24 bins, 0–23).
    /// Values are normalized to sum to 1.0.
    var hourlyDistributionData: Data?

    // MARK: Day-of-Week Distribution

    /// Engagement distribution across days of the week (7 bins, Sun=0 → Sat=6).
    /// Values are normalized to sum to 1.0.
    var dayOfWeekDistributionData: Data?

    // MARK: Session Statistics

    /// Average session duration in seconds.
    var averageSessionDuration: Double = 0.0

    /// Total number of sessions analyzed.
    var sessionCount: Int = 0

    // MARK: Timestamps

    /// When this pattern was last recalculated.
    var lastCalculatedAt: Date = Date.now

    // MARK: Initialization

    init(
        tier: ConsolidationTier,
        hourlyDistribution: [Double] = Array(repeating: 0.0, count: 24),
        dayOfWeekDistribution: [Double] = Array(repeating: 0.0, count: 7),
        averageSessionDuration: Double = 0.0,
        sessionCount: Int = 0
    ) {
        self.id = UUID()
        self.tierRaw = tier.rawValue
        self.hourlyDistributionData = try? JSONEncoder().encode(hourlyDistribution)
        self.dayOfWeekDistributionData = try? JSONEncoder().encode(dayOfWeekDistribution)
        self.averageSessionDuration = averageSessionDuration
        self.sessionCount = sessionCount
        self.lastCalculatedAt = .now
    }
}

// MARK: - Computed Properties

extension TimePatternData {

    /// Typed consolidation tier.
    nonisolated var tier: ConsolidationTier {
        ConsolidationTier(rawValue: tierRaw) ?? .recent
    }

    /// Decoded hourly distribution (24 bins).
    var hourlyDistribution: [Double] {
        get {
            guard let data = hourlyDistributionData else {
                return Array(repeating: 0.0, count: 24)
            }
            return (try? JSONDecoder().decode([Double].self, from: data)) ?? Array(repeating: 0.0, count: 24)
        }
        set {
            hourlyDistributionData = try? JSONEncoder().encode(newValue)
        }
    }

    /// Decoded day-of-week distribution (7 bins).
    var dayOfWeekDistribution: [Double] {
        get {
            guard let data = dayOfWeekDistributionData else {
                return Array(repeating: 0.0, count: 7)
            }
            return (try? JSONDecoder().decode([Double].self, from: data)) ?? Array(repeating: 0.0, count: 7)
        }
        set {
            dayOfWeekDistributionData = try? JSONEncoder().encode(newValue)
        }
    }

    /// The hour of peak engagement (0–23).
    var peakHour: Int {
        let dist = hourlyDistribution
        guard let maxIdx = dist.indices.max(by: { dist[$0] < dist[$1] }) else { return 8 }
        return maxIdx
    }

    /// The day of peak engagement (0=Sun → 6=Sat).
    var peakDayOfWeek: Int {
        let dist = dayOfWeekDistribution
        guard let maxIdx = dist.indices.max(by: { dist[$0] < dist[$1] }) else { return 1 }
        return maxIdx
    }
}
