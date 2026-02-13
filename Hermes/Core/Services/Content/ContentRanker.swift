//
//  ContentRanker.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import SwiftData
import os.log

// MARK: - Content Ranker

/// Persona-based content relevance scoring and diversity-aware ranking.
///
/// Combines multiple signals — source credibility, topic affinity,
/// recency, and content quality — into a unified relevance score
/// (0.0–1.0) on each `ContentItem`. The diversity floor ensures
/// at least 15% of ranked content comes from outside the user's
/// primary industry, preventing information silos.
///
/// **Scoring Formula:**
/// ```
/// score = (
///   sourceWeight      × 0.20 +    // Source tier credibility
///   topicWeight       × 0.35 +    // Persona industry + affinity match
///   recencyWeight     × 0.20 +    // Exponential decay (12h half-life)
///   credibilityWeight × 0.25      // Source credibility proxy
/// )
/// ```
///
/// - SeeAlso: `AppConstants.Pipeline.diversityFloorPercent`
/// - SeeAlso: `TopicAffinity` for learned topic weights
/// - SeeAlso: `Affinity` for Phase 16 source/topic affinities
struct ContentRanker: Sendable {

    // MARK: - Shared Instance

    static let shared = ContentRanker()
    private init() {}

    // MARK: - Scoring Weights

    /// Weight distribution across scoring dimensions.
    private enum Weight {
        static let source: Double   = 0.20
        static let topic: Double    = 0.35
        static let recency: Double  = 0.20
        static let quality: Double  = 0.25
    }

    /// Source tier credibility weights.
    private enum SourceWeight {
        static let premium: Double     = 1.0
        static let established: Double = 0.8
        static let emerging: Double    = 0.6
        static let social: Double      = 0.4
    }

    /// Recency half-life in seconds (12 hours).
    private static let recencyHalfLife: TimeInterval = 12 * 3600

    // MARK: - Public API

    /// Scores and sorts an array of content items based on persona relevance.
    ///
    /// Items are scored individually, sorted by relevance, and then
    /// adjusted to enforce the diversity floor.
    ///
    /// - Parameters:
    ///   - items: Content items to rank.
    ///   - persona: The user's persona for industry context.
    ///   - affinities: Learned topic affinities for keyword matching.
    ///   - sourceAffinities: Learned source affinities for source boosting.
    ///   - trendingTopics: Trending social topics for relevance boost.
    /// - Returns: Items sorted by relevance with diversity enforced.
    func rank(
        items: [ContentItem],
        persona: UserPersona?,
        affinities: [TopicAffinity] = [],
        sourceAffinities: [Affinity] = [],
        trendingTopics: [TrendingTopic] = []
    ) -> [ContentItem] {
        guard !items.isEmpty else { return [] }

        let primaryKeywords = extractPrimaryKeywords(from: persona)
        let affinityMap = buildAffinityMap(from: affinities)
        let sourceAffinityMap = buildSourceAffinityMap(from: sourceAffinities)
        let trendingKeywords = Set(trendingTopics.map(\.keyword))

        // Compute scores and sort by relevance
        let scored: [(item: ContentItem, score: Double)] = items.map { item in
            var score = computeScore(
                item: item,
                primaryKeywords: primaryKeywords,
                affinityMap: affinityMap,
                sourceAffinityMap: sourceAffinityMap
            )

            // Apply modest trending boost (10%) for items matching a trend
            if !trendingKeywords.isEmpty {
                let title = item.title.lowercased()
                let hasTrendMatch = trendingKeywords.contains { title.contains($0) }
                if hasTrendMatch {
                    score = min(1.0, score * 1.10)
                }
            }

            return (item: item, score: score)
        }

        // Sort by computed relevance score
        var ranked = scored.sorted { $0.score > $1.score }.map(\.item)

        // Enforce diversity floor
        ranked = enforceDiversityFloor(
            items: ranked,
            primaryKeywords: primaryKeywords
        )

        os.Logger.content.info("Ranked \(ranked.count) items")

        return ranked
    }

    // MARK: - Individual Item Scoring

