//
//  CacheManager.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation
import SwiftData
import os.log

// MARK: - Cache Manager

/// Actor-isolated cache eviction and maintenance service.
///
/// Implements the multi-layer cache invalidation policies
/// defined in the Technical Architecture:
///
/// | Content Type     | Invalidation Trigger              |
/// |-----------------|-----------------------------------|
/// | Content items    | 30-day age OR LRU eviction        |
/// | Enrichment data  | Parent content evicted            |
/// | Market data      | Hourly refresh                    |
/// | Morning briefing | Keep N most recent                |
/// | Reports          | Never auto-evicted (user-managed) |
///
/// Called periodically from the background task system
/// (`AppConstants.BackgroundTask.cacheMaintenance`).
///
/// - SeeAlso: `AppConstants.Cache` for retention policies
/// - SeeAlso: Technical Architecture Document §9
actor CacheManager {

    // MARK: Shared Instance

    static let shared = CacheManager()

    // MARK: Configuration

    /// Time-to-live for enrichment cache in seconds, derived from
    /// `AppConstants.Cache.enrichmentRetentionDays`.
    private let enrichmentCacheTTL: TimeInterval = TimeInterval(
        AppConstants.Cache.enrichmentRetentionDays * 86400
    )

    // MARK: Initialization

    private init() {}

    // MARK: Full Maintenance Pass

    /// Runs all eviction policies.
    ///
    /// Called from the cache maintenance background task.
    /// Safe to call multiple times — idempotent.
    ///
    /// - Parameter modelContext: A background model context to use for deletions.
    func performMaintenance(modelContext: ModelContext) async {
        Logger.persistence.info("Cache maintenance started")

        let expiredContent = await evictExpiredContent(modelContext: modelContext)
        let expiredEnrichments = await evictOrphanedEnrichments(modelContext: modelContext)
        let trimmedMarket = await trimStaleMarketData(modelContext: modelContext)
        let expiredSignals = await evictExpiredSignals(modelContext: modelContext)
        let sizeEvicted = await enforceMaxSize(modelContext: modelContext)

        do {
            try modelContext.save()
            Logger.persistence.info(
                "Cache maintenance complete: \(expiredContent) content, \(expiredEnrichments) enrichments, \(trimmedMarket) market, \(expiredSignals) signals, \(sizeEvicted) size-cap items removed"
            )
        } catch {
            Logger.persistence.error("Cache maintenance save failed: \(error.localizedDescription)")
        }
    }

    // MARK: Content Eviction

    /// Removes content items older than the retention period
    /// that are not saved by the user.
    ///
    /// - Returns: Number of items evicted.
    @discardableResult
    private func evictExpiredContent(modelContext: ModelContext) async -> Int {
        guard let cutoffDate = Calendar.current.date(
            byAdding: .day,
            value: -AppConstants.Cache.contentRetentionDays,
            to: .now
        ) else {
            Logger.persistence.error("Failed to compute content cache cutoff date")
            return 0
        }

        let predicate = #Predicate<ContentItem> { item in
            item.ingestedAt < cutoffDate && !item.isSaved
        }

        do {
            let descriptor = FetchDescriptor<ContentItem>(predicate: predicate)
            let expiredItems = try modelContext.fetch(descriptor)

            for item in expiredItems {
                modelContext.delete(item)
            }

            return expiredItems.count
        } catch {
            Logger.persistence.error("Content eviction query failed: \(error.localizedDescription)")
            return 0
        }
    }

    // MARK: Enrichment Eviction

    /// Removes orphaned enrichment data (no parent content item).
    ///
    /// - Returns: Number of enrichments evicted.
    @discardableResult
    private func evictOrphanedEnrichments(modelContext: ModelContext) async -> Int {
        let predicate = #Predicate<EnrichmentData> { enrichment in
            enrichment.contentItem == nil
        }

        do {
            let descriptor = FetchDescriptor<EnrichmentData>(predicate: predicate)
            let orphans = try modelContext.fetch(descriptor)

            for orphan in orphans {
                modelContext.delete(orphan)
            }

            return orphans.count
        } catch {
            Logger.persistence.error("Enrichment eviction query failed: \(error.localizedDescription)")
            return 0
        }
    }

    // MARK: Market Data Trimming

    /// Removes stale market data entries that haven't been updated
    /// and are not in the user's watch list.
    ///
    /// - Returns: Number of entries trimmed.
    @discardableResult
    private func trimStaleMarketData(modelContext: ModelContext) async -> Int {
        let cutoffDate = Date.now.addingTimeInterval(
            -AppConstants.Cache.marketDataRefreshSeconds * 24 // Keep 24 refresh cycles
        )

        let predicate = #Predicate<MarketData> { data in
            data.lastUpdated < cutoffDate && !data.isWatched
        }

        do {
            let descriptor = FetchDescriptor<MarketData>(predicate: predicate)
            let staleEntries = try modelContext.fetch(descriptor)

            for entry in staleEntries {
                modelContext.delete(entry)
            }

            return staleEntries.count
        } catch {
            Logger.persistence.error("Market data trim query failed: \(error.localizedDescription)")
            return 0
        }
    }

    // MARK: Signal Eviction

    /// Removes interaction signals older than the retention period.
    ///
    /// Signals older than `AppConstants.Cache.signalRetentionDays` (90 days)
    /// are deleted to prevent unbounded growth. Consolidated affinity data
    /// persists independently, so historical learning is preserved.
    ///
    /// - Returns: Number of signals evicted.
    @discardableResult
    private func evictExpiredSignals(modelContext: ModelContext) async -> Int {
        guard let cutoffDate = Calendar.current.date(
            byAdding: .day,
            value: -AppConstants.Cache.signalRetentionDays,
            to: .now
        ) else {
            Logger.persistence.error("Failed to compute signal cache cutoff date")
            return 0
        }

        let predicate = #Predicate<InteractionSignal> { signal in
            signal.timestamp < cutoffDate
        }

        do {
            let descriptor = FetchDescriptor<InteractionSignal>(predicate: predicate)
            let expiredSignals = try modelContext.fetch(descriptor)

            for signal in expiredSignals {
                modelContext.delete(signal)
            }

            return expiredSignals.count
        } catch {
            Logger.persistence.error("Signal eviction query failed: \(error.localizedDescription)")
            return 0
        }
    }

    // MARK: Max Size Enforcement

    /// Enforces the maximum cache size as a safety net.
    ///
    /// Loops in batches of 100, deleting the oldest non-saved content items
    /// and re-measuring actual cache size after each batch until the cache
    /// is under the limit. A safety cap of 50 iterations prevents infinite
    /// loops if size estimation is broken.
    ///
    /// - Returns: Number of items evicted to meet the size cap.
    @discardableResult
    private func enforceMaxSize(modelContext: ModelContext) async -> Int {
        let maxSize = Int64(AppConstants.Cache.maxSizeBytes)
        let maxIterations = 50
        var totalEvicted = 0

        for iteration in 0..<maxIterations {
            let currentSize = await estimatedCacheSizeBytes(modelContext: modelContext)
            guard currentSize > maxSize else { break }

            if iteration == 0 {
                Logger.persistence.warning(
                    "Cache size \(currentSize) exceeds max \(maxSize). Evicting oldest content."
                )
            }

            // Fetch oldest non-saved content, ordered by ingest date
            var descriptor = FetchDescriptor<ContentItem>(
                predicate: #Predicate<ContentItem> { item in !item.isSaved },
                sortBy: [SortDescriptor(\.ingestedAt, order: .forward)]
            )
            descriptor.fetchLimit = 100

            guard let oldestItems = try? modelContext.fetch(descriptor),
                  !oldestItems.isEmpty else {
                // No more deletable items — all remaining items are saved
                Logger.persistence.info("No more evictable items — all remaining content is saved by user")
                break
            }

            for item in oldestItems {
                modelContext.delete(item)
                totalEvicted += 1
            }

            // Commit deletions so file size measurement reflects changes
            try? modelContext.save()
        }

        if totalEvicted > 0 {
            Logger.persistence.info("Max size enforcement evicted \(totalEvicted) items")
        }

        return totalEvicted
    }

    // MARK: Cache Size Estimation

    /// Estimates the current cache size by counting stored entities.
    ///
    /// Returns an approximate entity count rather than byte size,
    /// since SwiftData doesn't expose file-level size easily.
    ///
    /// - Parameter modelContext: The model context to query.
    /// - Returns: Total entity count across all cached types.
    func estimatedEntityCount(modelContext: ModelContext) async -> Int {
        do {
            let content = try modelContext.fetchCount(FetchDescriptor<ContentItem>())
            let enrichment = try modelContext.fetchCount(FetchDescriptor<EnrichmentData>())
            let market = try modelContext.fetchCount(FetchDescriptor<MarketData>())
            let signals = try modelContext.fetchCount(FetchDescriptor<InteractionSignal>())
            return content + enrichment + market + signals
        } catch {
            Logger.persistence.error("Entity count estimation failed: \(error.localizedDescription)")
            return 0
        }
    }

    // MARK: Cache Size Estimation (Bytes)

    /// Calculates the actual cache size by measuring SQLite database files on disk.
    ///
    /// Sums the base `.store`, `-wal`, and `-shm` file sizes to produce an accurate
    /// byte-level measurement for display in cache management settings.
    ///
    /// Falls back to entity-count heuristic if file access fails.
    ///
    /// - Parameter modelContext: The model context (used for fallback estimation).
    /// - Returns: Total cache size in bytes.
    func estimatedCacheSizeBytes(modelContext: ModelContext) async -> Int64 {
        let fm = FileManager.default
        let storeURL = Self.resolveStoreURL()

        guard let storeURL else {
            // Fallback: estimate from entity count
            let entityCount = await estimatedEntityCount(modelContext: modelContext)
            return Int64(entityCount) * 2048
        }

        var totalSize: Int64 = 0
        let suffixes = ["", "-wal", "-shm"]

        for suffix in suffixes {
            let fileURL = suffix.isEmpty ? storeURL : URL(fileURLWithPath: storeURL.path + suffix)
            if let attrs = try? fm.attributesOfItem(atPath: fileURL.path),
               let size = attrs[.size] as? Int64 {
                totalSize += size
            }
        }

        // If file measurement returned zero (files don't exist yet), fall back
        if totalSize == 0 {
            let entityCount = await estimatedEntityCount(modelContext: modelContext)
            return Int64(entityCount) * 2048
        }

        return totalSize
    }

    /// Resolves the store URL by checking the app group container first,
    /// then falling back to Application Support.
    private static func resolveStoreURL() -> URL? {
        if let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.theway.ink.Hermes"
        ) {
            let url = groupURL
                .appendingPathComponent("Library", isDirectory: true)
                .appendingPathComponent("Application Support", isDirectory: true)
                .appendingPathComponent("Hermes.store")
            if FileManager.default.fileExists(atPath: url.path) {
                return url
            }
        }

        if let appSupportURL = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first {
            let url = appSupportURL.appendingPathComponent("Hermes.store")
            if FileManager.default.fileExists(atPath: url.path) {
                return url
            }
        }

        return nil
    }

    // MARK: Enrichment Caching with TTL

    /// Checks if enrichment for a content item is cached and fresh (< 24 hours).
    ///
    /// Returns true if the item has associated enrichment data and that
    /// enrichment was created less than 24 hours ago.
    ///
    /// - Parameters:
    ///   - itemID: The UUID of the content item.
    ///   - context: The SwiftData model context.
    /// - Returns: True if enrichment exists and is fresh; false otherwise.
    func isEnrichmentCached(for itemID: UUID, in context: ModelContext) async -> Bool {
        do {
            let predicate = #Predicate<ContentItem> { $0.id == itemID }
            let descriptor = FetchDescriptor<ContentItem>(predicate: predicate)
            guard let item = try context.fetch(descriptor).first else { return false }

            // Check if enrichment exists and is less than 24 hours old
            if let enrichment = item.enrichment {
                let age = Date.now.timeIntervalSince(enrichment.generatedAt)
                return age < enrichmentCacheTTL
            }
            return false
        } catch {
            Logger.persistence.error("Enrichment cache check failed: \(error.localizedDescription)")
            return false
        }
    }

    /// Marks enrichment as pre-cached by updating its creation timestamp.
    ///
    /// Called after pre-enrichment completes to ensure the cache timestamp
    /// reflects when the enrichment was created, enabling TTL-based validation.
    ///
    /// - Parameters:
    ///   - itemID: The UUID of the content item.
    ///   - context: The SwiftData model context.
    func markEnrichmentCached(for itemID: UUID, in context: ModelContext) async {
        do {
            let predicate = #Predicate<ContentItem> { $0.id == itemID }
            let descriptor = FetchDescriptor<ContentItem>(predicate: predicate)
            guard let item = try context.fetch(descriptor).first,
                  let enrichment = item.enrichment else { return }

            // Update enrichment's creation timestamp to now
            enrichment.generatedAt = Date.now

            try context.save()
            Logger.persistence.debug("Enrichment marked as cached for: \(item.title)")
        } catch {
            Logger.persistence.error("Mark enrichment cached failed: \(error.localizedDescription)")
        }
    }
}
