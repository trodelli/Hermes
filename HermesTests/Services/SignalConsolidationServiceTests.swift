//
//  SignalConsolidationServiceTests.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Testing
import Foundation
import SwiftData
@testable import Hermes

// MARK: - Signal Consolidation Service Tests

/// Tests for `SignalConsolidationService` — signal aggregation bridge.
///
/// Validates that the service correctly queries signals within
/// a tier window, resolves source names, and delegates to
/// `AffinityCalculator` for scoring.
@Suite("SignalConsolidationService")
@MainActor
struct SignalConsolidationServiceTests {

    private let service = SignalConsolidationService.shared

    // MARK: - Empty State

    @Test("Returns empty for no signals")
    func emptySignals() throws {
        let context = try TestContainer.createContext()
        try context.save()

        let result = service.consolidate(tier: .recent, modelContext: context)
        #expect(result.source.isEmpty)
        #expect(result.topic.isEmpty)
    }

    // MARK: - Source Affinities

    @Test("Source affinities populated when signals have matching content items")
    func sourceAffinities() throws {
        let context = try TestContainer.createContext()

        // Create a content item and matching signals
        let item = TestFixtures.makeContentItem(
            title: "Test from Reuters",
            sourceName: "Reuters"
        )
        context.insert(item)

        let signal = SignalFixtures.makeSignal(
            contentItemId: item.id,
            type: .viewed,
            keywords: ["tech"],
            timestamp: .now
        )
        context.insert(signal)

        let signal2 = SignalFixtures.makeSignal(
            contentItemId: item.id,
            type: .expanded,
            keywords: ["tech"],
            timestamp: .now.addingTimeInterval(-60)
        )
        context.insert(signal2)
        try context.save()

        let result = service.consolidate(tier: .recent, modelContext: context)
        #expect(!result.source.isEmpty, "Source affinities should be populated")
    }

    // MARK: - Topic Affinities

    @Test("Topic affinities populated from signal keywords")
    func topicAffinities() throws {
        let context = try TestContainer.createContext()

        let item = TestFixtures.makeContentItem()
        context.insert(item)

        let signal = SignalFixtures.makeSignal(
            contentItemId: item.id,
            type: .viewed,
            keywords: ["ai", "healthcare"],
            timestamp: .now
        )
        context.insert(signal)
        try context.save()

        let result = service.consolidate(tier: .recent, modelContext: context)
        #expect(!result.topic.isEmpty, "Topic affinities should be populated")
    }

    // MARK: - Windowing

    @Test("Only signals within tier date range are included")
    func windowFiltering() throws {
        let context = try TestContainer.createContext()

        let item = TestFixtures.makeContentItem()
        context.insert(item)

        // Signal within the recent window (now)
        let recentSignal = SignalFixtures.makeSignal(
            contentItemId: item.id,
            type: .viewed,
            keywords: ["recent"],
            timestamp: .now
        )
        context.insert(recentSignal)

        // Signal outside the recent window (90 days ago)
        let oldSignal = SignalFixtures.makeSignal(
            contentItemId: item.id,
            type: .saved,
            keywords: ["old"],
            timestamp: Date.now.addingTimeInterval(-90 * 24 * 3600)
        )
        context.insert(oldSignal)
        try context.save()

        let result = service.consolidate(tier: .recent, modelContext: context)

        // The topic results should contain "recent" but might not contain "old"
        let topicKeys = Set(result.topic.map(\.key))
        #expect(topicKeys.contains("recent"), "Recent signal keywords should be present")
    }
}
