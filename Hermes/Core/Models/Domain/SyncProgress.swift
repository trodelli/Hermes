//
//  SyncProgress.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import Foundation

// MARK: - Sync Progress

/// Observable model tracking the state of an offline action sync operation.
///
/// Used by `SyncManager` to communicate progress to the UI layer.
/// Views observe this to show progress bars, action counts,
/// and completion status.
///
/// - SeeAlso: `SyncManager` for the sync coordinator
/// - SeeAlso: `OfflineQueueStatusView` for the UI
@Observable @MainActor
final class SyncProgress {

    // MARK: State

    /// Total number of actions to process in this sync run.
    var totalActions: Int = 0

    /// Number of actions successfully completed.
    var completedActions: Int = 0

    /// Number of actions that failed during this sync run.
    var failedActions: Int = 0

    /// Whether a sync operation is currently in progress.
    var isSyncing: Bool = false

    /// Timestamp of the last successful sync completion.
    var lastSyncDate: Date?

    // MARK: Computed Properties

    /// Sync progress as a value between 0.0 and 1.0.
    var progress: Double {
        guard totalActions > 0 else { return 0 }
        return Double(completedActions + failedActions) / Double(totalActions)
    }

    /// Number of actions still waiting to be processed.
    var remainingActions: Int {
        max(0, totalActions - completedActions - failedActions)
    }

    /// Human-readable status for display.
    var statusDescription: String {
        if isSyncing {
            if totalActions > 0 {
                return "Syncing \(completedActions + 1) of \(totalActions)…"
            }
            return "Syncing…"
        }

        if let lastSync = lastSyncDate {
            let formatter = RelativeDateTimeFormatter()
            formatter.unitsStyle = .abbreviated
            return "Last synced \(formatter.localizedString(for: lastSync, relativeTo: .now))"
        }

        return "Not synced"
    }

    // MARK: Lifecycle

    /// Resets progress for a new sync run.
    ///
    /// - Parameter total: Total number of actions to process.
    func beginSync(total: Int) {
        totalActions = total
        completedActions = 0
        failedActions = 0
        isSyncing = true
    }

    /// Records a successful action completion.
    func recordSuccess() {
        completedActions += 1
    }

    /// Records a failed action.
    func recordFailure() {
        failedActions += 1
    }

    /// Marks the sync operation as complete.
    func endSync() {
        isSyncing = false
        lastSyncDate = .now
    }
}
