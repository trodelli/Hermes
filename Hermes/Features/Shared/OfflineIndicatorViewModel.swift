//
//  OfflineIndicatorViewModel.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import Foundation
import os.log

// MARK: - Offline Indicator View Model

/// Observable view model driving the offline mode banner and queue status.
///
/// Aggregates state from `NetworkMonitor` and `SyncManager` into
/// view-ready properties. Views observe this model to show/hide
/// the offline banner, display pending action counts, and surface
/// sync progress.
///
/// - SeeAlso: `OfflineModeIndicatorView` for the banner UI
/// - SeeAlso: `OfflineQueueStatusView` for the detailed queue view
@Observable @MainActor
final class OfflineIndicatorViewModel {

    // MARK: Dependencies

    private let networkMonitor: NetworkMonitor
    private let syncManager: SyncManager

    // MARK: Initialization

    init(networkMonitor: NetworkMonitor, syncManager: SyncManager) {
        self.networkMonitor = networkMonitor
        self.syncManager = syncManager
    }

    // MARK: - Computed State

    /// Whether the offline banner should be visible.
    var showBanner: Bool {
        !networkMonitor.isConnected || syncManager.isSyncing
    }

    /// Whether the device is currently offline.
    var isOffline: Bool {
        !networkMonitor.isConnected
    }

    /// Whether a sync is in progress.
    var isSyncing: Bool {
        syncManager.isSyncing
    }

    /// Number of pending actions waiting to sync.
    var pendingCount: Int {
        syncManager.pendingActionCount
    }

    /// Current sync progress (0.0–1.0).
    var syncProgress: Double {
        syncManager.syncProgress.progress
    }

    /// Text displayed in the offline banner.
    var bannerText: String {
        if isSyncing {
            return syncManager.syncProgress.statusDescription
        }

        if isOffline {
            if pendingCount > 0 {
                return "Offline — \(pendingCount) action\(pendingCount == 1 ? "" : "s") pending"
            }
            return "Offline — Actions will sync when connected"
        }

        return ""
    }

    /// SF Symbol name for the banner icon.
    var bannerIcon: String {
        if isSyncing {
            return "arrow.triangle.2.circlepath"
        }
        return "wifi.slash"
    }

    // MARK: - Actions

    /// Refreshes the pending action count from the queue.
    func refresh() async {
        await syncManager.refreshPendingCount()
    }
}
