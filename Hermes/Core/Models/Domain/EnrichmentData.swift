//
//  EnrichmentData.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 12/02/2026 — Added schema-level defaults for migration
//  safety. Added explicit @Relationship for refactor-safe inverse.
//  Updated on 13/02/2026 — Added @Transient caching for JSON-decoded
//  computed properties to avoid per-frame decoding (Phase 4, item 4.2).
//

import Foundation
import SwiftData

// MARK: - Learn More Term

/// A term highlighted by the AI for deeper exploration.
///
/// Part of the "Learn More" loop — when a user taps a term,
/// Hermes generates an on-demand explainer contextualised
/// to their industry and the content item.
struct LearnMoreTerm: Codable, Hashable, Sendable {
    let term: String
    let definition: String
    let context: String
}

// MARK: - Suggested Reading

/// A related link suggested by the AI for further exploration.
///
/// Included in deep enrichment for research and report content,
/// pointing to related papers, articles, or resources.
struct SuggestedReading: Codable, Hashable, Sendable {
    let title: String
    let url: String
}

// MARK: - Enrichment Data

/// AI-generated enrichment attached to a `ContentItem`.
///
/// Created on-demand when the user expands a content item
/// (Smart Expand) or automatically for top-ranked items.
/// The enrichment depth varies by the user's `ContentDepth`
/// preference — brief produces a single-sentence summary,
/// deep produces full analysis with takeaways and actions.
///
/// Enrichment data is cached with the content item to avoid
/// redundant Claude API calls.
///
/// - SeeAlso: Technical Architecture Document §5.1
/// - SeeAlso: `ContentItem` for the parent relationship
@Model
final class EnrichmentData {

    // MARK: Identity

    var id: UUID = UUID()
    var generatedAt: Date = Date.now

    // MARK: AI Output

    /// Executive summary of the content.
    var summary: String?
    /// Single most important insight extracted by the AI.
    var keyInsight: String?
    /// Bullet-point takeaways (typically 3–5 items).
    var keyTakeawaysData: Data?
    /// Suggested actions for the executive.
    var suggestedActionsData: Data?
    /// IDs of related content identified by the AI.
    var relatedContentIDsData: Data?
    /// Terms highlighted for the "Learn More" loop.
    var learnMoreTermsData: Data?
    /// Suggested reading links for deeper exploration.
    var suggestedReadingData: Data?

    /// Whether this enrichment is a partial result from a parse failure.
    /// When `true`, only the `summary` field is populated (from raw AI text).
    var isPartialResult: Bool = false

    // MARK: Metadata

    /// The Claude model version used for generation.
    var claudeModelVersion: String = ""
    /// The depth level at which this enrichment was generated.
    var depthLevelRaw: String = "standard"

    // MARK: @Transient Caches
    //
    // JSON-decoded values are cached in memory via @Transient properties
    // so that scroll-view rendering reads the cache rather than decoding
    // on every frame. Setters invalidate and repopulate the cache.

    @Transient private var _cachedKeyTakeaways: [String]?
    @Transient private var _keyTakeawaysCacheValid = false

    @Transient private var _cachedSuggestedActions: [String]?
    @Transient private var _suggestedActionsCacheValid = false

    @Transient private var _cachedRelatedContentIDs: [UUID]?
    @Transient private var _relatedContentIDsCacheValid = false

    @Transient private var _cachedLearnMoreTerms: [LearnMoreTerm]?
    @Transient private var _learnMoreTermsCacheValid = false

    @Transient private var _cachedSuggestedReading: [SuggestedReading]?
    @Transient private var _suggestedReadingCacheValid = false

    // MARK: Relationship

    /// The content item this enrichment belongs to.
    @Relationship(inverse: \ContentItem.enrichment)
    var contentItem: ContentItem?

    // MARK: Initialization

