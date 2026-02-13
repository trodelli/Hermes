//
//  NotificationService.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import UserNotifications
import os.log

// MARK: - Touchpoint Type

/// The three notification touchpoints in the Hermes daily rhythm.
///
/// Each touchpoint has a distinct editorial purpose:
/// - Morning Brief anchors the day with overnight synthesis
/// - Midday Update provides a mid-session checkpoint
/// - Evening Horizon closes the information loop with forward-looking items
///
/// - SeeAlso: Foundation Vision §16.2
enum TouchpointType: String, Codable, CaseIterable, Sendable {
    case morningBrief = "morning-brief"
    case middayUpdate = "midday-update"
    case eveningHorizon = "evening-horizon"

    /// The notification category identifier for this touchpoint.
    var categoryIdentifier: String {
        switch self {
        case .morningBrief: AppConstants.Notification.Category.morningBrief
        case .middayUpdate: AppConstants.Notification.Category.middayUpdate
        case .eveningHorizon: AppConstants.Notification.Category.eveningHorizon
        }
    }

    /// The unique request identifier used for scheduling.
    var requestIdentifier: String {
        switch self {
        case .morningBrief: AppConstants.Notification.Request.morningBrief
        case .middayUpdate: AppConstants.Notification.Request.middayUpdate
        case .eveningHorizon: AppConstants.Notification.Request.eveningHorizon
        }
    }

    /// Human-readable name for display in settings and logs.
    var displayName: String {
        switch self {
        case .morningBrief: "Morning Brief"
        case .middayUpdate: "Midday Update"
        case .eveningHorizon: "Evening Horizon"
        }
    }

    /// The default tab to open when this touchpoint's notification is tapped.
    var defaultTargetTab: String {
        switch self {
        case .morningBrief: Tab.home.rawValue
        case .middayUpdate: Tab.news.rawValue
        case .eveningHorizon: Tab.markets.rawValue
        }
    }
}

// MARK: - Notification Authorization Status

/// Simplified authorization state for UI display.
///
/// Wraps `UNAuthorizationStatus` into the three states the
/// notification settings UI needs to distinguish.
enum NotificationAuthorizationState: Sendable {
    /// User has granted notification permission.
    case authorized
    /// User has explicitly denied permission — must direct to System Settings.
    case denied
    /// Permission has not yet been requested.
    case notDetermined
    /// Could not determine status (provisional, ephemeral, etc).
    case unknown
}

// MARK: - Notification Service

/// Central orchestrator for Hermes's notification scheduling system.
///
/// `NotificationService` wraps `UNUserNotificationCenter` and manages
/// the full notification lifecycle:
///
/// 1. **Permission management** — request authorization, track status
/// 2. **Category registration** — register action-enabled categories on launch
/// 3. **Tier-based scheduling** — schedule touchpoints per the user's tier
/// 4. **Rescheduling** — cancel and reschedule when tier or times change
///
/// All scheduling uses `UNCalendarNotificationTrigger` for time-of-day
/// delivery. The service never schedules more than one pending request
/// per touchpoint to avoid duplicate notifications.
///
/// ## Tier Logic
///
/// | Tier     | Touchpoints Scheduled            |
/// |----------|----------------------------------|
/// | Minimal  | Morning Brief only               |
/// | Standard | Morning + Midday + Evening       |
/// | Active   | Standard + breaking news enabled |
/// | Custom   | Per user's individual toggles    |
///
/// ## Thread Safety
///
/// This service is designed to be used from the main actor.
/// All notification center interactions are dispatched through
/// the async APIs on `UNUserNotificationCenter`.
///
/// - SeeAlso: Foundation Vision §16
/// - SeeAlso: `NotificationContentBuilder` for rich content assembly
/// - SeeAlso: `NotificationDeepLinkHandler` for tap routing
@MainActor
@Observable
final class NotificationService {

    // MARK: - Published State

    /// Current authorization state, updated after each status check.
    private(set) var authorizationState: NotificationAuthorizationState = .notDetermined

    /// Whether any notifications are currently scheduled.
    private(set) var hasScheduledNotifications: Bool = false

