//
//  AffinityCalculator.swift
//  Hermes
//
//  Created for Phase 16: Personalization & Data Engine.
//
//  Pure computation service that transforms arrays of InteractionSignal
//  into source and topic affinity scores. Stateless and Sendable — all
//  computation is deterministic given the same inputs.
//

import Foundation

// MARK: - Affinity Calculation Result

/// Intermediate result from affinity calculation before SwiftData persistence.
struct AffinityResult: Sendable {
    let category: AffinityCategory
    let key: String
    let score: Double
    let signalCount: Int
}

// MARK: - Affinity Calculator

/// Computes source and topic affinity scores from raw interaction signals.
///
/// The calculator aggregates weighted signal values by source name and
/// topic keyword, then normalizes scores to the [0, 1] range using
/// logarithmic scaling. This prevents any single interaction from
/// dominating the score while still rewarding consistent engagement.
///
/// ## Scoring Formula
///
/// ```
/// rawScore = Σ (signal.value × signal.signalType.affinityWeight)
/// normalizedScore = min(log(1 + rawScore) / log(1 + maxRawScore), 1.0)
/// ```
///
/// - SeeAlso: `SignalType.affinityWeight` for per-signal weights
/// - SeeAlso: `PersonalizationEngine` for orchestration
struct AffinityCalculator: Sendable {

    // MARK: - Source Affinities

    /// Computes source affinities from interaction signals.
    ///
    /// Groups signals by the source name of the content they reference,
    /// aggregates weighted values, and normalizes to [0, 1].
    ///
    /// - Parameters:
    ///   - signals: Raw interaction signals within a time window.
    ///   - sourceNames: Mapping of contentItemId → sourceName for lookup.
    /// - Returns: Array of computed source affinity results.
    func computeSourceAffinities(
        from signals: [InteractionSignal],
        sourceNames: [UUID: String]
    ) -> [AffinityResult] {
        // Group signals by source
        var sourceScores: [String: (rawScore: Double, count: Int)] = [:]

        for signal in signals {
            guard let sourceName = sourceNames[signal.contentItemId] else { continue }
            let key = sourceName.lowercased()
            let existing = sourceScores[key, default: (rawScore: 0, count: 0)]
            sourceScores[key] = (
                rawScore: existing.rawScore + signal.weightedValue,
                count: existing.count + 1
            )
        }

        return normalizeScores(sourceScores, category: .source)
    }

    // MARK: - Topic Affinities

    /// Computes topic affinities from interaction signals.
    ///
    /// Groups signals by their embedded topic keywords,
    /// aggregates weighted values, and normalizes to [0, 1].
    ///
    /// - Parameter signals: Raw interaction signals within a time window.
    /// - Returns: Array of computed topic affinity results.
    func computeTopicAffinities(
        from signals: [InteractionSignal]
    ) -> [AffinityResult] {
        // Group signals by topic keyword
        var topicScores: [String: (rawScore: Double, count: Int)] = [:]

        for signal in signals {
            let keywords = signal.topicKeywords
            guard !keywords.isEmpty else { continue }

            // Distribute weighted value across all keywords
            let perKeywordWeight = signal.weightedValue / Double(keywords.count)

            for keyword in keywords {
                let key = keyword.lowercased()
                let existing = topicScores[key, default: (rawScore: 0, count: 0)]
                topicScores[key] = (
                    rawScore: existing.rawScore + perKeywordWeight,
                    count: existing.count + 1
                )
            }
        }

        return normalizeScores(topicScores, category: .topic)
    }

    // MARK: - Score Normalization

    /// Normalizes raw scores to [0, 1] using logarithmic scaling.
    ///
    /// Log scaling prevents power users from having all scores
    /// cluster near 1.0 — it compresses high values while
    /// preserving relative ordering.
    private func normalizeScores(
        _ scores: [String: (rawScore: Double, count: Int)],
        category: AffinityCategory
    ) -> [AffinityResult] {
        guard !scores.isEmpty else { return [] }

        let maxRaw = scores.values.map(\.rawScore).max() ?? 1.0
        let logMax = log(1.0 + maxRaw)

        return scores.map { key, value in
            let normalized: Double
            if logMax > 0 {
                normalized = min(log(1.0 + value.rawScore) / logMax, 1.0)
            } else {
                normalized = 0.0
            }

            return AffinityResult(
                category: category,
                key: key,
                score: normalized,
                signalCount: value.count
            )
        }
    }

    // MARK: - Tier Merging

    /// Merges affinity results from multiple consolidation tiers
    /// into a single set of weighted scores.
    ///
    /// Each tier's scores are weighted according to `ConsolidationTier.weight`:
    /// - Recent (7-day): 50%
    /// - Monthly (30-day): 35%
    /// - Quarterly (90-day): 15%
    ///
    /// - Parameter tieredResults: Dictionary mapping tier to affinity results.
    /// - Returns: Merged affinity results with blended scores.
    func mergeTiers(
        _ tieredResults: [ConsolidationTier: [AffinityResult]]
    ) -> [AffinityResult] {
        // Collect all unique keys across tiers
        var mergedScores: [String: (category: AffinityCategory, weightedScore: Double, totalCount: Int)] = [:]

        for (tier, results) in tieredResults {
            for result in results {
                let compositeKey = "\(result.category.rawValue):\(result.key)"
                let existing = mergedScores[compositeKey, default: (
                    category: result.category,
                    weightedScore: 0,
                    totalCount: 0
                )]
                mergedScores[compositeKey] = (
                    category: result.category,
                    weightedScore: existing.weightedScore + (result.score * tier.weight),
                    totalCount: existing.totalCount + result.signalCount
                )
            }
        }

        return mergedScores.map { compositeKey, value in
            let key = String(compositeKey.split(separator: ":", maxSplits: 1).last ?? "")
            return AffinityResult(
                category: value.category,
                key: key,
                score: min(value.weightedScore, 1.0),
                signalCount: value.totalCount
            )
        }
    }
}
