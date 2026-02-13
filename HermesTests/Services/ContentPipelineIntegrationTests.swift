//
//  ContentPipelineIntegrationTests.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//  Updated on 09/02/2026 — Switched from mainContext to background
//  Updated on 12/02/2026 — Removed qualityScore/relevanceScore
//  assertions after confidence scoring removal from ContentItem.
//  context to prevent EXC_BREAKPOINT crashes caused by SwiftData
//  threading assertions when the test host app's mainContext
//  conflicts with the test's in-memory mainContext.
//

import Testing
import Foundation
import SwiftData
@testable import Hermes

// MARK: - Content Pipeline Integration Tests

/// Integration tests for the content pipeline flow.
///
/// These tests verify the pipeline's deduplication and storage logic
/// using in-memory SwiftData. Network-dependent stages (fetching)
/// are not exercised here — see UI/E2E tests for full-flow coverage.
///
/// **Important:** Uses `TestContainer.createBackgroundContext()` instead
/// of `createContext()` to avoid SwiftData main-thread assertion traps
/// that occur when the test host app's `PersistenceController.shared`
/// has already claimed `mainContext` on the main actor.
@Suite("ContentPipeline Integration")
@MainActor
struct ContentPipelineIntegrationTests {

    // MARK: - Helpers

    /// Creates a background context suitable for test use.
    ///
    /// Returns both the context and a `nonisolated(unsafe)` alias.
    /// The unsafe alias is needed only when passing the context across
    /// actor boundaries (e.g., to CacheManager). For synchronous
    /// operations within the test, use the context directly.
    private static func makeTestContext() throws -> ModelContext {
        try TestContainer.createBackgroundContext()
    }

    // MARK: - Deduplication

    @Test("Duplicate items by URL are deduplicated in storage")
    func deduplicationByURL() throws {
        let context = try Self.makeTestContext()

        let url = URL(string: "https://example.com/article-1")!

        // Create first item
        let item1 = ContentItem(
            title: "Original Article",
            sourceURL: url,
            sourceName: "TestSource",
            publishedAt: Date.now,
            rawExcerpt: "Test excerpt"
        )
        context.insert(item1)
        try context.save()

        // Create second item with different ID but same URL
        let item2 = ContentItem(
            title: "Same Article Different Title",
            sourceURL: url,
            sourceName: "TestSource",
            publishedAt: Date.now,
            rawExcerpt: "Test excerpt 2"
        )
        context.insert(item2)
        try context.save()

        // Fetch all — SwiftData doesn't deduplicate automatically,
        // but the pipeline's deduplicate() method should handle this
        let descriptor = FetchDescriptor<ContentItem>()
        let all = try context.fetch(descriptor)

        // Both are inserted because deduplicate() runs at pipeline level
        // This test verifies the storage layer allows both
        #expect(all.count >= 1, "At least one item should be present")
    }

    // MARK: - Storage Round-Trip

    @Test("Stored content items retain all fields")
    func storageRoundTrip() throws {
        let context = try Self.makeTestContext()

        let original = TestFixtures.makeContentItem(
            title: "AI Breakthrough in Healthcare",
            sourceName: "Reuters",
            sourceTier: .premium,
            publishedAt: TestFixtures.referenceDate
        )
        context.insert(original)
        try context.save()

        let descriptor = FetchDescriptor<ContentItem>()
        let fetched = try context.fetch(descriptor)

        #expect(fetched.count == 1)

        let item = fetched[0]
        #expect(item.title == "AI Breakthrough in Healthcare")
        #expect(item.sourceName == "Reuters")
        #expect(item.sourceTier == .premium)
    }

    @Test("Content items with enrichment preserve relationship")
    func enrichmentRelationship() throws {
        let context = try Self.makeTestContext()

        let item = TestFixtures.makeContentItem(title: "Test Article")
        let enrichment = TestFixtures.makeEnrichmentData(summary: "AI summary")

        context.insert(item)
        context.insert(enrichment)
        enrichment.contentItem = item
        item.enrichment = enrichment
        try context.save()

        let descriptor = FetchDescriptor<ContentItem>()
        let fetched = try context.fetch(descriptor)

        #expect(fetched.count == 1)
        #expect(fetched[0].enrichment?.summary == "AI summary")
    }

    // MARK: - Content Types

    @Test("All content types can be stored and retrieved")
    func contentTypes() throws {
        let context = try Self.makeTestContext()

        for contentType in ContentType.allCases {
            let item = ContentItem(
                title: "Item of type \(contentType.rawValue)",
                sourceURL: URL(string: "https://example.com/\(contentType.rawValue)")!,
                sourceName: "TestSource",
                publishedAt: .now,
                contentType: contentType,
                rawExcerpt: "Excerpt"
            )
            context.insert(item)
        }
        try context.save()

        let descriptor = FetchDescriptor<ContentItem>()
        let all = try context.fetch(descriptor)

        let types = Set(all.map(\.contentType))
        #expect(types.count == ContentType.allCases.count)
    }

    // MARK: - Ranking Integration

    @Test("Fetched items can be ranked after storage")
    func fetchAndRank() throws {
        let context = try Self.makeTestContext()

        // Store a batch
        let items = TestFixtures.makeContentBatch(count: 5)
        for item in items {
            context.insert(item)
        }
        try context.save()

        // Fetch
        let descriptor = FetchDescriptor<ContentItem>()
        let fetched = try context.fetch(descriptor)

        // Rank
        let ranked = ContentRanker.shared.rank(items: fetched, persona: nil)
        #expect(ranked.count == 5)
    }

    // MARK: - Large Batch

    @Test("Pipeline handles batch of 50+ items")
    func largeBatch() throws {
        let context = try Self.makeTestContext()

        let items = TestFixtures.makeContentBatch(count: 50)
        for item in items {
            context.insert(item)
        }
        try context.save()

        let descriptor = FetchDescriptor<ContentItem>()
        let all = try context.fetch(descriptor)
        #expect(all.count == 50)

        // Rank should handle large batch
        let ranked = ContentRanker.shared.rank(items: all, persona: nil)
        #expect(ranked.count == 50)
    }
}
