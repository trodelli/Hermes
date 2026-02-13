//
//  ContentRankerTests.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//  Updated on 12/02/2026 — Removed references to ContentItem
//  qualityScore and relevanceScore properties after confidence
//  scoring removal. Tests now validate observable ranking behavior
//  (ordering, count) rather than internal score values.
//

import Testing
import Foundation
import SwiftData
@testable import Hermes

// MARK: - Content Ranker Tests

/// Tests for `ContentRanker` — persona-based content ranking.
///
/// Validates scoring formula components, diversity floor enforcement,
/// and edge cases like empty input and nil persona.
///
/// Note: The ranker computes scores internally but does not expose
/// them on `ContentItem`. Tests validate observable behavior:
/// ranking order, item count, and relative positioning.
@Suite("ContentRanker")
@MainActor
struct ContentRankerTests {

    private let ranker = ContentRanker.shared

    // MARK: - Empty Input

    @Test("rank returns empty for empty input")
    func emptyInput() {
        let result = ranker.rank(items: [], persona: nil)
        #expect(result.isEmpty)
    }

    // MARK: - Ranking Behavior

    @Test("rank returns all items")
    func allItemsReturned() {
        let items = TestFixtures.makeContentBatch(count: 5)
        let ranked = ranker.rank(items: items, persona: nil)

        #expect(ranked.count == 5)
    }

    @Test("rank returns items in a deterministic order")
    func deterministicOrder() {
        let items = TestFixtures.makeContentBatch(count: 10)
        let ranked1 = ranker.rank(items: items, persona: nil)
        let ranked2 = ranker.rank(items: items, persona: nil)

        let ids1 = ranked1.map(\.id)
        let ids2 = ranked2.map(\.id)
        #expect(ids1 == ids2, "Same input should produce same ranking order")
    }

    // MARK: - Source Credibility

    @Test("Premium source items rank higher than emerging")
    func sourceTierScoring() {
        let premium = TestFixtures.makeContentItem(
            title: "Reuters Breaking News",
            sourceName: "Reuters"
        )
        premium.sourceTierRaw = SourceTier.premium.rawValue

        let emerging = TestFixtures.makeContentItem(
            title: "New Blog Post",
            sourceName: "Random Blog"
        )
        emerging.sourceTierRaw = SourceTier.emerging.rawValue

        let ranked = ranker.rank(items: [emerging, premium], persona: nil)

        // Premium should rank higher
        #expect(ranked.first?.sourceTier == .premium)
    }

    // MARK: - Recency

    @Test("Recent items rank higher than old items")
    func recencyBoost() {
        let recent = TestFixtures.makeContentItem(
            title: "Just Published Today",
            publishedAt: .now
        )

        let old = TestFixtures.makeContentItem(
            title: "Published Last Week",
            publishedAt: Date.now.addingTimeInterval(-7 * 24 * 3600)
        )

        let ranked = ranker.rank(items: [old, recent], persona: nil)

        #expect(ranked.first?.title == "Just Published Today",
                "Recent item should rank higher")
    }

    // MARK: - Topic Affinity

    @Test("Items matching topic affinity rank higher")
    func topicAffinityBoosting() throws {
        let context = try TestContainer.createContext()

        // Create a topic affinity for "ai"
        let affinity = TopicAffinity(topic: "ai", weight: 0.9)
        context.insert(affinity)

        let aiItem = TestFixtures.makeContentItem(
            title: "Major AI Breakthrough in Healthcare",
            publishedAt: .now
        )

        let otherItem = TestFixtures.makeContentItem(
            title: "Local Sports Team Wins Championship",
            publishedAt: .now
        )

        let ranked = ranker.rank(
            items: [otherItem, aiItem],
            persona: nil,
            affinities: [affinity]
        )

        #expect(ranked.first?.title.contains("AI") == true,
                "AI item should rank higher with AI affinity")
    }

    // MARK: - Source Affinity

    @Test("Source affinity boosts items from preferred sources")
    func sourceAffinityBoosting() throws {
        let context = try TestContainer.createContext()

        let sourceAff = Affinity(
            category: .source,
            key: "reuters",
            tier: .recent,
            score: 0.95
        )
        context.insert(sourceAff)

        let reutersItem = TestFixtures.makeContentItem(
            title: "Reuters Latest Report",
            sourceName: "Reuters",
            publishedAt: .now
        )
        reutersItem.sourceTierRaw = SourceTier.premium.rawValue

        let otherItem = TestFixtures.makeContentItem(
            title: "Other Source Report",
            sourceName: "Other Source",
            publishedAt: .now
        )
        otherItem.sourceTierRaw = SourceTier.premium.rawValue

        let ranked = ranker.rank(
            items: [otherItem, reutersItem],
            persona: nil,
            sourceAffinities: [sourceAff]
        )

        #expect(ranked.first?.sourceName == "Reuters",
                "Reuters should rank higher with source affinity")
    }

    // MARK: - Nil Persona

    @Test("Nil persona still produces valid ranking")
    func nilPersona() {
        let items = TestFixtures.makeContentBatch(count: 3)
        let ranked = ranker.rank(items: items, persona: nil)

        #expect(ranked.count == 3)
    }

    // MARK: - Source Tier Impact

    @Test("Premium tier items rank above social tier items")
    func sourceTierImpact() {
        let premium = TestFixtures.makeContentItem(
            title: "Premium Source Content",
            sourceName: "Reuters",
            publishedAt: .now
        )
        premium.sourceTierRaw = SourceTier.premium.rawValue

        let social = TestFixtures.makeContentItem(
            title: "Social Source Content",
            sourceName: "Reddit",
            publishedAt: .now
        )
        social.sourceTierRaw = SourceTier.social.rawValue

        let ranked = ranker.rank(items: [social, premium], persona: nil)

        #expect(ranked.first?.sourceTier == .premium,
                "Premium tier should rank above social tier")
    }
}
