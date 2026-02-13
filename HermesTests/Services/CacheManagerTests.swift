//
//  CacheManagerTests.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Testing
import Foundation
import SwiftData
@testable import Hermes

// MARK: - Cache Manager Tests

/// Tests for `CacheManager` — cache eviction and maintenance.
///
/// Uses in-memory SwiftData via `TestContainer.createBackgroundContext()`
/// to provide a `ModelContext` that is safe to pass across actor
/// boundaries (unlike `mainContext` which is MainActor-bound).
///
/// Note: `nonisolated(unsafe)` is required to bridge `ModelContext`
/// (non-Sendable) across the MainActor → CacheManager actor boundary.
/// This is safe here because tests run serially and solely own the context.
@Suite("CacheManager")
@MainActor
struct CacheManagerTests {

    // MARK: - Entity Count

    @Test("estimatedEntityCount returns zero for empty store")
    func emptyEntityCount() async throws {
        let context = try TestContainer.createBackgroundContext()
        nonisolated(unsafe) let unsafeContext = context
        let count = await CacheManager.shared.estimatedEntityCount(modelContext: unsafeContext)
        #expect(count == 0)
    }

    @Test("estimatedEntityCount counts inserted entities")
    func entityCountAfterInsert() async throws {
        let context = try TestContainer.createBackgroundContext()

        // Insert content items
        let items = TestFixtures.makeContentBatch(count: 3)
        for item in items {
            context.insert(item)
        }
        try context.save()

        nonisolated(unsafe) let unsafeContext = context
        let count = await CacheManager.shared.estimatedEntityCount(modelContext: unsafeContext)
        #expect(count >= 3, "Should count at least the 3 content items")
    }

    // MARK: - Content Eviction

    @Test("Maintenance evicts expired content items")
    func evictExpiredContent() async throws {
        let context = try TestContainer.createBackgroundContext()

        // Create an old item (60 days ago — beyond 30-day retention)
        let oldItem = TestFixtures.makeContentItem(
            title: "Old Article",
            publishedAt: Date.now.addingTimeInterval(-60 * 24 * 3600)
        )
        // Manually set ingestedAt to old date
        oldItem.ingestedAt = Date.now.addingTimeInterval(-60 * 24 * 3600)
        context.insert(oldItem)

        // Create a recent item
        let recentItem = TestFixtures.makeContentItem(
            title: "Recent Article",
            publishedAt: .now
        )
        context.insert(recentItem)

        try context.save()

        // Run maintenance
        nonisolated(unsafe) let unsafeContext = context
        await CacheManager.shared.performMaintenance(modelContext: unsafeContext)

        // Verify: old item evicted, recent item preserved
        let descriptor = FetchDescriptor<ContentItem>()
        let remaining = try context.fetch(descriptor)

        #expect(remaining.count == 1)
        #expect(remaining.first?.title == "Recent Article")
    }

    @Test("Maintenance preserves saved items even if expired")
    func preserveSavedItems() async throws {
        let context = try TestContainer.createBackgroundContext()

        // Create an old saved item
        let savedItem = TestFixtures.makeContentItem(
            title: "Saved Old Article",
            publishedAt: Date.now.addingTimeInterval(-60 * 24 * 3600)
        )
        savedItem.ingestedAt = Date.now.addingTimeInterval(-60 * 24 * 3600)
        savedItem.isSaved = true
        context.insert(savedItem)

        try context.save()

        // Run maintenance
        nonisolated(unsafe) let unsafeContext = context
        await CacheManager.shared.performMaintenance(modelContext: unsafeContext)

        // Verify: saved item preserved despite being old
        let descriptor = FetchDescriptor<ContentItem>()
        let remaining = try context.fetch(descriptor)

        #expect(remaining.count == 1)
        #expect(remaining.first?.title == "Saved Old Article")
    }

    // MARK: - Orphaned Enrichments

    @Test("Maintenance removes orphaned enrichments")
    func evictOrphanedEnrichments() async throws {
        let context = try TestContainer.createBackgroundContext()

        // Create an orphan enrichment (no parent content item)
        let orphan = TestFixtures.makeEnrichmentData(summary: "Orphaned")
        context.insert(orphan)

        try context.save()

        // Run maintenance
        nonisolated(unsafe) let unsafeContext = context
        await CacheManager.shared.performMaintenance(modelContext: unsafeContext)

        // Verify orphan removed
        let descriptor = FetchDescriptor<EnrichmentData>()
        let remaining = try context.fetch(descriptor)

        #expect(remaining.isEmpty)
    }
}