    /// Computes the composite relevance score for a single item.
    private func computeScore(
        item: ContentItem,
        primaryKeywords: Set<String>,
        affinityMap: [String: Double],
        sourceAffinityMap: [String: Double] = [:]
    ) -> Double {
        let sourceScore   = computeSourceScore(tier: item.sourceTier)
        let topicScore    = computeTopicScore(item: item, primaryKeywords: primaryKeywords, affinityMap: affinityMap)
        let recencyScore  = computeRecencyScore(publishedAt: item.publishedAt)
        let qualityScore  = Double(credibilityScore(for: item.sourceTier)) / 100.0

        // Source affinity boost: blend source tier credibility with learned preference
        let sourceAffinityBoost = sourceAffinityMap[item.sourceName.lowercased()] ?? 0.0
        let blendedSourceScore = sourceScore * 0.7 + sourceAffinityBoost * 0.3

        return (
            blendedSourceScore * Weight.source  +
            topicScore         * Weight.topic   +
            recencyScore       * Weight.recency +
            qualityScore       * Weight.quality
        )
    }

    // MARK: - Source Credibility Score

    /// Maps source tier to a 0.0–1.0 credibility weight.
    private func computeSourceScore(tier: SourceTier) -> Double {
        switch tier {
        case .premium:     SourceWeight.premium
        case .established: SourceWeight.established
        case .emerging:    SourceWeight.emerging
        case .social:      SourceWeight.social
        }
    }

    // MARK: - Topic Relevance Score

    /// Computes topic relevance by matching item text against
    /// persona keywords and learned affinities.
    ///
    /// Uses word-boundary matching to prevent false positives
    /// (e.g. "AI" matching "available" or "email").
    private func computeTopicScore(
        item: ContentItem,
        primaryKeywords: Set<String>,
        affinityMap: [String: Double]
    ) -> Double {
        let searchText = "\(item.title) \(item.rawExcerpt)".lowercased()
        // Tokenize into word set for boundary-aware matching
        let words = Set(
            searchText.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
                .map { String($0) }
        )
        var score = 0.0
        var matches = 0

        // Primary industry keyword match (word-boundary)
        for keyword in primaryKeywords {
            if matchesWordBoundary(keyword.lowercased(), in: words, fullText: searchText) {
                score += 1.0
                matches += 1
            }
        }

        // Affinity-based keyword match (word-boundary)
        for (topic, weight) in affinityMap {
            if matchesWordBoundary(topic.lowercased(), in: words, fullText: searchText) {
                score += weight
                matches += 1
            }
        }

        // Normalize: more matches = higher score, capped at 1.0
        guard matches > 0 else {
            return AppConstants.Pipeline.unmatchedBaseRelevance
        }
        return min(score / Double(max(matches, 1)), 1.0)
    }

    /// Word-boundary matching: single-word keywords must be exact word
    /// matches; multi-word keywords (e.g. "machine learning") require
    /// all constituent words to be present in the token set.
    private func matchesWordBoundary(
        _ keyword: String,
        in words: Set<String>,
        fullText: String
    ) -> Bool {
        let keywordWords = keyword.split(separator: " ").map(String.init)
        if keywordWords.count == 1 {
            // Single word: exact token match
            return words.contains(keyword)
        } else {
            // Multi-word: all words must be present
            return keywordWords.allSatisfy { words.contains($0) }
        }
    }

    // MARK: - Recency Score

    /// Computes recency using exponential decay with a 12-hour half-life.
    ///
    /// Recent articles score close to 1.0; articles older than
    /// ~48 hours approach 0.1.
    private func computeRecencyScore(publishedAt: Date) -> Double {
        let ageSeconds = max(0, Date.now.timeIntervalSince(publishedAt))
        let decayConstant = log(2.0) / Self.recencyHalfLife
        return max(exp(-decayConstant * ageSeconds), 0.05)
    }

    // MARK: - Diversity Floor

