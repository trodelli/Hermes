//
//  OfflineModeIndicatorView.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import SwiftUI

// MARK: - Offline Mode Indicator View

/// Warning banner displayed when the device is offline or syncing.
///
/// Slides in from the top with an amber gradient background,
/// showing connectivity status and pending action count.
/// Tapping the banner navigates to the `OfflineQueueStatusView`.
///
/// Features:
/// - Animated slide-in/out with spring motion
/// - Sync progress bar when actively syncing
/// - Reduced motion support
/// - Accessibility labels
///
/// - SeeAlso: `OfflineIndicatorViewModel` for state
/// - SeeAlso: `OfflineQueueStatusView` for detailed queue view
struct OfflineModeIndicatorView: View {
    @Environment(NetworkMonitor.self) private var networkMonitor
    @Environment(SyncManager.self) private var syncManager

    @State private var showQueueSheet = false

    @AccessibilityFocusState private var isBannerFocused: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let isOffline = !networkMonitor.isConnected
        let isSyncing = syncManager.isSyncing
        let showBanner = isOffline || isSyncing

        Group {
            if showBanner {
                bannerContent(isOffline: isOffline, isSyncing: isSyncing)
                    .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? .easeInOut(duration: HermesDesign.Motion.standard)
                   : .spring(response: HermesDesign.Motion.springResponse,
                             dampingFraction: HermesDesign.Motion.springDamping),
                   value: showBanner)
        .sheet(isPresented: $showQueueSheet) {
            OfflineQueueStatusView()
        }
    }

    // MARK: - Banner Content

    @ViewBuilder
    private func bannerContent(isOffline: Bool, isSyncing: Bool) -> some View {
        Button {
            HermesDesign.Haptic.light()
            showQueueSheet = true
        } label: {
            VStack(spacing: 0) {
                HStack(spacing: HermesDesign.Spacing.sm) {
                    Image(systemName: isSyncing ? "arrow.triangle.2.circlepath" : "wifi.slash")
                        .font(.hermesCaption)
                        .symbolEffect(.rotate, isActive: isSyncing)

                    Text(bannerText(isOffline: isOffline, isSyncing: isSyncing))
                        .font(.hermesCaptionSmall)
                        .fontWeight(.medium)
                        .lineLimit(1)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, HermesDesign.Spacing.md)
                .padding(.vertical, HermesDesign.Spacing.sm)

                // Progress bar during sync
                if isSyncing {
                    GeometryReader { geometry in
                        let progressWidth = max(geometry.size.width * syncManager.syncProgress.progress, 0)
                        Rectangle()
                            .fill(.white.opacity(0.3))
                            .frame(width: progressWidth)
                            .frame(height: 2)
                    }
                    .frame(height: 2)
                }
            }
            .background(bannerGradient)
            .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel(isOffline: isOffline, isSyncing: isSyncing))
        .accessibilityIdentifier(AccessibilityID.Shared.offlineIndicator)
        .accessibilityHint("Double tap to view offline action queue")
        .accessibilityAddTraits(.isButton)
        .accessibilityFocused($isBannerFocused)
    }

    // MARK: - Styling

    private var bannerGradient: some ShapeStyle {
        LinearGradient(
            colors: [
                Color.orange.opacity(0.9),
                Color.orange.opacity(0.75)
            ],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    // MARK: - Text Helpers

    private func bannerText(isOffline: Bool, isSyncing: Bool) -> String {
        if isSyncing {
            return syncManager.syncProgress.statusDescription
        }

        let pending = syncManager.pendingActionCount
        if isOffline && pending > 0 {
            return "Offline — \(pending) action\(pending == 1 ? "" : "s") pending"
        }

        return "Offline — Actions will sync when connected"
    }

    private func accessibilityLabel(isOffline: Bool, isSyncing: Bool) -> String {
        if isSyncing {
            return "Syncing offline actions. \(syncManager.syncProgress.statusDescription)"
        }
        return "Device is offline. \(syncManager.pendingActionCount) actions pending."
    }
}

// MARK: - Previews

#Preview("Offline Banner") {
    VStack {
        OfflineModeIndicatorView()
        Spacer()
    }
    .environment(NetworkMonitor())
    .environment(SyncManager())
}
