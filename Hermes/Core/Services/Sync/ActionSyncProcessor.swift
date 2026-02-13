//
//  ActionSyncProcessor.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import Foundation
import SwiftData
import os.log

// MARK: - Action Sync Processor

/// Processes queued offline actions with retry and backoff logic.
///
/// Fetches pending actions from the `OfflineActionQueue` in priority
/// order, executes each via `ActionExecutor`, and manages retry
/// state with exponential backoff. Stale actions (>24h) are flagged
/// for user confirmation rather than auto-processed.
///
/// Usage:
/// ```swift
/// let processor = ActionSyncProcessor()
/// await processor.processQueue(progress: syncProgress)
/// ```
///
/// - SeeAlso: `SyncManager` for the sync coordinator
/// - SeeAlso: `ActionExecutor` for action dispatch
/// - SeeAlso: `OfflineActionQueue` for queue management
@MainActor
final class ActionSyncProcessor {

    // MARK: Shared Instance

    static let shared = ActionSyncProcessor()

    // MARK: Dependencies

    private let queue: OfflineActionQueue
    private let executor: ActionExecutor

    // MARK: State

    /// Actions flagged as stale that need user confirmation.
    private(set) var staleActions: [OfflineAction] = []

    /// Whether processing has been cancelled.
    private var isCancelled = false

    // MARK: Initialization

    private init() {
        self.queue = .shared
        self.executor = .shared
    }

    /// Testing initializer with injectable dependencies.
    init(queue: OfflineActionQueue, executor: ActionExecutor) {
        self.queue = queue
        self.executor = executor
    }

    // MARK: - Processing

    /// Processes all pending actions in the queue.
    ///
    /// Actions are fetched in priority order. Each action is:
    /// 1. Checked for staleness (>24h → flagged, not processed)
    /// 2. Executed via `ActionExecutor`
    /// 3. On success: removed from queue
    /// 4. On failure: retried with exponential backoff
    ///
    /// - Parameter progress: Observable progress model for UI updates.
    func processQueue(progress: SyncProgress) async {
        isCancelled = false
        staleActions = []

        let pending = await queue.dequeueBatch(limit: AppConstants.OfflineQueue.maxQueueSize)

        guard !pending.isEmpty else {
            Logger.sync.info("No pending actions to process")
            return
        }

        Logger.sync.info("Processing \(pending.count) pending actions")
        progress.beginSync(total: pending.count)

        let modelContext = ModelContext(PersistenceController.shared.requireContainer)

        for action in pending {
            guard !isCancelled else {
                Logger.sync.info("Sync cancelled by user")
                break
            }

            // Check for staleness
            if action.isStale {
                await queue.markStale(id: action.id)
                staleActions.append(action)
                progress.recordFailure()
                Logger.sync.info("Stale action flagged for user confirmation: \(action.id)")
                continue
            }

            // Check if exhausted
            if action.isExhausted {
                progress.recordFailure()
                Logger.sync.warning("Skipping exhausted action: \(action.id)")
                continue
            }

            // Execute
            let success = executor.execute(action, modelContext: modelContext)

            if success {
                await queue.markCompleted(id: action.id)
                progress.recordSuccess()
            } else {
                await queue.markFailed(id: action.id)
                progress.recordFailure()

                // Exponential backoff delay before next action
                let backoffSeconds = backoffDelay(retryCount: action.retryCount)
                Logger.sync.debug("Backoff \(backoffSeconds)s before next action")
                try? await Task.sleep(for: .seconds(backoffSeconds))
            }
        }

        progress.endSync()
        Logger.sync.info(
            "Sync complete: \(progress.completedActions) succeeded, \(progress.failedActions) failed"
        )
    }

    /// Cancels an in-progress sync operation.
    func cancel() {
        isCancelled = true
        Logger.sync.info("Sync cancellation requested")
    }

    /// Confirms and retries a stale action.
    ///
    /// - Parameter action: The stale action to retry.
    /// - Parameter progress: Observable progress model.
    func retryStaleAction(_ action: OfflineAction, progress: SyncProgress) async {
        let modelContext = ModelContext(PersistenceController.shared.requireContainer)
        let success = executor.execute(action, modelContext: modelContext)

        if success {
            await queue.markCompleted(id: action.id)
            staleActions.removeAll { $0.id == action.id }
            progress.recordSuccess()
        } else {
            await queue.markFailed(id: action.id)
            progress.recordFailure()
        }
    }

    /// Dismisses a stale action, removing it from the queue.
    ///
    /// - Parameter action: The stale action to dismiss.
    func dismissStaleAction(_ action: OfflineAction) async {
        await queue.markCompleted(id: action.id)
        staleActions.removeAll { $0.id == action.id }
    }

    // MARK: - Private

    /// Calculates exponential backoff delay.
    ///
    /// Formula: baseDelay * 2^retryCount (1s, 2s, 4s)
    private func backoffDelay(retryCount: Int) -> Double {
        let base = AppConstants.Network.retryBaseDelaySeconds
        let multiplier = pow(AppConstants.Network.retryBackoffMultiplier, Double(retryCount))
        return min(base * multiplier, AppConstants.Network.retryMaxDelaySeconds)
    }
}