    /// Enforces the diversity floor by interleaving non-primary-industry
    /// content if the floor is not naturally met. Also enforces source domain
    /// diversity to prevent any single source from dominating (max 30%).
    ///
    /// Algorithm:
    /// 1. Enforce source-level diversity (no single source > 30% of results)
    /// 2. Separate items into primary-match and diverse
    /// 3. If diverse percentage ≥ floor, return as-is
    /// 4. Otherwise, interleave diverse items at regular intervals
    private func enforceDiversityFloor(
        items: [ContentItem],
        primaryKeywords: Set<String>
    ) -> [ContentItem] {
        guard !items.isEmpty else { return [] }

        // First enforce source-level diversity (no single source > 30%)
        let sourceDiversified = enforceSourceDiversity(items: items)

        let floorPercent = Double(AppConstants.Pipeline.diversityFloorPercent) / 100.0
        let availableSources = Set(sourceDiversified.map(\.sourceName)).count
        let targetDiverseCount = max(1, min(
            Int(ceil(Double(sourceDiversified.count) * floorPercent)),
            availableSources
        ))

        // Classify items
        var primaryItems: [ContentItem] = []
        var diverseItems: [ContentItem] = []

        for item in sourceDiversified {
            let text = "\(item.title) \(item.rawExcerpt)".lowercased()
            let isPrimary = primaryKeywords.contains { text.contains($0.lowercased()) }
            if isPrimary {
                primaryItems.append(item)
            } else {
                diverseItems.append(item)
            }
        }

        // If diversity floor already met, return as-is
        if diverseItems.count >= targetDiverseCount {
            return sourceDiversified
        }

        // If not enough diverse items exist at all, return as-is
        guard !diverseItems.isEmpty else { return sourceDiversified }

        // Interleave diverse items at regular intervals
        var result = primaryItems
        let interval = max(1, result.count / (targetDiverseCount + 1))

        for (index, diverseItem) in diverseItems.prefix(targetDiverseCount).enumerated() {
            let insertionPoint = min((index + 1) * interval, result.count)
            result.insert(diverseItem, at: insertionPoint)
        }

        return result
    }

    /// Enforces source-level domain diversity by ensuring no single source
    /// comprises more than 30% of the results.
    ///
    /// If a source exceeds the threshold, items from that source are
    /// downsampled to maintain diversity.
    private func enforceSourceDiversity(items: [ContentItem]) -> [ContentItem] {
        guard !items.isEmpty else { return [] }

        let maxSourcePercent = 0.30  // No single source > 30%
        let maxSourceCount = max(1, Int(ceil(Double(items.count) * maxSourcePercent)))

        // Count items per source
        var sourceCount: [String: Int] = [:]
        for item in items {
            sourceCount[item.sourceName, default: 0] += 1
        }

        // If no source exceeds the limit, return as-is
        if sourceCount.values.allSatisfy({ $0 <= maxSourceCount }) {
            return items
        }

        // Downsample sources that exceed the limit
        var result: [ContentItem] = []
        var sourceCounts: [String: Int] = [:]

        for item in items {
            let sourceName = item.sourceName
            let currentCount = sourceCounts[sourceName, default: 0]

            // Include item if source hasn't hit the limit yet
            if currentCount < maxSourceCount {
                result.append(item)
                sourceCounts[sourceName] = currentCount + 1
            }
        }

        return result
    }

    // MARK: - Quality Score Proxy

    /// Maps source tier to a numeric credibility score (0–100).
    /// Used as a quality signal now that the explicit quality score
    /// has been removed from ContentItem.
    private func credibilityScore(for tier: SourceTier) -> Int {
        switch tier {
        case .premium:     90
        case .established: 75
        case .emerging:    60
        case .social:      40
        }
    }

    // MARK: - Keyword Extraction

    /// Extracts searchable keywords from the user's persona.
    ///
    /// Combines primary industry keywords, sub-sector keywords,
    /// and cross-sector tag IDs into a flat set.
    private func extractPrimaryKeywords(from persona: UserPersona?) -> Set<String> {
        guard let persona else { return [] }

        var keywords = Set<String>()

        if let primary = persona.primaryIndustry {
            keywords.insert(primary.sectorName)
            for sub in primary.subSectors {
                keywords.insert(sub.name)
            }
        }

        for interest in persona.secondaryInterests {
            keywords.insert(interest.sectorName)
        }

        for tagId in persona.crossSectorTagIds {
            keywords.insert(tagId)
        }

        return keywords
    }

    /// Builds a topic → weight lookup from `TopicAffinity` models.
    private func buildAffinityMap(from affinities: [TopicAffinity]) -> [String: Double] {
        var map: [String: Double] = [:]
        for affinity in affinities where affinity.weight > 0.05 {
            map[affinity.topic] = affinity.weight
        }
        return map
    }

    /// Builds a source name → score lookup from `Affinity` source models.
    private func buildSourceAffinityMap(from affinities: [Affinity]) -> [String: Double] {
        var map: [String: Double] = [:]
        for affinity in affinities where affinity.score > 0.05 {
            map[affinity.key] = affinity.score
        }
        return map
    }
}
