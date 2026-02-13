//
//  Affinity.swift
//  Hermes
//
//  Created for Phase 16: Personalization & Data Engine.
//  Updated on 12/02/2026 — Added schema-level defaults for migration safety.
//
//  Computed affinity scores for sources and topics, derived from
//  aggregated InteractionSignal data by the PersonalizationEngine.
//

import Foundation
import SwiftData

// MARK: - Affinity Category

/// Whether an affinity represents a content source or a topic.
enum AffinityCategory: String, Codable, CaseIterable, Sendable {
    /// Source-level affinity (e.g., "Reuters", "TechCrunch").
    case source
    /// Topic-level affinity (e.g., "AI", "Finance").
    case topic
}

// MARK: - Consolidation Tier

/// Time window over which signals are consolidated into affinities.
///
/// Recent behavior (7-day) carries more weight than longer-term
/// patterns (90-day), allowing the engine to adapt quickly to
/// shifting interests while maintaining stability.
enum ConsolidationTier: String, Codable, CaseIterable, Sendable {
    /// Recent behavior — high weight in calculations.
    case recent    // 7 days
    /// Monthly patterns — medium weight.
    case monthly   // 30 days
    /// Longer-term interests — low weight, stability anchor.
    case quarterly // 90 days

    /// Number of days in this consolidation window.
    var dayCount: Int {
        switch self {
        case .recent: 7
        case .monthly: 30
        case .quarterly: 90
        }
    }

    /// Weight multiplier when merging tiers into a final score.
    /// Sum of all weights = 1.0 for normalized blending.
    var weight: Double {
        switch self {
        case .recent: 0.50
        case .monthly: 0.35
        case .quarterly: 0.15
        }
    }

    /// Start date for this consolidation window.
    var windowStart: Date {
        Calendar.current.date(byAdding: .day, value: -dayCount, to: .now) ?? .now
    }
}

// MARK: - Affinity

/// A computed affinity score for a specific source or topic.
///
/// Affinities are recalculated daily by the `PersonalizationEngine`
/// from raw `InteractionSignal` data. Each affinity belongs to a
/// specific consolidation tier (7/30/90-day window) and has a
/// normalized score in the range [0, 1].
///
/// The `ContentRanker` uses affinities to boost content from
/// high-affinity sources and topics, creating a personalized feed
/// that adapts to user behavior over time.
///
/// - SeeAlso: `InteractionSignal` for raw behavioral data
/// - SeeAlso: `TopicAffinity` for legacy topic weights (Phase 3)
/// - SeeAlso: `ContentRanker` for ranking integration
@Model
final class Affinity {

    // MARK: Identity

    var id: UUID = UUID()

    // MARK: Classification

    /// Whether this is a source or topic affinity.
    var categoryRaw: String = "topic"

    /// The source name or topic keyword this affinity represents.
    /// Examples: "Reuters", "TechCrunch", "artificial intelligence", "finance".
    var key: String = ""

    /// The consolidation tier this affinity was computed from.
    var tierRaw: String = "recent"

    // MARK: Scores

    /// Normalized affinity score in [0, 1].
    /// 0.0 = no engagement, 1.0 = maximum engagement.
    var score: Double = 0.0

    /// Number of signals that contributed to this score.
    var signalCount: Int = 0

    // MARK: Timestamps

    /// When this affinity was last recalculated.
    var lastCalculatedAt: Date = Date.now

    // MARK: Initialization

    init(
        category: AffinityCategory,
        key: String,
        tier: ConsolidationTier,
        score: Double = 0.0,
        signalCount: Int = 0
    ) {
        self.id = UUID()
        self.categoryRaw = category.rawValue
        self.key = key.lowercased()
        self.tierRaw = tier.rawValue
        self.score = min(max(score, 0.0), 1.0)
        self.signalCount = signalCount
        self.lastCalculatedAt = .now
    }
}

// MARK: - Computed Properties

extension Affinity {

    /// Typed affinity category.
    nonisolated var category: AffinityCategory {
        AffinityCategory(rawValue: categoryRaw) ?? .topic
    }

    /// Typed consolidation tier.
    nonisolated var tier: ConsolidationTier {
        ConsolidationTier(rawValue: tierRaw) ?? .recent
    }
}
