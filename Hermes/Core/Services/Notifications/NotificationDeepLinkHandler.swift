//
//  NotificationDeepLinkHandler.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import UserNotifications
import os.log

// MARK: - Deep Link

/// A typed representation of a navigation intent from a notification tap.
///
/// Encapsulates the target tab and optional content identifier so that
/// the view layer can route the user to the correct screen without
/// parsing raw dictionaries.
struct DeepLink: Equatable, Sendable {
    /// The tab to navigate to.
    let targetTab: Tab
    /// Specific content item to display, if applicable.
    let contentId: UUID?
    /// The touchpoint that originated this deep link.
    let touchpointType: TouchpointType?

    init(
        targetTab: Tab,
        contentId: UUID? = nil,
        touchpointType: TouchpointType? = nil
    ) {
        self.targetTab = targetTab
        self.contentId = contentId
        self.touchpointType = touchpointType
    }
}

// MARK: - Notification Deep Link Handler

/// Routes notification interactions to the correct in-app destination.
///
/// Conforms to `UNUserNotificationCenterDelegate` and handles two
/// interaction paths:
///
/// 1. **Default action** (tap) — navigates to the content via `AppState`
/// 2. **Custom actions** — handles "Read More", "Open Markets", and "Dismiss"
///
/// The handler parses the `userInfo` dictionary set by
/// `NotificationContentBuilder` and translates it into a `DeepLink`
/// that `AppState` consumes for navigation.
///
/// ## Foreground Presentation
///
/// When the app is in the foreground, notifications are presented as
/// banners with sound — consistent with iOS convention for intelligence
/// apps where the user may want to see updates even while using the app.
///
/// - SeeAlso: `NotificationContentBuilder` for userInfo structure
/// - SeeAlso: `AppState.pendingDeepLink` for navigation consumption
final class NotificationDeepLinkHandler: NSObject, UNUserNotificationCenterDelegate, Sendable {

    // MARK: - Dependencies

    /// Weak reference to AppState for navigation routing.
    /// Set during app initialization.
    private let onDeepLink: @MainActor @Sendable (DeepLink) -> Void

    // MARK: - Initialization

    /// Creates a handler that routes deep links through the provided closure.
    ///
    /// - Parameter onDeepLink: Closure called on the main actor when a
    ///   notification interaction produces a deep link.
    init(onDeepLink: @escaping @MainActor @Sendable (DeepLink) -> Void) {
        self.onDeepLink = onDeepLink
        super.init()
    }

    // MARK: - Foreground Presentation

    /// Determines how to present a notification when the app is in the foreground.
    ///
    /// Hermes shows notifications as banners with sound even when foregrounded,
    /// because the user may be on a different tab and the notification provides
    /// timely intelligence value.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        Logger.notifications.debug(
            "Presenting foreground notification: \(notification.request.identifier)"
        )
        return [.banner, .sound, .list]
    }

    // MARK: - Interaction Handling

    /// Handles the user's response to a notification (tap or custom action).
    ///
    /// Parses the response's `userInfo` to extract the target tab and
    /// content ID, then constructs a `DeepLink` and dispatches it
    /// to `AppState` for navigation.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        let userInfo = response.notification.request.content.userInfo
        let actionIdentifier = response.actionIdentifier

        Logger.notifications.info(
            "Notification response: action=\(actionIdentifier), request=\(response.notification.request.identifier)"
        )

        // Handle dismiss action — no navigation needed
        if actionIdentifier == AppConstants.Notification.Action.dismiss {
            Logger.notifications.debug("User dismissed notification")
            return
        }

        // Parse deep link from userInfo
        let deepLink = parseDeepLink(from: userInfo, action: actionIdentifier)

        onDeepLink(deepLink)
        Logger.notifications.info(
            "Routed to tab: \(deepLink.targetTab.rawValue), contentId: \(deepLink.contentId?.uuidString ?? "none")"
        )
    }

    // MARK: - Private — Parsing

    /// Extracts a `DeepLink` from the notification's userInfo dictionary.
    ///
    /// Falls back to `.home` tab if the target tab is missing or unrecognized.
    /// Falls back to `nil` content ID if the ID is missing or malformed.
    ///
    /// - Parameters:
    ///   - userInfo: The notification's userInfo dictionary.
    ///   - action: The action identifier from the response.
    /// - Returns: A parsed `DeepLink` for navigation routing.
    private func parseDeepLink(
        from userInfo: [AnyHashable: Any],
        action: String
    ) -> DeepLink {
        // Override tab for specific actions
        if action == AppConstants.Notification.Action.openMarkets {
            return DeepLink(
                targetTab: .markets,
                contentId: parseContentId(from: userInfo),
                touchpointType: parseTouchpointType(from: userInfo)
            )
        }

        // Default: use the embedded target tab
        let tabRaw = userInfo[AppConstants.Notification.UserInfoKey.targetTab] as? String ?? Tab.home.rawValue
        let tab = Tab(rawValue: tabRaw) ?? .home
        let contentId = parseContentId(from: userInfo)
        let touchpoint = parseTouchpointType(from: userInfo)

        return DeepLink(
            targetTab: tab,
            contentId: contentId,
            touchpointType: touchpoint
        )
    }

    /// Parses a content UUID from the userInfo dictionary.
    private func parseContentId(from userInfo: [AnyHashable: Any]) -> UUID? {
        guard let idString = userInfo[AppConstants.Notification.UserInfoKey.contentId] as? String else {
            return nil
        }
        return UUID(uuidString: idString)
    }

    /// Parses the touchpoint type from the userInfo dictionary.
    private func parseTouchpointType(from userInfo: [AnyHashable: Any]) -> TouchpointType? {
        guard let raw = userInfo[AppConstants.Notification.UserInfoKey.touchpointType] as? String else {
            return nil
        }
        return TouchpointType(rawValue: raw)
    }
}
