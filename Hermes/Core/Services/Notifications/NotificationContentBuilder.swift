//
//  NotificationContentBuilder.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import UserNotifications

// MARK: - Notification Content Builder

/// Assembles rich notification content for each Hermes touchpoint.
///
/// Every Hermes notification is a **self-contained micro-briefing** — valuable
/// at a glance without requiring the user to open the app. Content is specific
/// and informative; vague teasers ("You have updates!") are never used.
///
/// The builder produces `UNMutableNotificationContent` instances pre-configured
/// with the appropriate category, thread, and UserInfo for deep-link routing.
///
/// ## Content Structure
///
/// - **Morning Brief:** Lead item + 3–5 secondary items + market opening
/// - **Midday Update:** Notable developments since morning (shorter checkpoint)
/// - **Evening Horizon:** Market close + forward-looking items for tomorrow
///
/// ## Placeholder vs Real Content
///
/// When notifications are scheduled via `UNCalendarNotificationTrigger`, the
/// content is set at schedule time. To deliver fresh content, a Notification
/// Service Extension would modify the content at delivery time. For V1, we
/// schedule placeholder content that is replaced by a background task or
/// service extension when available.
///
/// - SeeAlso: Foundation Vision §16.4
/// - SeeAlso: `NotificationService` for scheduling
@MainActor
struct NotificationContentBuilder: Sendable {

    // MARK: - Placeholder Content

    /// Builds a placeholder notification for scheduling.
    ///
    /// Used when scheduling repeating notifications via `UNCalendarNotificationTrigger`.
    /// If a Notification Service Extension is configured, it replaces this content
    /// with live data at delivery time.
    ///
    /// - Parameter touchpoint: The touchpoint to build content for.
    /// - Returns: Configured notification content.
    func buildPlaceholder(for touchpoint: TouchpointType) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()

        switch touchpoint {
        case .morningBrief:
            content.title = "☀️ Morning Brief"
            content.subtitle = "Your daily intelligence digest is ready"
            content.body = "Tap to read today's curated briefing — overnight developments, market openings, and key intelligence."

        case .middayUpdate:
            content.title = "📊 Midday Update"
            content.subtitle = "Mid-session checkpoint"
            content.body = "Notable developments since this morning. See what's moved in your markets and industries."

        case .eveningHorizon:
            content.title = "🌅 Evening Horizon"
            content.subtitle = "Day's close and tomorrow's outlook"
            content.body = "End-of-day market summary and forward-looking items. Close the information loop."
        }

