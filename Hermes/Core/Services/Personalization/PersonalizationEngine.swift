//
//  PersonalizationEngine.swift
//  Hermes
//
//  Created for Phase 16: Personalization & Data Engine.
//
//  Core orchestrator for the personalization system. Runs daily
//  recalculation of affinities across all consolidation tiers,
//  persists results to SwiftData, and exposes async APIs for
//  querying current personalization state.
//

import Foundation
import SwiftData
import os.log

// MARK: - Personalization Engine

/// Orchestrates the personalization system: signal consolidation,
/// affinity calculation, pattern analysis, and data persistence.
///
/// The engine runs a daily recalculation that:
/// 1. Consolidates signals across 7/30/90-day windows
/// 2. Merges tier-weighted scores into final affinities
/// 3. Persists computed `Affinity` records to SwiftData
/// 4. Analyzes time and depth engagement patterns
///
/// ## Usage
///
/// ```swift
/// // On app launch
/// await PersonalizationEngine.shared
///     .runRecalculationIfNeeded(modelContext: context)
///
/// // Query current affinities
/// let affinities = PersonalizationEngine.shared
///     .currentAffinities(modelContext: context)
/// ```
///
/// - SeeAlso: `SignalConsolidationService` for signal aggregation
/// - SeeAlso: `AffinityCalculator` for score computation
/// - SeeAlso: `ContentRanker` for ranking integration
@MainActor
final class PersonalizationEngine {

    // MARK: - Shared Instance

    static let shared = PersonalizationEngine()

    // MARK: - Dependencies

    private let consolidationService = SignalConsolidationService.shared
    private let calculator = AffinityCalculator()
    private let timeAnalyzer = TimePatternAnalyzer.shared
    private let depthAnalyzer = DepthPatternAnalyzer.shared

    // MARK: - State

    /// Whether a recalculation is currently in progress.
    private(set) var isRecalculating = false

    /// Timestamp of the last successful recalculation.
    private(set) var lastRecalculationDate: Date? {
        get { UserDefaults.standard.object(forKey: lastRecalcKey) as? Date }
        set { UserDefaults.standard.set(newValue, forKey: lastRecalcKey) }
    }

    private let lastRecalcKey = "hermes.personalization.lastRecalculation"

    /// Minimum interval between recalculations (12 hours).
    /// Prevents excessive recalculation on repeated app launches.
    private let minimumRecalculationInterval: TimeInterval = 12 * 60 * 60

    // MARK: - Initialization

    private init() {}

    // MARK: - Recalculation

    /// Runs the full recalculation pipeline if enough time has
    /// elapsed since the last run.
    ///
    /// Safe to call on every app launch — the minimum interval
    /// guard prevents unnecessary work.
    ///
    /// - Parameter modelContext: SwiftData context for data access.
    func runRecalculationIfNeeded(modelContext: ModelContext) async {
        guard shouldRecalculate() else {
            Logger.personalization.debug("Skipping recalculation — last run was recent")
            return
        }

        await runRecalculation(modelContext: modelContext)
    }

    /// Forces a full recalculation regardless of timing.
    ///
    /// Used by background task scheduler and manual refresh triggers.
    ///
    /// - Parameter modelContext: SwiftData context for data access.
    func runRecalculation(modelContext: ModelContext) async {
        guard !isRecalculating else {
            Logger.personalization.debug("Recalculation already in progress")
            return
        }

        isRecalculating = true
        defer { isRecalculating = false }

        Logger.personalization.info("Starting personalization recalculation")
        let startTime = CFAbsoluteTimeGetCurrent()

        // Phase 1: Consolidate signals across all tiers
        var tieredSourceResults: [ConsolidationTier: [AffinityResult]] = [:]
        var tieredTopicResults: [ConsolidationTier: [AffinityResult]] = [:]

        for tier in ConsolidationTier.allCases {
            let (sources, topics) = consolidationService.consolidate(
                tier: tier,
                modelContext: modelContext
            )
            tieredSourceResults[tier] = sources
            tieredTopicResults[tier] = topics
        }

        // Phase 2: Merge tiers into final scores
        let mergedSources = calculator.mergeTiers(tieredSourceResults)
        let mergedTopics = calculator.mergeTiers(tieredTopicResults)

        // Phase 3: Persist to SwiftData
        persistAffinities(
            sources: mergedSources,
            topics: mergedTopics,
            modelContext: modelContext
        )

        // Phase 4: Update legacy TopicAffinity records for backward compatibility
        updateLegacyAffinities(
            from: mergedTopics,
            modelContext: modelContext
        )

        // Phase 5: Analyze time patterns
        analyzeAndPersistTimePatterns(modelContext: modelContext)

        // Phase 6: Analyze depth patterns
        analyzeAndPersistDepthPatterns(modelContext: modelContext)

        // Mark completion
        lastRecalculationDate = .now

        let elapsed = CFAbsoluteTimeGetCurrent() - startTime
        Logger.personalization.info(
            "Recalculation complete: \(mergedSources.count) source + \(mergedTopics.count) topic affinities in \(String(format: "%.2f", elapsed))s"
        )
    }

