//
//  SignalCollectorTests.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Testing
import Foundation
import SwiftData
@testable import Hermes

// MARK: - Signal Collector Tests

/// Tests for `SignalCollector` — lightweight signal recording service.
///
/// Validates that each recording method creates the correct signal type,
/// extracts keywords, and handles edge cases like sub-2s dwell times.
@Suite("SignalCollector")
@MainActor
struct SignalCollectorTests {

    // MARK: - Helpers

    /// Creates a test context and content item for signal recording.
    private func makeTestContext() throws -> (ModelContext, ContentItem) {
        let context = try TestContainer.createContext()
        let item = TestFixtures.makeContentItem(
            title: "Machine Learning Advances in Healthcare"
        )
        context.insert(item)
        try context.save()
        return (context, item)
    }

    /// Fetches all signals from the context.
    private func fetchSignals(context: ModelContext) throws -> [InteractionSignal] {
        let descriptor = FetchDescriptor<InteractionSignal>()
        return try context.fetch(descriptor)
    }

    // MARK: - Signal Type Tests

    @Test("recordView creates a viewed signal")
    func recordView() throws {
        let (context, item) = try makeTestContext()

        SignalCollector.recordView(item: item, modelContext: context)

        let signals = try fetchSignals(context: context)
        #expect(signals.count == 1)
        #expect(signals[0].signalType == .viewed)
        #expect(signals[0].contentItemId == item.id)
        #expect(signals[0].value == 1.0)
    }

    @Test("recordExpand creates an expanded signal")
    func recordExpand() throws {
        let (context, item) = try makeTestContext()

        SignalCollector.recordExpand(item: item, modelContext: context)

        let signals = try fetchSignals(context: context)
        #expect(signals.count == 1)
        #expect(signals[0].signalType == .expanded)
    }

    @Test("recordSave creates a saved signal")
    func recordSave() throws {
        let (context, item) = try makeTestContext()

        SignalCollector.recordSave(item: item, modelContext: context)

        let signals = try fetchSignals(context: context)
        #expect(signals.count == 1)
        #expect(signals[0].signalType == .saved)
    }

    @Test("recordShare creates a shared signal")
    func recordShare() throws {
        let (context, item) = try makeTestContext()

        SignalCollector.recordShare(item: item, modelContext: context)

        let signals = try fetchSignals(context: context)
        #expect(signals.count == 1)
        #expect(signals[0].signalType == .shared)
    }

    // MARK: - Dwell Time

    @Test("recordDwellTime creates signal for sufficient duration")
    func dwellTimeSufficient() throws {
        let (context, item) = try makeTestContext()

        SignalCollector.recordDwellTime(item: item, seconds: 30.0, modelContext: context)

        let signals = try fetchSignals(context: context)
        #expect(signals.count == 1)
        #expect(signals[0].signalType == .dwellTime)
        #expect(signals[0].value == 30.0)
    }

    @Test("recordDwellTime ignores sub-2s durations")
    func dwellTimeIgnored() throws {
        let (context, item) = try makeTestContext()

        SignalCollector.recordDwellTime(item: item, seconds: 1.5, modelContext: context)

        let signals = try fetchSignals(context: context)
        #expect(signals.isEmpty, "Sub-2s dwell time should be ignored")
    }

    @Test("recordDwellTime records exactly 2s boundary")
    func dwellTimeBoundary() throws {
        let (context, item) = try makeTestContext()

        SignalCollector.recordDwellTime(item: item, seconds: 2.0, modelContext: context)

        let signals = try fetchSignals(context: context)
        // 2.0 is NOT > 2, so it should be ignored
        #expect(signals.isEmpty, "Exactly 2.0s should be ignored (guard is > 2)")
    }

    // MARK: - Keywords

    @Test("Signals have topic keywords extracted from title")
    func topicKeywordsPresent() throws {
        let (context, item) = try makeTestContext()

        SignalCollector.recordView(item: item, modelContext: context)

        let signals = try fetchSignals(context: context)
        let keywords = signals[0].topicKeywords

        #expect(!keywords.isEmpty, "Should extract keywords from title")
        // "Machine Learning Advances in Healthcare"
        // Stop words: "in" (3 chars but a stop word)
        // Expected keywords: machine, learning, advances, healthcare
        #expect(keywords.contains("machine") || keywords.contains("learning") || keywords.contains("healthcare"))
    }

    @Test("Multiple signals from same item are independent")
    func independentSignals() throws {
        let (context, item) = try makeTestContext()

        SignalCollector.recordView(item: item, modelContext: context)
        SignalCollector.recordExpand(item: item, modelContext: context)
        SignalCollector.recordSave(item: item, modelContext: context)

        let signals = try fetchSignals(context: context)
        #expect(signals.count == 3)

        let types = Set(signals.map(\.signalType))
        #expect(types.contains(.viewed))
        #expect(types.contains(.expanded))
        #expect(types.contains(.saved))
    }
}
