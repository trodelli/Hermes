//
//  HermesApp.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI
import SwiftData
import CoreSpotlight
import UserNotifications

@main
struct HermesApp: App {
    @State private var appState = AppState()
    @State private var networkMonitor = NetworkMonitor()
    @State private var notificationService = NotificationService()
    @State private var syncManager = SyncManager()

    /// User-selected appearance mode (system / light / dark).
    /// Reads the same `@AppStorage` key written by `SettingsView`.
    @AppStorage("hermes.appearance") private var appearanceModeRaw: String = "dark"

    /// Tracks app lifecycle phase for resource cleanup.
    @Environment(\.scenePhase) private var scenePhase

    /// Computed color scheme from the stored appearance preference.
    private var preferredScheme: ColorScheme? {
        (AppearanceMode(rawValue: appearanceModeRaw) ?? .system).colorScheme
    }

    /// Deep-link handler must be stored as a property to remain
    /// the active delegate for the notification center's lifetime.
    private let deepLinkHandler: NotificationDeepLinkHandler

    init() {
        // Register background tasks early — must happen before app finishes launching
        PersonalizationEngineScheduler.shared.registerTask()

        // Reset any auto-disabled RSS feeds so they are retried this session.
        // Feeds get permanently disabled after transient failures (e.g., Xcode
        // rebuilds, network blips). Resetting on launch gives them a fresh chance.
        FeedHealthTracker.shared.resetDisabledFeedsOnLaunch()

        // Create a temporary reference to appState for the closure.
        // The actual routing happens through the @State appState above.
        let handler = NotificationDeepLinkHandler { @MainActor deepLink in
            // This closure captures nothing yet — it will be wired
            // to the live appState in the body via .onAppear.
        }
        self.deepLinkHandler = handler
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let container = PersistenceController.shared.container {
                    RootView()
                        .environment(appState)
                        .environment(networkMonitor)
                        .environment(notificationService)
                        .environment(syncManager)
                        .environment(APIStatusManager.shared)
                        .modelContainer(container)
                        .preferredColorScheme(preferredScheme)
                        .task {
                            // Detect tier from Keychain state on launch
                            await appState.detectTier()

                            // Register notification categories on launch
                            notificationService.registerCategories()

                            // Refresh authorization status
                            await notificationService.refreshAuthorizationStatus()

                            // Request permission if not yet determined
                            if notificationService.authorizationState == .notDetermined {
                                _ = await notificationService.requestAuthorization()
                            }

                            // Set the notification center delegate for handling taps.
                            // Guarded to ensure exactly one handler per app lifecycle —
                            // .task may re-fire during scene phase changes.
                            if DelegateHolder.shared.notificationHandler == nil {
                                let liveHandler = NotificationDeepLinkHandler { @MainActor deepLink in
                                    appState.handleDeepLink(deepLink)
                                }
                                UNUserNotificationCenter.current().delegate = liveHandler
                                DelegateHolder.shared.notificationHandler = liveHandler
                            }

                            // Trigger personalization recalculation if due
                            if let context = PersistenceController.shared.mainContext {
                                await PersonalizationEngine.shared.runRecalculationIfNeeded(modelContext: context)
                            }

                            // Wire network reconnect to sync manager
                            networkMonitor.onReconnect = { [weak syncManager] in
                                syncManager?.handleReconnect()
                            }

                            // Refresh pending action count on launch
                            await syncManager.refreshPendingCount()
                        }
                        // Spotlight search result tap → route to content
                        .onContinueUserActivity(CSSearchableItemActionType) { activity in
                            appState.handleSpotlightActivity(activity)
                        }
                        // Release idle network connections when app enters background.
                        // In-flight requests continue uninterrupted; connections recreated on demand.
                        .onChange(of: scenePhase) { _, newPhase in
                            if newPhase == .background {
                                NetworkClient.shared.flushIdleConnections()
                            }
                        }
                } else {
                    // Loading state while PersistenceController initializes on background thread
                    ProgressView("Loading Hermes…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color(.systemBackground))
                        .preferredColorScheme(preferredScheme)
                }
            }
            .task {
                // Initialize persistence first, before any other work
                await PersistenceController.shared.initialize()
            }
        }
    }
}

// MARK: - Delegate Holder

/// Retains the notification delegate for the app's lifetime.
///
/// `UNUserNotificationCenter.delegate` is a weak reference,
/// so we must keep a strong reference to prevent deallocation.
/// Using a `@MainActor`-isolated class instead of a `nonisolated(unsafe)`
/// global variable eliminates data race risk.
@MainActor
final class DelegateHolder {
    static let shared = DelegateHolder()
    var notificationHandler: NotificationDeepLinkHandler?
    private init() {}
}

