//
//  DepthPatternData.swift
//  Hermes
//
//  Created for Phase 16: Personalization & Data Engine.
//  Updated on 12/02/2026 — Added schema-level defaults for migration safety.
//
//  Tracks the user's content depth engagement preferences —
//  how they distribute their reading across Brief, Standard,
//  and Deep content. Used by ContentEnricher to auto-select
//  appropriate depth levels.
//

import Foundation
import SwiftData

// MARK: - Depth Pattern Data

/// Learned patterns about the user's preferred content depth.
///
/// Tracks the distribution of engagement across depth levels
/// (brief, standard, deep) and preferred depth by content type.
/// Updated during the PersonalizationEngine's daily recalculation.
///
/// - SeeAlso: `DepthPatternAnalyzer` for computation
/// - SeeAlso: `ContentEnricher` for depth selection
/// - SeeAlso: `DepthLevel` for depth level definitions
@Model
final class DepthPatternData {

    // MARK: Identity

    var id: UUID = UUID()

    /// The consolidation tier this pattern was computed from.
    var tierRaw: String = "recent"

    // MARK: Depth Distribution

    /// Fraction of engagement at Brief depth (0.0–1.0).
    var briefFraction: Double = 0.33

    /// Fraction of engagement at Standard depth (0.0–1.0).
    var standardFraction: Double = 0.34

    /// Fraction of engagement at Deep depth (0.0–1.0).
    var deepFraction: Double = 0.33

    // MARK: Per-Content-Type Preferences

    /// Preferred depth by content type, stored as JSON.
    /// Maps content type raw value → preferred depth raw value.
    var depthByContentTypeData: Data?

    // MARK: Statistics

    /// Total enrichment interactions analyzed.
    var interactionCount: Int = 0

    // MARK: Timestamps

    /// When this pattern was last recalculated.
    var lastCalculatedAt: Date = Date.now

    // MARK: Initialization

    init(
        tier: ConsolidationTier,
        briefFraction: Double = 0.33,
        standardFraction: Double = 0.34,
        deepFraction: Double = 0.33,
        interactionCount: Int = 0
    ) {
        self.id = UUID()
        self.tierRaw = tier.rawValue
        self.briefFraction = briefFraction
        self.standardFraction = standardFraction
        self.deepFraction = deepFraction
        self.depthByContentTypeData = nil
        self.interactionCount = interactionCount
        self.lastCalculatedAt = .now
    }
}

// MARK: - Computed Properties

extension DepthPatternData {

    /// Typed consolidation tier.
    nonisolated var tier: ConsolidationTier {
        ConsolidationTier(rawValue: tierRaw) ?? .recent
    }

    /// Decoded depth-by-content-type map.
    var depthByContentType: [String: String] {
        get {
            guard let data = depthByContentTypeData else { return [:] }
            return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
        }
        set {
            depthByContentTypeData = try? JSONEncoder().encode(newValue)
        }
    }

    /// The overall preferred depth based on distribution.
    nonisolated var preferredDepth: DepthLevel {
        if deepFraction >= briefFraction && deepFraction >= standardFraction {
            return .deep
        } else if briefFraction >= standardFraction {
            return .brief
        } else {
            return .standard
        }
    }

    /// Returns the preferred depth for a specific content type,
    /// falling back to overall preference if no type-specific data exists.
    func preferredDepth(for contentType: ContentType) -> DepthLevel {
        if let depthRaw = depthByContentType[contentType.rawValue],
           let depth = DepthLevel(rawValue: depthRaw) {
            return depth
        }
        return preferredDepth
    }
}