    /// Count of pending notification requests.
    private(set) var pendingNotificationCount: Int = 0

    // MARK: - Dependencies

    private let center: UNUserNotificationCenter
    private let contentBuilder: NotificationContentBuilder

    // MARK: - Initialization

    init(
        center: UNUserNotificationCenter = .current(),
        contentBuilder: NotificationContentBuilder = NotificationContentBuilder()
    ) {
        self.center = center
        self.contentBuilder = contentBuilder
    }

    // MARK: - Permission Management

    /// Requests notification authorization from the user.
    ///
    /// Requests alert, sound, and badge permissions. After the request
    /// completes (whether granted or denied), updates `authorizationState`.
    ///
    /// - Returns: `true` if authorization was granted.
    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(
                options: [.alert, .sound, .badge, .providesAppNotificationSettings]
            )
            await refreshAuthorizationStatus()
            Logger.notifications.info("Notification authorization \(granted ? "granted" : "denied")")
            return granted
        } catch {
            Logger.notifications.error("Authorization request failed: \(error.localizedDescription)")
            await refreshAuthorizationStatus()
            return false
        }
    }

    /// Refreshes the cached authorization state from `UNUserNotificationCenter`.
    ///
    /// Call this after returning from Settings or on app foreground to detect
    /// permission changes the user made outside the app.
    func refreshAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        authorizationState = switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            .authorized
        case .denied:
            .denied
        case .notDetermined:
            .notDetermined
        @unknown default:
            .unknown
        }
        Logger.notifications.debug("Authorization status: \(String(describing: self.authorizationState))")
    }

    // MARK: - Category Registration

    /// Registers all notification categories and their associated actions.
    ///
    /// Categories define the action buttons users see when they long-press
    /// or expand a notification. Must be called once on app launch before
    /// any notifications are scheduled.
    ///
    /// **Registered categories:**
    /// - Morning Brief: "Read More" action
    /// - Midday Update: "Read More" action
    /// - Evening Horizon: "Read More", "Open Markets" actions
    /// - Breaking News: "Read More" action
    func registerCategories() {
        let readMoreAction = UNNotificationAction(
            identifier: AppConstants.Notification.Action.readMore,
            title: "Read More",
            options: .foreground
        )

        let dismissAction = UNNotificationAction(
            identifier: AppConstants.Notification.Action.dismiss,
            title: "Dismiss",
            options: .destructive
        )

        let openMarketsAction = UNNotificationAction(
            identifier: AppConstants.Notification.Action.openMarkets,
            title: "Open Markets",
            options: .foreground
        )

        let morningCategory = UNNotificationCategory(
            identifier: AppConstants.Notification.Category.morningBrief,
            actions: [readMoreAction, dismissAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )

        let middayCategory = UNNotificationCategory(
            identifier: AppConstants.Notification.Category.middayUpdate,
            actions: [readMoreAction, dismissAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )

        let eveningCategory = UNNotificationCategory(
            identifier: AppConstants.Notification.Category.eveningHorizon,
            actions: [readMoreAction, openMarketsAction, dismissAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )

        let breakingCategory = UNNotificationCategory(
            identifier: AppConstants.Notification.Category.breakingNews,
            actions: [readMoreAction, dismissAction],
            intentIdentifiers: [],
            options: .customDismissAction
        )

        center.setNotificationCategories([
            morningCategory,
            middayCategory,
            eveningCategory,
            breakingCategory
        ])

        Logger.notifications.info("Registered 4 notification categories")
    }

    // MARK: - Scheduling

    /// Schedules notifications based on the user's notification tier and times.
    ///
    /// Removes all pending Hermes notifications before rescheduling to
    /// prevent duplicates. Uses `UNCalendarNotificationTrigger` with
    /// repeating daily triggers at the user's configured times.
    ///
    /// - Parameter persona: The user's persona containing tier and time preferences.
    func scheduleNotifications(for persona: UserPersona) async {
        guard authorizationState == .authorized else {
            Logger.notifications.info("Skipping schedule — not authorized")
            return
        }

        // Remove all existing scheduled notifications
        await cancelAllScheduledNotifications()

        let tier = persona.notificationTier

        switch tier {
        case .minimal:
            await scheduleTouchpoint(
                .morningBrief,
                at: persona.morningBriefingTime
            )

        case .standard:
            await scheduleStandardTouchpoints(persona: persona)

        case .active:
            await scheduleStandardTouchpoints(persona: persona)
            // Breaking news is handled reactively via push or background refresh,
            // not through scheduled calendar triggers. The category is registered
            // so the app can deliver breaking alerts when conditions are detected.
            Logger.notifications.info("Active tier: breaking news alerts enabled")

        case .custom:
            await scheduleCustomTouchpoints(persona: persona)
        }

        await refreshPendingCount()
        Logger.notifications.info(
            "Scheduled notifications for tier: \(tier.displayName), pending: \(self.pendingNotificationCount)"
        )
    }

    /// Cancels all pending Hermes notification requests.
    ///
    /// Removes only Hermes-owned requests (identified by known request IDs)
    /// to avoid interfering with notifications from other system sources.
    func cancelAllScheduledNotifications() async {
        let identifiers = TouchpointType.allCases.map(\.requestIdentifier)
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        await refreshPendingCount()
        Logger.notifications.info("Cancelled all scheduled notifications")
    }

    /// Convenience method to reschedule after a user changes their preferences.
    ///
    /// Equivalent to calling `scheduleNotifications(for:)` — cancels existing
    /// and re-schedules based on current persona settings.
    ///
    /// - Parameter persona: The user's updated persona.
    func reschedule(for persona: UserPersona) async {
        await scheduleNotifications(for: persona)
    }

    // MARK: - Private — Scheduling Helpers

    /// Schedules all three standard touchpoints.
    private func scheduleStandardTouchpoints(persona: UserPersona) async {
        await scheduleTouchpoint(.morningBrief, at: persona.morningBriefingTime)
        await scheduleTouchpoint(.middayUpdate, at: persona.middayUpdateTime)
        await scheduleTouchpoint(.eveningHorizon, at: persona.eveningHorizonTime)
    }

    /// Schedules touchpoints based on the user's custom configuration.
    ///
    /// For the Custom tier, each touchpoint can be individually enabled
    /// or disabled. Currently, Custom tier schedules the same three
    /// touchpoints as Standard — individual enable/disable toggles
    /// will be added when the custom configuration model is extended.
    private func scheduleCustomTouchpoints(persona: UserPersona) async {
        // Custom tier uses the same times but allows individual toggling.
        // For now, schedule all three — individual toggles will be driven
        // by additional UserPersona properties in a future iteration.
        await scheduleStandardTouchpoints(persona: persona)
    }

    /// Schedules a single touchpoint notification at the specified time.
    ///
    /// Creates a `UNCalendarNotificationTrigger` that repeats daily
    /// at the hour and minute extracted from the given `Date`.
    ///
    /// - Parameters:
    ///   - touchpoint: The touchpoint to schedule.
    ///   - time: A `Date` from which hour and minute are extracted.
    private func scheduleTouchpoint(_ touchpoint: TouchpointType, at time: Date) async {
        let calendar = Calendar.current
        var dateComponents = DateComponents()
        dateComponents.hour = calendar.component(.hour, from: time)
        dateComponents.minute = calendar.component(.minute, from: time)

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: dateComponents,
            repeats: true
        )

        let content = contentBuilder.buildPlaceholder(for: touchpoint)

        let request = UNNotificationRequest(
            identifier: touchpoint.requestIdentifier,
            content: content,
            trigger: trigger
        )

        do {
            try await center.add(request)
            Logger.notifications.info(
                "Scheduled \(touchpoint.displayName) at \(dateComponents.hour ?? 0):\(String(format: "%02d", dateComponents.minute ?? 0))"
            )
        } catch {
            Logger.notifications.error(
                "Failed to schedule \(touchpoint.displayName): \(error.localizedDescription)"
            )
        }
    }

    // MARK: - Private — Status Helpers

    /// Updates the pending notification count from the notification center.
    private func refreshPendingCount() async {
        let pending = await center.pendingNotificationRequests()
        pendingNotificationCount = pending.count
        hasScheduledNotifications = !pending.isEmpty
    }
}
