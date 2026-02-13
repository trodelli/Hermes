//
//  InteractionSignal.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 12/02/2026 — Added schema-level defaults for migration safety.
//

import Foundation
import SwiftData

// MARK: - Signal Type

/// The type of implicit behavioral signal captured.
///
/// Used by the personalization engine (Phase 11) to learn
/// user interests without explicit feedback.
enum SignalType: String, Codable, CaseIterable, Sendable {
    /// User viewed/opened the content item.
    case viewed
    /// User expanded the item (Smart Expand / enrichment).
    case expanded
    /// User saved the item to a collection.
    case saved
    /// User shared the item via the system share sheet.
    case shared
    /// Time spent reading/viewing the content (value = seconds).
    case dwellTime

    var displayName: String {
        switch self {
        case .viewed: "Viewed"
        case .expanded: "Expanded"
        case .saved: "Saved"
        case .shared: "Shared"
        case .dwellTime: "Dwell Time"
        }
    }

    /// Weight multiplier for affinity calculation.
    /// Higher values indicate stronger interest signals.
    nonisolated var affinityWeight: Double {
        switch self {
        case .viewed: 1.0
        case .expanded: 3.0
        case .saved: 5.0
        case .shared: 7.0
        case .dwellTime: 0.1  // Per second
        }
    }
}

// MARK: - Interaction Signal

/// An implicit behavioral signal captured when the user
/// interacts with content.
///
/// Signals are append-only — they are never modified after
/// creation. The personalization engine aggregates them into
/// `TopicAffinity` weights over time.
///
/// Designed to be lightweight and high-volume. No relationships
/// to avoid SwiftData overhead on hot paths.
///
/// - SeeAlso: `TopicAffinity` for aggregated weights
/// - SeeAlso: Technical Architecture Document §8
@Model
final class InteractionSignal {

    // MARK: Identity

    var id: UUID = UUID()

    // MARK: Signal Data

    /// The content item this signal relates to (stored as ID, not relationship).
    var contentItemId: UUID = UUID()
    /// The type of interaction.
    var signalTypeRaw: String = "viewed"
    /// Signal-specific value (e.g., dwell time in seconds).
    var value: Double = 1.0
    /// When the signal was captured.
    var timestamp: Date = Date.now

    // MARK: Context

    /// The content type of the item at signal time (for affinity bucketing).
    var contentTypeRaw: String?
    /// Topic keywords from the content (for affinity calculation).
    var topicKeywordsData: Data?

    // MARK: Initialization

    init(
        contentItemId: UUID,
        signalType: SignalType,
        value: Double = 1.0,
        contentType: ContentType? = nil,
        topicKeywords: [String] = []
    ) {
        self.id = UUID()
        self.contentItemId = contentItemId
        self.signalTypeRaw = signalType.rawValue
        self.value = value
        self.timestamp = .now
        self.contentTypeRaw = contentType?.rawValue
        self.topicKeywordsData = topicKeywords.isEmpty ? nil : try? JSONEncoder().encode(topicKeywords)
    }
}

// MARK: - Computed Properties

extension InteractionSignal {

    /// Typed signal type.
    nonisolated var signalType: SignalType {
        SignalType(rawValue: signalTypeRaw) ?? .viewed
    }

    /// Decoded topic keywords.
    var topicKeywords: [String] {
        guard let data = topicKeywordsData else { return [] }
        return (try? JSONDecoder().decode([String].self, from: data)) ?? []
    }

    /// Weighted value for affinity calculation.
    nonisolated var weightedValue: Double {
        value * signalType.affinityWeight
    }
}
