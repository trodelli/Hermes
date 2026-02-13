//
//  DepthAdjusterTests.swift
//  HermesTests
//
//  Created for Phase 19: Content & AI Refinement.
//
//  Tests for the DepthAdjuster service, verifying each depth level
//  produces the expected enrichment parameters.

import Testing
@testable import Hermes

// MARK: - DepthAdjuster Tests

@MainActor
struct DepthAdjusterTests {

    private let adjuster = DepthAdjuster()

    // MARK: - Brief Depth

    @Test("Brief depth produces minimal parameters")
    func briefDepthParameters() {
        let params = adjuster.parameters(for: .brief)

        #expect(params.summaryWordRange == 20...50)
        #expect(params.maxKeyInsights == 0)
        #expect(params.maxTakeaways == 0)
        #expect(params.includeAnalysis == false)
        #expect(params.includeSourceReferences == false)
        #expect(params.includeLearnMoreTerms == false)
        #expect(params.maxLearnMoreTerms == 0)
        #expect(!params.depthInstruction.isEmpty)
    }

    // MARK: - Standard Depth

    @Test("Standard depth produces moderate parameters")
    func standardDepthParameters() {
        let params = adjuster.parameters(for: .standard)

        #expect(params.summaryWordRange == 200...400)
        #expect(params.maxKeyInsights == 3)
        #expect(params.maxTakeaways == 2)
        #expect(params.includeAnalysis == true)
        #expect(params.includeSourceReferences == true)
        #expect(params.includeLearnMoreTerms == true)
        #expect(params.maxLearnMoreTerms == 3)
        #expect(!params.depthInstruction.isEmpty)
    }

    // MARK: - Deep Depth

    @Test("Deep depth produces comprehensive parameters")
    func deepDepthParameters() {
        let params = adjuster.parameters(for: .deep)

        #expect(params.summaryWordRange == 400...800)
        #expect(params.maxKeyInsights == 5)
        #expect(params.maxTakeaways == 4)
        #expect(params.includeAnalysis == true)
        #expect(params.includeSourceReferences == true)
        #expect(params.includeLearnMoreTerms == true)
        #expect(params.maxLearnMoreTerms == 5)
        #expect(!params.depthInstruction.isEmpty)
    }

    // MARK: - Progressive Scaling

    @Test("Parameters scale progressively with depth")
    func progressiveScaling() {
        let brief = adjuster.parameters(for: .brief)
        let standard = adjuster.parameters(for: .standard)
        let deep = adjuster.parameters(for: .deep)

        // Word ranges increase with depth
        #expect(brief.summaryWordRange.upperBound < standard.summaryWordRange.lowerBound)
        #expect(standard.summaryWordRange.upperBound == deep.summaryWordRange.lowerBound)

        // Insights increase with depth
        #expect(brief.maxKeyInsights < standard.maxKeyInsights)
        #expect(standard.maxKeyInsights < deep.maxKeyInsights)

        // Takeaways increase with depth
        #expect(brief.maxTakeaways < standard.maxTakeaways)
        #expect(standard.maxTakeaways < deep.maxTakeaways)
    }
}
