//
//  SettingsCacheManagementView.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import SwiftUI

// MARK: - Settings Cache Management View

/// Cache and offline storage management within Settings.
///
/// Provides controls for viewing cache size, clearing cached data,
/// managing the offline action queue, and configuring auto-cleanup.
/// Accessible from Settings > Data & Privacy.
///
/// - SeeAlso: `CacheManager` for cache eviction
/// - SeeAlso: `OfflineContentManager` for offline content
/// - SeeAlso: `SyncManager` for queue management
struct SettingsCacheManagementView: View {
    @Environment(SyncManager.self) private var syncManager
    @Environment(NetworkMonitor.self) private var networkMonitor

    @State private var cacheSize: String = "Calculating…"
    @State private var offlineArticleCount: Int = 0
    @State private var showClearCacheConfirmation = false
    @State private var showClearQueueConfirmation = false
    @State private var isClearing = false

    var body: some View {
        List {
            // Cache Info
            cacheInfoSection

            // Offline Queue
            offlineQueueSection

            // Destructive Actions
            dangerZoneSection
        }
        .navigationTitle("Cache Management")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadCacheInfo()
        }
    }

    // MARK: - Sections

    @ViewBuilder
    private var cacheInfoSection: some View {
        Section {
            HStack {
                Label("Offline Cache", systemImage: "internaldrive")
                Spacer()
                Text(cacheSize)
                    .font(.hermesCaption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Label("Cached Articles", systemImage: "doc.text")
                Spacer()
                Text("\(offlineArticleCount)")
                    .font(.hermesCaption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                Label("Cache Limit", systemImage: "gauge.with.dots.needle.33percent")
                Spacer()
                Text("\(AppConstants.OfflineQueue.offlineCacheSizeMB) MB")
                    .font(.hermesCaption)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Storage")
        } footer: {
            Text("Cached articles are available for offline reading. Older articles are automatically removed when the cache limit is reached.")
        }
    }

    @ViewBuilder
    private var offlineQueueSection: some View {
        Section {
            HStack {
                Label("Pending Actions", systemImage: "arrow.triangle.2.circlepath")
                Spacer()
                Text("\(syncManager.pendingActionCount)")
                    .font(.hermesData)
                    .foregroundStyle(.secondary)
            }

            if let lastSync = syncManager.syncProgress.lastSyncDate {
                HStack {
                    Label("Last Synced", systemImage: "clock")
                    Spacer()
                    Text(lastSync, style: .relative)
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)
                }
            }

            NavigationLink {
                OfflineQueueStatusView()
            } label: {
                Label("View Queue Details", systemImage: "list.bullet")
            }
        } header: {
            Text("Offline Queue")
        } footer: {
            Text("Actions performed while offline are queued and processed automatically when connectivity is restored.")
        }
    }

    @ViewBuilder
    private var dangerZoneSection: some View {
        Section {
            Button(role: .destructive) {
                showClearCacheConfirmation = true
            } label: {
                HStack {
                    Label("Clear Offline Cache", systemImage: "trash")
                    Spacer()
                    if isClearing {
                        ProgressView()
                            .controlSize(.small)
                    }
                }
            }
            .disabled(isClearing)
            .confirmationDialog(
                "Clear offline cache?",
                isPresented: $showClearCacheConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear Cache", role: .destructive) {
                    Task {
                        isClearing = true
                        await OfflineContentManager.shared.clearCache()
                        await loadCacheInfo()
                        isClearing = false
                        HermesDesign.Haptic.success()
                    }
                }
            } message: {
                Text("Cached articles will no longer be available offline. They will be re-cached on next refresh.")
            }

            Button(role: .destructive) {
                showClearQueueConfirmation = true
            } label: {
                Label("Clear Action Queue", systemImage: "xmark.bin")
            }
            .disabled(syncManager.pendingActionCount == 0)
            .confirmationDialog(
                "Clear all pending actions?",
                isPresented: $showClearQueueConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear All", role: .destructive) {
                    Task {
                        await syncManager.clearQueue()
                        HermesDesign.Haptic.success()
                    }
                }
            } message: {
                Text("All pending offline actions will be permanently removed. This cannot be undone.")
            }
        } header: {
            Text("Management")
        }
    }

    // MARK: - Data Loading

    private func loadCacheInfo() async {
        cacheSize = await OfflineContentManager.shared.formattedCacheSize()
        offlineArticleCount = await OfflineContentManager.shared.offlineArticleCount()
    }
}

// MARK: - Previews

#Preview("Cache Management") {
    NavigationStack {
        SettingsCacheManagementView()
    }
    .environment(SyncManager())
    .environment(NetworkMonitor())
}