    init(
        summary: String? = nil,
        keyInsight: String? = nil,
        keyTakeaways: [String] = [],
        suggestedActions: [String] = [],
        relatedContentIDs: [UUID] = [],
        learnMoreTerms: [LearnMoreTerm] = [],
        suggestedReading: [SuggestedReading] = [],
        claudeModelVersion: String = AppConstants.API.Claude.defaultModel,
        depthLevel: DepthLevel = .standard,
        isPartialResult: Bool = false
    ) {
        self.id = UUID()
        self.generatedAt = .now
        self.summary = summary
        self.keyInsight = keyInsight
        self.keyTakeawaysData = try? JSONEncoder().encode(keyTakeaways)
        self.suggestedActionsData = try? JSONEncoder().encode(suggestedActions)
        self.relatedContentIDsData = try? JSONEncoder().encode(relatedContentIDs)
        self.learnMoreTermsData = try? JSONEncoder().encode(learnMoreTerms)
        self.suggestedReadingData = try? JSONEncoder().encode(suggestedReading)
        self.claudeModelVersion = claudeModelVersion
        self.depthLevelRaw = depthLevel.rawValue
        self.isPartialResult = isPartialResult
        self.contentItem = nil
    }
}

// MARK: - Computed Properties

extension EnrichmentData {

    // MARK: - Decoded Accessors

    /// Decoded key takeaways (cached after first access).
    var keyTakeaways: [String] {
        get {
            if _keyTakeawaysCacheValid { return _cachedKeyTakeaways ?? [] }
            let decoded = (try? JSONDecoder().decode([String].self, from: keyTakeawaysData ?? Data())) ?? []
            _cachedKeyTakeaways = decoded
            _keyTakeawaysCacheValid = true
            return decoded
        }
        set {
            keyTakeawaysData = try? JSONEncoder().encode(newValue)
            _cachedKeyTakeaways = newValue
            _keyTakeawaysCacheValid = true
        }
    }

    /// Decoded suggested actions (cached after first access).
    var suggestedActions: [String] {
        get {
            if _suggestedActionsCacheValid { return _cachedSuggestedActions ?? [] }
            let decoded = (try? JSONDecoder().decode([String].self, from: suggestedActionsData ?? Data())) ?? []
            _cachedSuggestedActions = decoded
            _suggestedActionsCacheValid = true
            return decoded
        }
        set {
            suggestedActionsData = try? JSONEncoder().encode(newValue)
            _cachedSuggestedActions = newValue
            _suggestedActionsCacheValid = true
        }
    }

    /// Decoded related content IDs (cached after first access).
    var relatedContentIDs: [UUID] {
        get {
            if _relatedContentIDsCacheValid { return _cachedRelatedContentIDs ?? [] }
            let decoded = (try? JSONDecoder().decode([UUID].self, from: relatedContentIDsData ?? Data())) ?? []
            _cachedRelatedContentIDs = decoded
            _relatedContentIDsCacheValid = true
            return decoded
        }
        set {
            relatedContentIDsData = try? JSONEncoder().encode(newValue)
            _cachedRelatedContentIDs = newValue
            _relatedContentIDsCacheValid = true
        }
    }

    /// Decoded learn more terms (cached after first access).
    var learnMoreTerms: [LearnMoreTerm] {
        get {
            if _learnMoreTermsCacheValid { return _cachedLearnMoreTerms ?? [] }
            let decoded = (try? JSONDecoder().decode([LearnMoreTerm].self, from: learnMoreTermsData ?? Data())) ?? []
            _cachedLearnMoreTerms = decoded
            _learnMoreTermsCacheValid = true
            return decoded
        }
        set {
            learnMoreTermsData = try? JSONEncoder().encode(newValue)
            _cachedLearnMoreTerms = newValue
            _learnMoreTermsCacheValid = true
        }
    }

    /// Decoded suggested reading links (cached after first access).
    var suggestedReading: [SuggestedReading] {
        get {
            if _suggestedReadingCacheValid { return _cachedSuggestedReading ?? [] }
            let decoded = (try? JSONDecoder().decode([SuggestedReading].self, from: suggestedReadingData ?? Data())) ?? []
            _cachedSuggestedReading = decoded
            _suggestedReadingCacheValid = true
            return decoded
        }
        set {
            suggestedReadingData = try? JSONEncoder().encode(newValue)
            _cachedSuggestedReading = newValue
            _suggestedReadingCacheValid = true
        }
    }

    /// Typed depth level.
    nonisolated var depthLevel: DepthLevel {
        DepthLevel(rawValue: depthLevelRaw) ?? .standard
    }
}
