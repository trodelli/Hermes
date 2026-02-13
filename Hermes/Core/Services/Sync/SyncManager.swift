//
//  SyncManager.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import Foundation
import os.log

// MARK: - Sync Manager

/// Coordinates offline action synchronization with network availability.
///
/// Monitors `NetworkMonitor` for connectivity changes and automatically
/// triggers the `ActionSyncProcessor` when the device reconnects.
/// Provides observable state for UI binding (sync progress, pending
/// action count).
///
/// Injected into the SwiftUI environment from `HermesApp`:
/// ```swift
/// @State private var syncManager = SyncManager()
/// // ...
/// RootView()
///     .environment(syncManager)
/// ```
///
/// - SeeAlso: `ActionSyncProcessor` for processing logic
/// - SeeAlso: `OfflineActionQueue` for queue management
/// - SeeAlso: `OfflineModeIndicatorView` for offline banner
@Observable @MainActor
final class SyncManager {

    // MARK: Observable State

    /// Current sync progress for UI binding.
    let syncProgress = SyncProgress()

    /// Number of actions waiting to be synced.
    private(set) var pendingActionCount: Int = 0

    /// Whether a sync operation is currently running.
    var isSyncing: Bool {
        syncProgress.isSyncing
    }

    /// Stale actions requiring user confirmation.
    var staleActions: [OfflineAction] {
        processor.staleActions
    }

    // MARK: Dependencies

    /// Lazily resolved to avoid accessing PersistenceController.requireContainer
    /// before `initialize()` completes. The `.shared` singletons trigger a chain
    /// (ActionSyncProcessor → OfflineActionQueue → OfflineActionStore) that needs
    /// the ModelContainer to be ready.
    private var processor: ActionSyncProcessor {
        _processor ?? .shared
    }
    private var queue: OfflineActionQueue {
        _queue ?? .shared
    }
    private var _processor: ActionSyncProcessor?
    private var _queue: OfflineActionQueue?

    // MARK: Private State

    /// Prevents concurrent sync runs.
    private var syncTask: Task<Void, Never>?

    /// Debounce interval to avoid rapid reconnect/disconnect churn.
    private let reconnectDebounceSeconds: TimeInterval = 2.0

    // MARK: Initialization

    init() {}

    /// Testing initializer with injectable dependencies.
    init(processor: ActionSyncProcessor, queue: OfflineActionQueue) {
        self._processor = processor
        self._queue = queue
    }

    // MARK: - Network Reconnect Handler

    /// Called when network connectivity is restored.
    ///
    /// Debounces rapid connect/disconnect events and triggers
    /// a sync operation if there are pending actions.
    func handleReconnect() {
        // Cancel any pending debounce
        syncTask?.cancel()

        syncTask = Task { @MainActor in
            // Debounce
            try? await Task.sleep(for: .seconds(reconnectDebounceSeconds))

            guard !Task.isCancelled else { return }

            await refreshPendingCount()

            guard pendingActionCount > 0 else {
                Logger.sync.info("Reconnected but no pending actions")
                return
            }

            Logger.sync.info("Network reconnected — starting sync of \(self.pendingActionCount) actions")
            await self.performSync()
        }
    }

    // MARK: - Manual Sync

    /// Manually triggers a sync operation.
    ///
    /// Can be called from the UI (e.g., "Sync Now" button).
    /// No-ops if a sync is already running.
    func syncNow() {
        guard !isSyncing else {
            Logger.sync.debug("Sync already in progress, ignoring manual trigger")
            return
        }

        syncTask?.cancel()
        syncTask = Task { @MainActor in
            await refreshPendingCount()
            await performSync()
        }
    }

    /// Cancels any in-progress sync operation.
    func cancelSync() {
        processor.cancel()
        syncTask?.cancel()
        syncTask = nil
        Logger.sync.info("Sync cancelled")
    }

    // MARK: - Stale Action Management

    /// Confirms and retries a stale action.
    ///
    /// - Parameter action: The stale action to retry.
    func confirmStaleAction(_ action: OfflineAction) async {
        await processor.retryStaleAction(action, progress: syncProgress)
        await refreshPendingCount()
    }

    /// Dismisses a stale action, removing it permanently.
    ///
    /// - Parameter action: The stale action to dismiss.
    func dismissStaleAction(_ action: OfflineAction) async {
        await processor.dismissStaleAction(action)
        await refreshPendingCount()
    }

    // MARK: - Queue Management

    /// Clears all pending actions from the queue.
    func clearQueue() async {
        await queue.clearAll()
        await refreshPendingCount()
    }

    /// Refreshes the pending action count for UI display.
    func refreshPendingCount() async {
        pendingActionCount = await queue.pendingCount
    }

    // MARK: - Private

    private func performSync() async {
        await processor.processQueue(progress: syncProgress)
        await refreshPendingCount()
    }
}
