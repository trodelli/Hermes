//
//  UserBehaviorSnapshot.swift
//  Hermes
//
//  Created for Phase 16: Personalization & Data Engine.
//
//  Read-only snapshot of the user's current behavioral profile,
//  combining affinities, time patterns, and depth patterns into
//  a single consumable value type for downstream services.
//

import Foundation

// MARK: - User Behavior Snapshot

/// A point-in-time snapshot of the user's behavioral profile.
///
/// Combines data from multiple personalization subsystems into
/// a single, cheap-to-pass value type that downstream services
/// (ContentPipeline, ContentRanker, ContentEnricher) can consume
/// without querying SwiftData directly.
///
/// Create snapshots via `PersonalizationEngine.currentSnapshot()`.
///
/// - SeeAlso: `PersonalizationEngine` for snapshot creation
/// - SeeAlso: `ContentRanker` for ranking integration
/// - SeeAlso: `ContentEnricher` for depth selection
struct UserBehaviorSnapshot: Sendable {

    // MARK: - Affinities

    /// Top source affinities, sorted by score descending.
    let sourceAffinities: [AffinitySnapshot]

    /// Top topic affinities, sorted by score descending.
    let topicAffinities: [AffinitySnapshot]

    // MARK: - Time Patterns

    /// Peak engagement hour (0–23), or nil if insufficient data.
    let peakHour: Int?

    /// Peak engagement day of week (0=Sun, 6=Sat), or nil if insufficient data.
    let peakDayOfWeek: Int?

    /// Average session duration in seconds, or nil if insufficient data.
    let averageSessionDuration: Double?

    // MARK: - Depth Patterns

    /// Preferred content depth overall, or nil if insufficient data.
    let preferredDepth: DepthLevel?

    /// Depth distribution fractions (brief, standard, deep).
    let depthDistribution: DepthDistribution?

    // MARK: - Metadata

    /// When this snapshot was created.
    let snapshotDate: Date

    // MARK: - Empty Snapshot

    /// A snapshot with no personalization data — used before the
    /// engine has completed its first recalculation.
    static let empty = UserBehaviorSnapshot(
        sourceAffinities: [],
        topicAffinities: [],
        peakHour: nil,
        peakDayOfWeek: nil,
        averageSessionDuration: nil,
        preferredDepth: nil,
        depthDistribution: nil,
        snapshotDate: .now
    )
}

// MARK: - Supporting Types

/// A lightweight affinity value for use in snapshots.
struct AffinitySnapshot: Sendable {
    /// Source name or topic keyword.
    let key: String
    /// Normalized score in [0, 1].
    let score: Double
    /// Number of contributing signals.
    let signalCount: Int
}

/// Depth engagement distribution.
struct DepthDistribution: Sendable {
    let briefFraction: Double
    let standardFraction: Double
    let deepFraction: Double
}
