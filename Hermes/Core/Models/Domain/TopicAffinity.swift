//
//  TopicAffinity.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 12/02/2026 — Added schema-level defaults for migration safety.
//

import Foundation
import SwiftData

// MARK: - Topic Affinity

/// Learned topic weight derived from aggregated interaction signals.
///
/// The personalization engine (Phase 11) periodically processes
/// `InteractionSignal` entries and updates topic affinities.
/// These weights feed into `ContentRanker` to improve content
/// relevance over time — the more the user engages with a topic,
/// the higher its affinity weight, and the more prominently
/// related content is ranked.
///
/// Affinities decay over time to reflect evolving interests.
/// A topic the user hasn't engaged with in weeks will gradually
/// lose weight, keeping the feed fresh and responsive.
///
/// - SeeAlso: `InteractionSignal` for raw behavioral data
/// - SeeAlso: `ContentRanker` (Phase 5) for ranking integration
@Model
final class TopicAffinity {

    // MARK: Identity

    @Attribute(.unique) var id: UUID = UUID()
    /// The topic keyword or category this affinity represents.
    @Attribute(.unique) var topic: String = ""

    // MARK: Affinity Data

    /// Current affinity weight (0.0–1.0).
    /// 0.0 = no interest, 1.0 = maximum interest.
    var weight: Double = 0.5
    /// Number of signals that contributed to this weight.
    var signalCount: Int = 0
    /// When this affinity was last updated by the engine.
    var lastUpdatedAt: Date = Date.now

    // MARK: Decay

    /// Decay factor applied per day of inactivity (0.0–1.0).
    /// Lower values cause faster decay. Default 0.95 ≈ halves in ~14 days.
    var decayFactor: Double = 0.95

    // MARK: Initialization

    init(
        topic: String,
        weight: Double = 0.5,
        decayFactor: Double = 0.95
    ) {
        self.id = UUID()
        self.topic = topic
        self.weight = min(max(weight, 0.0), 1.0)
        self.signalCount = 0
        self.lastUpdatedAt = .now
        self.decayFactor = decayFactor
    }
}

// MARK: - Operations

extension TopicAffinity {

    /// Applies time-based decay to the affinity weight.
    ///
    /// Called by the personalization engine during maintenance.
    /// Each day of inactivity multiplies the weight by `decayFactor`.
    func applyDecay() {
        let daysSinceUpdate = Calendar.current.dateComponents(
            [.day],
            from: lastUpdatedAt,
            to: .now
        ).day ?? 0

        guard daysSinceUpdate > 0 else { return }

        weight *= pow(decayFactor, Double(daysSinceUpdate))
        weight = max(weight, 0.01) // Floor to prevent total erasure
        lastUpdatedAt = .now
    }

    /// Reinforces this affinity with a new signal.
    ///
    /// Uses a dampened update formula to prevent any single
    /// interaction from dominating the weight.
    ///
    /// - Parameter signalWeight: The weighted value from the signal.
    func reinforce(with signalWeight: Double) {
        let dampening = 1.0 / (1.0 + Double(signalCount))
        weight = min(weight + (signalWeight * dampening), 1.0)
        signalCount += 1
        lastUpdatedAt = .now
    }
}
