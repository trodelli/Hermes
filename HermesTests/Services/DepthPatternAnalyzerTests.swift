//
//  DepthPatternAnalyzerTests.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Testing
import Foundation
import SwiftData
@testable import Hermes

// MARK: - Depth Pattern Analyzer Tests

/// Tests for `DepthPatternAnalyzer` — content depth engagement analysis.
///
/// The analyzer reads `EnrichmentData` records from SwiftData
/// and computes depth distribution fractions (brief/standard/deep).
@Suite("DepthPatternAnalyzer")
@MainActor
struct DepthPatternAnalyzerTests {

    private let analyzer = DepthPatternAnalyzer.shared

    // MARK: - Helpers

    /// Inserts enrichment data with a specific depth level, attached to content items.
    private func insertEnrichments(
        depths: [DepthLevel],
        context: ModelContext
    ) {
        for depth in depths {
            let enrichment = TestFixtures.makeEnrichmentData(depthLevel: depth)
            let item = TestFixtures.makeContentItem(
                title: "Item for \(depth.rawValue)",
                sourceURL: URL(string: "https://example.com/\(UUID().uuidString)")!
            )
            context.insert(item)
            context.insert(enrichment)
            enrichment.contentItem = item
            item.enrichment = enrichment
        }
    }

    // MARK: - Insufficient Data

    @Test("Returns nil for insufficient enrichments")
    func insufficientData() throws {
        let context = try TestContainer.createContext()

        // Only 2 enrichments (below threshold of 3)
        insertEnrichments(depths: [.standard, .brief], context: context)
        try context.save()

        let result = analyzer.analyze(tier: .quarterly, modelContext: context)
        #expect(result == nil)
    }

    // MARK: - Depth Distribution

    @Test("Fractions sum to approximately 1.0")
    func fractionSum() throws {
        let context = try TestContainer.createContext()

        insertEnrichments(
            depths: [.brief, .standard, .deep, .standard, .brief],
            context: context
        )
        try context.save()

        let result = analyzer.analyze(tier: .quarterly, modelContext: context)
        guard let data = result else {
            Issue.record("Should have result with 5 enrichments")
            return
        }

        let sum = data.briefFraction + data.standardFraction + data.deepFraction
        #expect(sum > 0.95 && sum < 1.05, "Fractions should sum to ~1.0, got \(sum)")
    }

    @Test("All-brief enrichments yield briefFraction near 1.0")
    func allBrief() throws {
        let context = try TestContainer.createContext()

        insertEnrichments(
            depths: [.brief, .brief, .brief, .brief, .brief],
            context: context
        )
        try context.save()

        let result = analyzer.analyze(tier: .quarterly, modelContext: context)
        guard let data = result else {
            Issue.record("Should have result")
            return
        }

        #expect(data.briefFraction > 0.9, "Brief fraction should be near 1.0")
        #expect(data.deepFraction < 0.1, "Deep fraction should be near 0.0")
    }

    @Test("Mixed enrichments produce correct proportions")
    func mixedDepths() throws {
        let context = try TestContainer.createContext()

        // 2 brief, 2 standard, 1 deep → 0.4, 0.4, 0.2
        insertEnrichments(
            depths: [.brief, .brief, .standard, .standard, .deep],
            context: context
        )
        try context.save()

        let result = analyzer.analyze(tier: .quarterly, modelContext: context)
        guard let data = result else {
            Issue.record("Should have result")
            return
        }

        #expect(data.briefFraction > 0.3)
        #expect(data.standardFraction > 0.3)
        #expect(data.deepFraction > 0.1)
    }

    // MARK: - Preferred Depth

    @Test("preferredDepth returns dominant depth level")
    func preferredDepthComputed() throws {
        let context = try TestContainer.createContext()

        // 4 deep, 1 brief → deep dominates
        insertEnrichments(
            depths: [.deep, .deep, .deep, .deep, .brief],
            context: context
        )
        try context.save()

        let result = analyzer.analyze(tier: .quarterly, modelContext: context)
        guard let data = result else {
            Issue.record("Should have result")
            return
        }

        #expect(data.preferredDepth == .deep)
    }
}
