//
//  OfflineContentManager.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import Foundation
import SwiftData
import os.log

// MARK: - Offline Content Manager

/// Manages cached content availability for offline reading.
///
/// Pre-caches recent articles' full content for offline access,
/// tracks which items are available offline, and manages cache
/// size within configurable limits.
///
/// - SeeAlso: `CacheManager` for cache eviction policies
/// - SeeAlso: `AppConstants.OfflineQueue.offlineCacheSizeMB` for size limit
actor OfflineContentManager {

    // MARK: Shared Instance

    @MainActor static let shared = OfflineContentManager(container: PersistenceController.shared.requireContainer)

    // MARK: Dependencies

    private let container: ModelContainer

    // MARK: Initialization

    /// Testing initializer with injectable container.
    init(container: ModelContainer) {
        self.container = container
    }

    // MARK: - Pre-caching

    /// Pre-caches recent articles for offline reading.
    ///
    /// Fetches the most recent content items that have full content
    /// and marks them with a cache timestamp. Only items within
    /// the cache size limit are retained.
    ///
    /// - Parameter limit: Maximum number of articles to pre-cache.
    func preCacheRecentArticles(limit: Int = 50) async {
        let context = ModelContext(container)

        do {
            // Fetch recent items that have full content
            var descriptor = FetchDescriptor<ContentItem>(
                predicate: #Predicate { $0.rawContent != nil },
                sortBy: [SortDescriptor(\.publishedAt, order: .reverse)]
            )
            descriptor.fetchLimit = limit

            let items = try context.fetch(descriptor)

            for item in items {
                if item.cacheTimestamp == nil {
                    item.cacheTimestamp = .now
                }
            }

            try context.save()
            Logger.sync.info("Pre-cached \(items.count) articles for offline reading")
        } catch {
            Logger.sync.error("Pre-cache failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Availability

    /// Checks whether a content item is available for offline reading.
    ///
    /// An item is available offline if it has full content and
    /// a cache timestamp.
    ///
    /// - Parameter itemId: The content item's UUID.
    /// - Returns: `true` if the item is available offline.
    func isAvailableOffline(itemId: UUID) -> Bool {
        let context = ModelContext(container)

        let descriptor = FetchDescriptor<ContentItem>(
            predicate: #Predicate { $0.id == itemId && $0.rawContent != nil && $0.cacheTimestamp != nil }
        )

        return (try? context.fetchCount(descriptor)) ?? 0 > 0
    }

    /// Returns the count of items available for offline reading.
    func offlineArticleCount() -> Int {
        let context = ModelContext(container)

        let descriptor = FetchDescriptor<ContentItem>(
            predicate: #Predicate { $0.rawContent != nil && $0.cacheTimestamp != nil }
        )

        return (try? context.fetchCount(descriptor)) ?? 0
    }

    // MARK: - Cache Size

    /// Estimates the current offline cache size in bytes.
    ///
    /// Calculates an approximate size based on content string
    /// lengths. This is an estimation since SwiftData doesn't
    /// expose exact on-disk sizes.
    ///
    /// - Returns: Estimated cache size in bytes.
    func estimatedCacheSize() -> Int64 {
        let context = ModelContext(container)

        do {
            let descriptor = FetchDescriptor<ContentItem>(
                predicate: #Predicate { $0.cacheTimestamp != nil }
            )
            let cachedItems = try context.fetch(descriptor)

            var totalBytes: Int64 = 0
            for item in cachedItems {
                // Estimate: title + excerpt + content + metadata overhead
                totalBytes += Int64(item.title.utf8.count)
                totalBytes += Int64(item.rawExcerpt.utf8.count)
                totalBytes += Int64(item.rawContent?.utf8.count ?? 0)
                totalBytes += 512 // Metadata overhead estimate
            }

            return totalBytes
        } catch {
            Logger.sync.error("Cache size estimation failed: \(error.localizedDescription)")
            return 0
        }
    }

    /// Returns a formatted string of the cache size.
    func formattedCacheSize() -> String {
        let bytes = estimatedCacheSize()
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }

    // MARK: - Cache Management

    /// Clears all offline cached content timestamps.
    ///
    /// Does not delete the content itself — only removes the
    /// cache timestamp, so items won't be considered cached.
    func clearCache() async {
        let context = ModelContext(container)

        do {
            let descriptor = FetchDescriptor<ContentItem>(
                predicate: #Predicate { $0.cacheTimestamp != nil }
            )
            let cachedItems = try context.fetch(descriptor)

            for item in cachedItems {
                item.cacheTimestamp = nil
            }

            try context.save()
            Logger.sync.info("Cleared offline cache (\(cachedItems.count) items)")
        } catch {
            Logger.sync.error("Cache clear failed: \(error.localizedDescription)")
        }
    }

    /// Evicts oldest cached content to stay within the size limit.
    ///
    /// Called periodically to prevent unbounded cache growth.
    func enforceStorageLimit() async {
        let maxBytes = Int64(AppConstants.OfflineQueue.offlineCacheSizeMB) * 1024 * 1024
        let currentSize = estimatedCacheSize()

        guard currentSize > maxBytes else { return }

        let context = ModelContext(container)

        do {
            // Fetch cached items, oldest first
            let descriptor = FetchDescriptor<ContentItem>(
                predicate: #Predicate { $0.cacheTimestamp != nil },
                sortBy: [SortDescriptor(\.cacheTimestamp, order: .forward)]
            )
            let cachedItems = try context.fetch(descriptor)

            var freedBytes: Int64 = 0
            let targetFreed = currentSize - maxBytes

            for item in cachedItems {
                guard freedBytes < targetFreed else { break }

                let itemSize = Int64(item.title.utf8.count)
                    + Int64(item.rawExcerpt.utf8.count)
                    + Int64(item.rawContent?.utf8.count ?? 0)
                    + 512

                item.cacheTimestamp = nil
                freedBytes += itemSize
            }

            try context.save()
            Logger.sync.info("Evicted \(freedBytes) bytes from offline cache")
        } catch {
            Logger.sync.error("Storage limit enforcement failed: \(error.localizedDescription)")
        }
    }
}
