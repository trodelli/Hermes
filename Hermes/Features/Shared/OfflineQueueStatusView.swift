//
//  OfflineQueueStatusView.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import SwiftUI

// MARK: - Offline Queue Status View

/// Detailed view of the offline action queue.
///
/// Shows all pending, processing, and failed actions with their
/// types, timestamps, and status. Provides manual sync trigger,
/// queue clearing, and stale action management.
///
/// Presented as a sheet from the `OfflineModeIndicatorView` banner
/// or navigable from Settings.
///
/// - SeeAlso: `SyncManager` for queue operations
/// - SeeAlso: `OfflineModeIndicatorView` for the banner trigger
struct OfflineQueueStatusView: View {
    @Environment(SyncManager.self) private var syncManager
    @Environment(NetworkMonitor.self) private var networkMonitor
    @Environment(\.dismiss) private var dismiss

    @State private var actions: [OfflineAction] = []
    @State private var showClearConfirmation = false

    var body: some View {
        NavigationStack {
            List {
                // Status Section
                statusSection

                // Stale Actions (if any)
                if !syncManager.staleActions.isEmpty {
                    staleActionsSection
                }

                // Pending Actions
                if !actions.isEmpty {
                    actionsSection
                } else {
                    emptyStateSection
                }
            }
            .navigationTitle("Offline Queue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }

                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            syncManager.syncNow()
                        } label: {
                            Label("Sync Now", systemImage: "arrow.triangle.2.circlepath")
                        }
                        .disabled(!networkMonitor.isConnected || syncManager.isSyncing)

                        Button(role: .destructive) {
                            showClearConfirmation = true
                        } label: {
                            Label("Clear Queue", systemImage: "trash")
                        }
                        .disabled(actions.isEmpty)
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .confirmationDialog(
                "Clear all pending actions?",
                isPresented: $showClearConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear All", role: .destructive) {
                    Task {
                        await syncManager.clearQueue()
                        await loadActions()
                    }
                }
            } message: {
                Text("This will permanently remove all pending offline actions. This cannot be undone.")
            }
            .task {
                await loadActions()
            }
        }
    }

    // MARK: - Sections

    @ViewBuilder
    private var statusSection: some View {
        Section {
            HStack {
                Circle()
                    .fill(networkMonitor.isConnected ? .green : .orange)
                    .frame(width: 8, height: 8)

                Text(networkMonitor.isConnected ? "Connected" : "Offline")
                    .font(.hermesBody)

                Spacer()

                Text(networkMonitor.connectionType.rawValue.capitalized)
                    .font(.hermesCaption)
                    .foregroundStyle(.secondary)
            }

            if syncManager.isSyncing {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    Text(syncManager.syncProgress.statusDescription)
                        .font(.hermesCaption)

                    ProgressView(value: syncManager.syncProgress.progress)
                        .tint(.orange)
                }
            }

            HStack {
                Text("Pending Actions")
                    .font(.hermesBody)
                Spacer()
                Text("\(syncManager.pendingActionCount)")
                    .font(.hermesData)
                    .foregroundStyle(.secondary)
            }

            if let lastSync = syncManager.syncProgress.lastSyncDate {
                HStack {
                    Text("Last Synced")
                        .font(.hermesBody)
                    Spacer()
                    Text(lastSync, style: .relative)
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Status")
        }
    }

    @ViewBuilder
    private var staleActionsSection: some View {
        Section {
            ForEach(syncManager.staleActions, id: \.id) { action in
                HStack {
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                        Label(action.actionType.displayName, systemImage: action.actionType.icon)
                            .font(.hermesBodySmall)

                        Text("Queued \(action.createdAt, style: .relative) ago")
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button("Retry") {
                        Task {
                            await syncManager.confirmStaleAction(action)
                            await loadActions()
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button("Dismiss") {
                        Task {
                            await syncManager.dismissStaleAction(action)
                            await loadActions()
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .tint(.red)
                }
            }
        } header: {
            Label("Stale Actions (> 24h)", systemImage: "exclamationmark.triangle")
                .foregroundStyle(.orange)
        }
    }

    @ViewBuilder
    private var actionsSection: some View {
        Section {
            ForEach(actions, id: \.id) { action in
                HStack {
                    Image(systemName: action.actionType.icon)
                        .foregroundStyle(statusColor(for: action.status))
                        .frame(width: 24)

                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                        Text(action.actionType.displayName)
                            .font(.hermesBodySmall)

                        HStack(spacing: HermesDesign.Spacing.xs) {
                            Text(action.status.rawValue.capitalized)
                                .font(.hermesCaptionSmall)
                                .foregroundStyle(statusColor(for: action.status))

                            if action.retryCount > 0 {
                                Text("· Retry \(action.retryCount)")
                                    .font(.hermesCaptionSmall)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing) {
                        Text(action.priority.displayName)
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.secondary)

                        Text(action.createdAt, style: .relative)
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        } header: {
            Text("Queued Actions")
        }
    }

    @ViewBuilder
    private var emptyStateSection: some View {
        Section {
            VStack(spacing: HermesDesign.Spacing.md) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 36))
                    .foregroundStyle(.green)

                Text("No pending actions")
                    .font(.hermesBody)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, HermesDesign.Spacing.xl)
        }
    }

    // MARK: - Helpers

    private func statusColor(for status: ActionStatus) -> Color {
        switch status {
        case .pending: .orange
        case .processing: .blue
        case .failed: .red
        case .stale: .yellow
        }
    }

    private func loadActions() async {
        actions = await OfflineActionQueue.shared.allActions()
    }
}

// MARK: - Previews

#Preview("Queue Status") {
    OfflineQueueStatusView()
        .environment(SyncManager())
        .environment(NetworkMonitor())
}
