//
//  OfflineActionQueue.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import Foundation
import SwiftData
import os.log

// MARK: - Offline Action Queue

/// Thread-safe queue manager for offline actions.
///
/// Acts as the primary interface for enqueueing actions when offline
/// and dequeueing them for processing during sync. Enforces queue
/// size limits, deduplication, and priority ordering.
///
/// Usage:
/// ```swift
/// // Enqueue while offline
/// let payload = try OfflineActionSerializer.contentItemPayload(id: itemId)
/// let action = OfflineAction(actionType: .saveArticle, payload: payload, priority: .high)
/// await OfflineActionQueue.shared.enqueue(action)
///
/// // Dequeue for processing
/// let batch = await OfflineActionQueue.shared.dequeueBatch(limit: 10)
/// ```
///
/// - SeeAlso: `OfflineActionStore` for persistence
/// - SeeAlso: `ActionSyncProcessor` for queue processing
actor OfflineActionQueue {

    // MARK: Shared Instance

    @MainActor static let shared = OfflineActionQueue(store: OfflineActionStore.shared)

    // MARK: Dependencies

    private let store: OfflineActionStore

    // MARK: Initialization

    /// Testing initializer with injectable store.
    init(store: OfflineActionStore) {
        self.store = store
    }

    // MARK: - Enqueue

    /// Adds an action to the offline queue.
    ///
    /// Checks for duplicates, enforces the maximum queue size by
    /// pruning the oldest low-priority actions, and persists the
    /// action to SwiftData.
    ///
    /// - Parameter action: The action to enqueue.
    /// - Returns: `true` if the action was successfully queued.
    @discardableResult
    func enqueue(_ action: OfflineAction) async -> Bool {
        do {
            // Dedup check
            if try await store.exists(id: action.id) {
                Logger.sync.debug("Duplicate action skipped: \(action.id)")
                return false
            }

            // Enforce queue size limit
            try await enforceQueueLimit()

            // Persist
            try await store.save(action)
            Logger.sync.info("Enqueued offline action: \(action.actionTypeRaw) [\(action.id)]")
            return true
        } catch {
            Logger.sync.error("Failed to enqueue action: \(error.localizedDescription)")
            return false
        }
    }

    // MARK: - Dequeue

    /// Returns the next pending action without removing it.
    ///
    /// - Returns: The highest-priority pending action, or `nil` if empty.
    func dequeueNext() async -> OfflineAction? {
        do {
            let actions = try await store.fetchPending(limit: 1)
            return actions.first
        } catch {
            Logger.sync.error("Failed to dequeue next action: \(error.localizedDescription)")
            return nil
        }
    }

    /// Returns a batch of pending actions for processing.
    ///
    /// - Parameter limit: Maximum number of actions to return.
    /// - Returns: Actions in priority order.
    func dequeueBatch(limit: Int = 20) async -> [OfflineAction] {
        do {
            return try await store.fetchPending(limit: limit)
        } catch {
            Logger.sync.error("Failed to dequeue batch: \(error.localizedDescription)")
            return []
        }
    }

    // MARK: - Status Updates

    /// Marks an action as successfully completed and removes it.
    ///
    /// - Parameter id: The action's UUID.
    func markCompleted(id: UUID) async {
        do {
            try await store.delete(id: id)
            Logger.sync.debug("Completed and removed action: \(id)")
        } catch {
            Logger.sync.error("Failed to mark action completed: \(error.localizedDescription)")
        }
    }

    /// Marks an action as failed, incrementing its retry count.
    ///
    /// If the retry count exceeds the maximum, the action is
    /// permanently marked as failed.
    ///
    /// - Parameter id: The action's UUID.
    func markFailed(id: UUID) async {
        do {
            let retryCount = try await store.incrementRetry(id: id)
            if retryCount >= AppConstants.OfflineQueue.maxRetryAttempts {
                Logger.sync.warning("Action exhausted retries: \(id)")
            } else {
                Logger.sync.debug("Action retry \(retryCount): \(id)")
            }
        } catch {
            Logger.sync.error("Failed to mark action failed: \(error.localizedDescription)")
        }
    }

    /// Marks an action as stale (awaiting user confirmation).
    ///
    /// - Parameter id: The action's UUID.
    func markStale(id: UUID) async {
        do {
            try await store.updateStatus(id: id, status: .stale)
            Logger.sync.info("Marked action as stale: \(id)")
        } catch {
            Logger.sync.error("Failed to mark action stale: \(error.localizedDescription)")
        }
    }

    // MARK: - Query

    /// Returns the number of pending actions.
    var pendingCount: Int {
        get async {
            (try? await store.pendingCount()) ?? 0
        }
    }

    /// Returns the total number of actions (all statuses).
    var totalCount: Int {
        get async {
            (try? await store.count()) ?? 0
        }
    }

    /// Returns all actions for display in the queue status view.
    func allActions() async -> [OfflineAction] {
        (try? await store.fetchAll()) ?? []
    }

    /// Clears all actions from the queue.
    func clearAll() async {
        do {
            try await store.deleteAll()
            Logger.sync.info("Queue cleared")
        } catch {
            Logger.sync.error("Failed to clear queue: \(error.localizedDescription)")
        }
    }

    // MARK: - Private

    /// Enforces the maximum queue size by removing oldest low-priority actions.
    private func enforceQueueLimit() async throws {
        let currentCount = try await store.count()
        guard currentCount >= AppConstants.OfflineQueue.maxQueueSize else { return }

        // Fetch all, remove oldest low-priority items
        let all = try await store.fetchAll()
        let excess = currentCount - AppConstants.OfflineQueue.maxQueueSize + 1

        // Sort by priority descending (low priority first) then oldest first
        let candidates = all.sorted { a, b in
            if a.priorityRaw != b.priorityRaw {
                return a.priorityRaw > b.priorityRaw // Low priority first
            }
            return a.createdAt < b.createdAt // Oldest first
        }

        for i in 0..<min(excess, candidates.count) {
            try await store.delete(id: candidates[i].id)
            Logger.sync.debug("Pruned action to enforce queue limit: \(candidates[i].id)")
        }
    }
}