        applyCommonProperties(to: content, touchpoint: touchpoint)
        return content
    }

    // MARK: - Rich Content Assembly

    /// Builds a rich Morning Brief notification from live content.
    ///
    /// Content structure:
    /// - Title: "☀️ Morning Brief"
    /// - Subtitle: Lead item headline
    /// - Body: 3–5 additional key items as bullet points
    ///
    /// - Parameters:
    ///   - leadItem: The most important development to feature.
    ///   - secondaryItems: Additional key items (3–5 recommended).
    ///   - marketSummary: Optional market opening summary.
    /// - Returns: Rich notification content ready for delivery.
    func buildMorningBrief(
        leadItem: ContentItem,
        secondaryItems: [ContentItem],
        marketSummary: String? = nil
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "☀️ Morning Brief"
        content.subtitle = leadItem.title

        var bodyLines: [String] = []

        for item in secondaryItems.prefix(5) {
            bodyLines.append("• \(item.title)")
        }

        if let market = marketSummary {
            bodyLines.append("📈 \(market)")
        }

        content.body = bodyLines.joined(separator: "\n")

        applyCommonProperties(to: content, touchpoint: .morningBrief)
        content.userInfo[AppConstants.Notification.UserInfoKey.contentId] = leadItem.id.uuidString

        return content
    }

    /// Builds a Midday Update notification from live content.
    ///
    /// Shorter than the morning brief — a checkpoint, not a full briefing.
    ///
    /// - Parameters:
    ///   - highlights: Notable developments since the morning (2–3 items).
    ///   - marketUpdate: Mid-session market summary.
    /// - Returns: Rich notification content ready for delivery.
    func buildMiddayUpdate(
        highlights: [ContentItem],
        marketUpdate: String? = nil
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "📊 Midday Update"

        if let first = highlights.first {
            content.subtitle = first.title
            content.userInfo[AppConstants.Notification.UserInfoKey.contentId] = first.id.uuidString
        }

        var bodyLines: [String] = []

        for item in highlights.dropFirst().prefix(3) {
            bodyLines.append("• \(item.title)")
        }

        if let market = marketUpdate {
            bodyLines.append("📈 \(market)")
        }

        content.body = bodyLines.joined(separator: "\n")

        applyCommonProperties(to: content, touchpoint: .middayUpdate)
        return content
    }

    /// Builds an Evening Horizon notification from live content.
    ///
    /// Closes the day's information loop with market summary and
    /// forward-looking items.
    ///
    /// - Parameters:
    ///   - marketClose: End-of-day market summary with directional indicators.
    ///   - forwardLooking: Upcoming events, earnings, regulatory decisions.
    /// - Returns: Rich notification content ready for delivery.
    func buildEveningHorizon(
        marketClose: String,
        forwardLooking: [ContentItem]
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "🌅 Evening Horizon"
        content.subtitle = marketClose

        var bodyLines: [String] = []

        if !forwardLooking.isEmpty {
            bodyLines.append("Tomorrow to watch:")
            for item in forwardLooking.prefix(3) {
                bodyLines.append("• \(item.title)")
            }
        }

        content.body = bodyLines.joined(separator: "\n")

        applyCommonProperties(to: content, touchpoint: .eveningHorizon)

        if let first = forwardLooking.first {
            content.userInfo[AppConstants.Notification.UserInfoKey.contentId] = first.id.uuidString
        }

        return content
    }

    /// Builds a Breaking News notification for high-urgency alerts.
    ///
    /// Used only in the Active notification tier for events that justify
    /// interruption: major market movements, significant M&A, major
    /// regulatory actions, and significant events for watched companies.
    ///
    /// - Parameters:
    ///   - headline: The breaking development headline.
    ///   - details: Brief context about the event.
    ///   - contentId: Optional content ID for deep-linking.
    /// - Returns: High-priority notification content.
    func buildBreakingNews(
        headline: String,
        details: String,
        contentId: UUID? = nil
    ) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = "🚨 Breaking"
        content.subtitle = headline
        content.body = details
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        content.categoryIdentifier = AppConstants.Notification.Category.breakingNews
        content.threadIdentifier = AppConstants.Notification.Thread.breakingNews

        content.userInfo = [
            AppConstants.Notification.UserInfoKey.touchpointType: "breaking-news",
            AppConstants.Notification.UserInfoKey.targetTab: Tab.news.rawValue
        ]

        if let id = contentId {
            content.userInfo[AppConstants.Notification.UserInfoKey.contentId] = id.uuidString
        }

        return content
    }

    // MARK: - Private Helpers

    /// Applies properties common to all scheduled touchpoint notifications.
    ///
    /// Sets category, thread, sound, and deep-link userInfo for
    /// consistent notification behavior across all touchpoints.
    private func applyCommonProperties(
        to content: UNMutableNotificationContent,
        touchpoint: TouchpointType
    ) {
        content.sound = .default
        content.categoryIdentifier = touchpoint.categoryIdentifier
        content.threadIdentifier = AppConstants.Notification.Thread.dailyBriefing

        content.userInfo[AppConstants.Notification.UserInfoKey.touchpointType] = touchpoint.rawValue
        content.userInfo[AppConstants.Notification.UserInfoKey.targetTab] = touchpoint.defaultTargetTab
    }
}
