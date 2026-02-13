//
//  SignalConsolidationService.swift
//  Hermes
//
//  Created for Phase 16: Personalization & Data Engine.
//
//  Queries InteractionSignal data from SwiftData within a time window,
//  resolves source names from ContentItem, and delegates computation
//  to AffinityCalculator.
//

import Foundation
import SwiftData
import os.log

// MARK: - Signal Consolidation Service

/// Consolidates raw interaction signals into affinity scores for a
/// given time window.
///
/// Acts as the bridge between SwiftData (signal/content storage) and
/// `AffinityCalculator` (pure computation). Responsible for:
/// 1. Querying signals within the consolidation window
/// 2. Resolving content item source names for source-affinity grouping
/// 3. Delegating to `AffinityCalculator` for score computation
///
/// - SeeAlso: `AffinityCalculator` for the scoring algorithm
/// - SeeAlso: `PersonalizationEngine` for orchestration
@MainActor
final class SignalConsolidationService {

    // MARK: - Shared Instance

    static let shared = SignalConsolidationService()

    // MARK: - Dependencies

    private let calculator = AffinityCalculator()

    // MARK: - Initialization

    private init() {}

    // MARK: - Consolidation

    /// Consolidates signals for a specific tier into affinity results.
    ///
    /// Queries all `InteractionSignal` records within the tier's date
    /// window, resolves source names from `ContentItem`, and computes
    /// both source and topic affinities.
    ///
    /// - Parameters:
    ///   - tier: The consolidation time window (7/30/90 days).
    ///   - modelContext: SwiftData context for querying signals and content.
    /// - Returns: Tuple of (source affinities, topic affinities).
    func consolidate(
        tier: ConsolidationTier,
        modelContext: ModelContext
    ) -> (source: [AffinityResult], topic: [AffinityResult]) {
        let windowStart = tier.windowStart

        // Fetch signals within the window
        let signals = fetchSignals(since: windowStart, modelContext: modelContext)

        guard !signals.isEmpty else {
            Logger.personalization.debug("No signals found for \(tier.rawValue) tier")
            return (source: [], topic: [])
        }

        Logger.personalization.debug("Consolidating \(signals.count) signals for \(tier.rawValue) tier")

        // Resolve source names for source-affinity calculation
        let sourceNames = resolveSourceNames(
            for: signals,
            modelContext: modelContext
        )

        // Compute affinities
        let sourceAffinities = calculator.computeSourceAffinities(
            from: signals,
            sourceNames: sourceNames
        )

        let topicAffinities = calculator.computeTopicAffinities(
            from: signals
        )

        return (source: sourceAffinities, topic: topicAffinities)
    }

    // MARK: - Signal Fetching

    /// Fetches all interaction signals since the given date.
    private func fetchSignals(
        since windowStart: Date,
        modelContext: ModelContext
    ) -> [InteractionSignal] {
        let predicate = #Predicate<InteractionSignal> { signal in
            signal.timestamp >= windowStart
        }

        let descriptor = FetchDescriptor<InteractionSignal>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        )

        do {
            return try modelContext.fetch(descriptor)
        } catch {
            Logger.personalization.error("Failed to fetch signals: \(error.localizedDescription)")
            return []
        }
    }

    // MARK: - Source Name Resolution

    /// Resolves content item IDs to source names for grouping.
    ///
    /// Fetches content items matching the signal IDs and builds
    /// a lookup dictionary. Missing items are silently skipped —
    /// the content may have been purged from cache.
    private func resolveSourceNames(
        for signals: [InteractionSignal],
        modelContext: ModelContext
    ) -> [UUID: String] {
        let contentIds = Set(signals.map(\.contentItemId))
        var sourceMap: [UUID: String] = [:]

        // Fetch content items in batches to avoid predicate limitations
        let descriptor = FetchDescriptor<ContentItem>()

        do {
            let allItems = try modelContext.fetch(descriptor)
            for item in allItems where contentIds.contains(item.id) {
                sourceMap[item.id] = item.sourceName
            }
        } catch {
            Logger.personalization.error("Failed to resolve source names: \(error.localizedDescription)")
        }

        return sourceMap
    }
}
