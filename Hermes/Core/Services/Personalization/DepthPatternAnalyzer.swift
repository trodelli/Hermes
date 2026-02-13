//
//  DepthPatternAnalyzer.swift
//  Hermes
//
//  Created for Phase 16: Personalization & Data Engine.
//
//  Analyzes content enrichment data to compute depth engagement
//  patterns — how users distribute their reading across Brief,
//  Standard, and Deep content.
//

import Foundation
import SwiftData
import os.log

// MARK: - Depth Pattern Analyzer

/// Computes content depth engagement patterns from enrichment data.
///
/// Analyzes `EnrichmentData` records to determine what fraction
/// of enriched content is consumed at each depth level. Also tracks
/// depth preferences per content type when sufficient data exists.
///
/// - SeeAlso: `DepthPatternData` for the output model
/// - SeeAlso: `ContentEnricher` for depth selection integration
@MainActor
final class DepthPatternAnalyzer {

    // MARK: - Shared Instance

    static let shared = DepthPatternAnalyzer()

    // MARK: - Initialization

    private init() {}

    // MARK: - Analysis

    /// Analyzes enrichment data within a time window and produces a depth pattern.
    ///
    /// - Parameters:
    ///   - tier: The consolidation window to analyze.
    ///   - modelContext: SwiftData context for data queries.
    /// - Returns: The computed depth pattern, or nil if insufficient data.
    func analyze(
        tier: ConsolidationTier,
        modelContext: ModelContext
    ) -> DepthPatternData? {
        let windowStart = tier.windowStart
        let enrichments = fetchEnrichments(since: windowStart, modelContext: modelContext)

        guard enrichments.count >= 3 else {
            Logger.personalization.debug("Insufficient enrichments (\(enrichments.count)) for depth pattern in \(tier.rawValue)")
            return nil
        }

        // Count by depth level
        var briefCount = 0
        var standardCount = 0
        var deepCount = 0
        var depthByType: [String: [String: Int]] = [:]

        for enrichment in enrichments {
            switch enrichment.depthLevel {
            case .brief:
                briefCount += 1
            case .standard:
                standardCount += 1
            case .deep:
                deepCount += 1
            }

            // Track per content type if we can resolve it
            if let item = enrichment.contentItem {
                let typeKey = item.contentTypeRaw
                var typeCounts = depthByType[typeKey, default: ["brief": 0, "standard": 0, "deep": 0]]
                typeCounts[enrichment.depthLevel.rawValue, default: 0] += 1
                depthByType[typeKey] = typeCounts
            }
        }

        let total = Double(briefCount + standardCount + deepCount)

        let pattern = DepthPatternData(
            tier: tier,
            briefFraction: Double(briefCount) / total,
            standardFraction: Double(standardCount) / total,
            deepFraction: Double(deepCount) / total,
            interactionCount: Int(total)
        )

        // Compute per-type preferred depth
        var typePreferences: [String: String] = [:]
        for (typeKey, counts) in depthByType {
            let brief = counts["brief", default: 0]
            let standard = counts["standard", default: 0]
            let deep = counts["deep", default: 0]

            if deep >= standard && deep >= brief {
                typePreferences[typeKey] = ContentDepth.deep.rawValue
            } else if brief >= standard {
                typePreferences[typeKey] = ContentDepth.brief.rawValue
            } else {
                typePreferences[typeKey] = ContentDepth.standard.rawValue
            }
        }
        pattern.depthByContentType = typePreferences

        return pattern
    }

    // MARK: - Data Fetching

    /// Fetches enrichment data within the time window.
    private func fetchEnrichments(
        since windowStart: Date,
        modelContext: ModelContext
    ) -> [EnrichmentData] {
        let predicate = #Predicate<EnrichmentData> { enrichment in
            enrichment.generatedAt >= windowStart
        }

        let descriptor = FetchDescriptor<EnrichmentData>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.generatedAt, order: .reverse)]
        )

        do {
            return try modelContext.fetch(descriptor)
        } catch {
            Logger.personalization.error("DepthPatternAnalyzer fetch failed: \(error.localizedDescription)")
            return []
        }
    }
}