    // MARK: - Query APIs

    /// Returns all current affinities from the database.
    ///
    /// - Parameter modelContext: SwiftData context for querying.
    /// - Returns: Array of all stored `Affinity` records.
    func currentAffinities(modelContext: ModelContext) -> [Affinity] {
        let descriptor = FetchDescriptor<Affinity>(
            sortBy: [SortDescriptor(\.score, order: .reverse)]
        )

        do {
            return try modelContext.fetch(descriptor)
        } catch {
            Logger.personalization.error("Failed to fetch affinities: \(error.localizedDescription)")
            return []
        }
    }

    /// Returns source affinities sorted by score (descending).
    func sourceAffinities(modelContext: ModelContext) -> [Affinity] {
        let category = AffinityCategory.source.rawValue
        let predicate = #Predicate<Affinity> { $0.categoryRaw == category }
        var descriptor = FetchDescriptor<Affinity>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.score, order: .reverse)]
        )
        descriptor.fetchLimit = 50

        do {
            return try modelContext.fetch(descriptor)
        } catch {
            Logger.personalization.error("Failed to fetch source affinities: \(error.localizedDescription)")
            return []
        }
    }

    /// Returns topic affinities sorted by score (descending).
    func topicAffinities(modelContext: ModelContext) -> [Affinity] {
        let category = AffinityCategory.topic.rawValue
        let predicate = #Predicate<Affinity> { $0.categoryRaw == category }
        var descriptor = FetchDescriptor<Affinity>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.score, order: .reverse)]
        )
        descriptor.fetchLimit = 50

        do {
            return try modelContext.fetch(descriptor)
        } catch {
            Logger.personalization.error("Failed to fetch topic affinities: \(error.localizedDescription)")
            return []
        }
    }

    /// Builds a lightweight snapshot of the user's current behavioral profile.
    ///
    /// Snapshot is a value type safe to pass across service boundaries.
    /// Returns `.empty` if no personalization data exists yet.
    func currentSnapshot(modelContext: ModelContext) -> UserBehaviorSnapshot {
        let sources: [AffinitySnapshot] = Array(sourceAffinities(modelContext: modelContext).prefix(20).map {
            AffinitySnapshot(key: $0.key, score: $0.score, signalCount: $0.signalCount)
        })
        let topics: [AffinitySnapshot] = Array(topicAffinities(modelContext: modelContext).prefix(20).map {
            AffinitySnapshot(key: $0.key, score: $0.score, signalCount: $0.signalCount)
        })

        let timePattern = fetchLatestTimePattern(modelContext: modelContext)
        let depthPattern = fetchLatestDepthPattern(modelContext: modelContext)

        let preferredDepth: DepthLevel? = depthPattern.map { $0.preferredDepth }

        let depthDist: DepthDistribution? = depthPattern.map { pattern in
            DepthDistribution(
                briefFraction: pattern.briefFraction,
                standardFraction: pattern.standardFraction,
                deepFraction: pattern.deepFraction
            )
        }

        return UserBehaviorSnapshot(
            sourceAffinities: sources,
            topicAffinities: topics,
            peakHour: timePattern?.peakHour,
            peakDayOfWeek: timePattern?.peakDayOfWeek,
            averageSessionDuration: timePattern?.averageSessionDuration,
            preferredDepth: preferredDepth,
            depthDistribution: depthDist,
            snapshotDate: .now
        )
    }

    // MARK: - Timing Guard

    /// Checks whether enough time has elapsed since the last recalculation.
    private func shouldRecalculate() -> Bool {
        guard let lastDate = lastRecalculationDate else {
            return true // Never run before
        }
        return Date.now.timeIntervalSince(lastDate) >= minimumRecalculationInterval
    }

    // MARK: - Pattern Analysis

    /// Runs time pattern analysis and persists the best result.
    private func analyzeAndPersistTimePatterns(modelContext: ModelContext) {
        // Analyze for the recent tier (most useful)
        guard let pattern = timeAnalyzer.analyze(tier: .recent, modelContext: modelContext) else {
            Logger.personalization.debug("No time pattern computed — insufficient data")
            return
        }

        // Replace existing time patterns
        do {
            try modelContext.delete(model: TimePatternData.self)
        } catch {
            Logger.personalization.error("Failed to clear time patterns: \(error.localizedDescription)")
        }

        modelContext.insert(pattern)
        Logger.personalization.debug("Persisted time pattern: peak hour=\(pattern.peakHour), sessions=\(pattern.sessionCount)")
    }

    /// Runs depth pattern analysis and persists the best result.
    private func analyzeAndPersistDepthPatterns(modelContext: ModelContext) {
        guard let pattern = depthAnalyzer.analyze(tier: .recent, modelContext: modelContext) else {
            Logger.personalization.debug("No depth pattern computed — insufficient data")
            return
        }

        do {
            try modelContext.delete(model: DepthPatternData.self)
        } catch {
            Logger.personalization.error("Failed to clear depth patterns: \(error.localizedDescription)")
        }

        modelContext.insert(pattern)
        Logger.personalization.debug("Persisted depth pattern: preferred=\(pattern.preferredDepth.rawValue), interactions=\(pattern.interactionCount)")
    }

    // MARK: - Pattern Fetching

    /// Fetches the most recent time pattern.
    private func fetchLatestTimePattern(modelContext: ModelContext) -> TimePatternData? {
        var descriptor = FetchDescriptor<TimePatternData>(
            sortBy: [SortDescriptor(\.lastCalculatedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1

        return try? modelContext.fetch(descriptor).first
    }

    /// Fetches the most recent depth pattern.
    private func fetchLatestDepthPattern(modelContext: ModelContext) -> DepthPatternData? {
        var descriptor = FetchDescriptor<DepthPatternData>(
            sortBy: [SortDescriptor(\.lastCalculatedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1

        return try? modelContext.fetch(descriptor).first
    }

    // MARK: - Persistence

    /// Persists computed affinity results to SwiftData.
    ///
    /// Uses a replace-all strategy: deletes existing affinities
    /// and inserts fresh ones. This is simpler than upsert and
    /// ensures consistency.
    private func persistAffinities(
        sources: [AffinityResult],
        topics: [AffinityResult],
        modelContext: ModelContext
    ) {
        // Delete existing affinities
        do {
            try modelContext.delete(model: Affinity.self)
        } catch {
            Logger.personalization.error("Failed to clear existing affinities: \(error.localizedDescription)")
        }

        // Insert new source affinities
        for result in sources {
            let affinity = Affinity(
                category: .source,
                key: result.key,
                tier: .recent, // Merged tier — stored as recent for simplicity
                score: result.score,
                signalCount: result.signalCount
            )
            modelContext.insert(affinity)
        }

        // Insert new topic affinities
        for result in topics {
            let affinity = Affinity(
                category: .topic,
                key: result.key,
                tier: .recent,
                score: result.score,
                signalCount: result.signalCount
            )
            modelContext.insert(affinity)
        }

        // Save
        do {
            try modelContext.save()
        } catch {
            Logger.personalization.error("Failed to save affinities: \(error.localizedDescription)")
        }
    }

    // MARK: - Legacy Compatibility

    /// Updates existing `TopicAffinity` records from new computation.
    ///
    /// The `TopicAffinity` model (Phase 3) is already used by
    /// `ContentRanker`. This keeps it in sync until the ranker
    /// is fully migrated to `Affinity`.
    private func updateLegacyAffinities(
        from results: [AffinityResult],
        modelContext: ModelContext
    ) {
        // Fetch existing legacy affinities
        let descriptor = FetchDescriptor<TopicAffinity>()
        let existing: [TopicAffinity]
        do {
            existing = try modelContext.fetch(descriptor)
        } catch {
            Logger.personalization.error("Failed to fetch legacy affinities: \(error.localizedDescription)")
            return
        }

        let existingMap = Dictionary(uniqueKeysWithValues: existing.map { ($0.topic, $0) })

        for result in results {
            if let legacy = existingMap[result.key] {
                // Update existing
                legacy.weight = result.score
                legacy.signalCount = result.signalCount
                legacy.lastUpdatedAt = .now
            } else {
                // Create new
                let legacy = TopicAffinity(topic: result.key, weight: result.score)
                legacy.signalCount = result.signalCount
                modelContext.insert(legacy)
            }
        }

        do {
            try modelContext.save()
        } catch {
            Logger.personalization.error("Failed to save legacy affinities: \(error.localizedDescription)")
        }
    }
}
