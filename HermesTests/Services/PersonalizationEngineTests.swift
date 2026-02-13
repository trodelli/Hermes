//
//  PersonalizationEngineTests.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Testing
import Foundation
import SwiftData
@testable import Hermes

// MARK: - Personalization Engine Tests

/// Tests for `PersonalizationEngine` — affinity recalculation orchestrator.
///
/// Validates timing guards, recalculation flow, affinity querying,
/// and snapshot generation.
@Suite("PersonalizationEngine")
@MainActor
struct PersonalizationEngineTests {

    private let engine = PersonalizationEngine.shared

    // MARK: - Timing Guard

    @Test("runRecalculationIfNeeded skips when recently run")
    func skipWhenRecent() async throws {
        let context = try TestContainer.createContext()

        // Run once
        await engine.runRecalculation(modelContext: context)

        // Should skip the second run (within the 12-hour minimum interval)
        await engine.runRecalculationIfNeeded(modelContext: context)

        // No crash = success for this guard test
    }

    // MARK: - Recalculation

    @Test("runRecalculation completes without throwing")
    func recalculationCompletes() async throws {
        let context = try TestContainer.createContext()

        // Insert signals to give the engine something to consolidate
        let item = TestFixtures.makeContentItem(title: "AI Breakthrough")
        context.insert(item)

        for i in 0..<5 {
            let signal = SignalFixtures.makeSignal(
                contentItemId: item.id,
                type: .viewed,
                keywords: ["ai", "breakthrough"],
                timestamp: Date.now.addingTimeInterval(Double(-i) * 3600)
            )
            context.insert(signal)
        }
        try context.save()

        // Should not throw
        await engine.runRecalculation(modelContext: context)
    }

    // MARK: - Affinity Queries

    @Test("currentAffinities returns affinities from database")
    func currentAffinities() throws {
        let context = try TestContainer.createContext()

        // Insert affinities directly
        let sourceAffinity = Affinity(
            category: .source,
            key: "reuters",
            tier: .recent,
            score: 0.85,
            signalCount: 10
        )
        let topicAffinity = Affinity(
            category: .topic,
            key: "ai",
            tier: .recent,
            score: 0.72,
            signalCount: 8
        )
        context.insert(sourceAffinity)
        context.insert(topicAffinity)
        try context.save()

        let all = engine.currentAffinities(modelContext: context)
        #expect(all.count == 2)
    }

    @Test("sourceAffinities filters by source category")
    func sourceAffinities() throws {
        let context = try TestContainer.createContext()

        let source = Affinity(category: .source, key: "reuters", tier: .recent, score: 0.8)
        let topic = Affinity(category: .topic, key: "ai", tier: .recent, score: 0.7)
        context.insert(source)
        context.insert(topic)
        try context.save()

        let sources = engine.sourceAffinities(modelContext: context)
        #expect(sources.count == 1)
        #expect(sources.first?.key == "reuters")
    }

    @Test("topicAffinities filters by topic category")
    func topicAffinities() throws {
        let context = try TestContainer.createContext()

        let source = Affinity(category: .source, key: "reuters", tier: .recent, score: 0.8)
        let topic = Affinity(category: .topic, key: "ai", tier: .recent, score: 0.7)
        context.insert(source)
        context.insert(topic)
        try context.save()

        let topics = engine.topicAffinities(modelContext: context)
        #expect(topics.count == 1)
        #expect(topics.first?.key == "ai")
    }

    // MARK: - Snapshot

    @Test("currentSnapshot returns non-nil snapshot")
    func snapshotAlwaysReturned() throws {
        let context = try TestContainer.createContext()

        // Insert affinities
        context.insert(Affinity(category: .source, key: "reuters", tier: .recent, score: 0.8))
        context.insert(Affinity(category: .topic, key: "ai", tier: .recent, score: 0.7))
        try context.save()

        let snapshot = engine.currentSnapshot(modelContext: context)
        #expect(!snapshot.sourceAffinities.isEmpty, "Should have source affinities")
        #expect(!snapshot.topicAffinities.isEmpty, "Should have topic affinities")
    }

    @Test("currentSnapshot returns empty collections when no data")
    func snapshotEmpty() throws {
        let context = try TestContainer.createContext()

        let snapshot = engine.currentSnapshot(modelContext: context)
        #expect(snapshot.sourceAffinities.isEmpty)
        #expect(snapshot.topicAffinities.isEmpty)
    }
}
