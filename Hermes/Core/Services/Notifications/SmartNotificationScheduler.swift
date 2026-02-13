//
//  SmartNotificationScheduler.swift
//  Hermes
//
//  Created for Phase 21: Advanced Notification Features.
//
//  Intelligently schedules notifications based on user behavior
//  patterns, quiet hours, and frequency preferences. Works with
//  `TimePatternAnalyzer` to identify optimal notification windows
//  and enforces user-defined quiet periods.
//
//  - SeeAlso: `TimePatternAnalyzer` for user activity patterns
//  - SeeAlso: `NotificationService` for notification delivery
//  - SeeAlso: `NotificationsViewModel` for user preferences

import Foundation
import os.log

// MARK: - Smart Notification Scheduler

/// Schedules notifications during optimal times based on user behavior.
///
/// The scheduler:
/// 1. Reads the user's hourly activity distribution from `TimePatternData`
/// 2. Identifies peak engagement windows
/// 3. Respects quiet hours (configurable start/end)
/// 4. Throttles notification frequency
///
/// Usage:
/// ```swift
/// let scheduler = SmartNotificationScheduler()
/// let nextSlot = scheduler.nextOptimalSlot(
///     patterns: userPatterns,
///     preferences: userPrefs
/// )
/// ```
actor SmartNotificationScheduler {

    // MARK: - Logger

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "smart-scheduler")

    // MARK: - State

    /// Timestamps of recently sent notifications.
    private var recentNotifications: [Date] = []

    /// Maximum notifications before throttling.
    private let maxNotificationsPerHour: Int

    // MARK: - Initialization

    init(maxNotificationsPerHour: Int = 3) {
        self.maxNotificationsPerHour = maxNotificationsPerHour
    }

    // MARK: - Optimal Scheduling

    /// Finds the next optimal notification time based on user patterns.
    ///
    /// Considers:
    /// - User's peak engagement hours (from `TimePatternData`)
    /// - Quiet hours (user preference)
    /// - Frequency throttling
    ///
    /// - Parameters:
    ///   - patterns: User's temporal engagement patterns.
    ///   - preferences: User's notification preferences.
    /// - Returns: The next optimal notification time, or nil if throttled.
    func nextOptimalSlot(
        patterns: TimePatternData?,
        preferences: NotificationPreferences
    ) -> Date? {
        guard preferences.smartTimingEnabled else {
            return .now // No smart timing — deliver immediately
        }

        // Check throttling
        pruneOldNotifications()
        guard recentNotifications.count < maxNotificationsPerHour else {
            log.debug("Notification throttled — \(self.recentNotifications.count) sent in last hour")
            return nil
        }

        // Check quiet hours
        if isInQuietHours(preferences: preferences) {
            return nextQuietHoursEnd(preferences: preferences)
        }

        // If we have patterns, find the next peak hour
        if let patterns, !patterns.hourlyDistribution.isEmpty {
            return findNextPeakHour(patterns: patterns, preferences: preferences)
        }

        // No patterns available — deliver now
        return .now
    }

    /// Records a notification as sent for throttling purposes.
    func recordNotificationSent() {
        recentNotifications.append(.now)
        pruneOldNotifications()
    }

    // MARK: - Quiet Hours

    /// Whether the current time falls within quiet hours.
    func isInQuietHours(preferences: NotificationPreferences) -> Bool {
        guard preferences.quietHoursEnabled else { return false }

        let calendar = Calendar.current
        let now = Date.now
        let currentHour = calendar.component(.hour, from: now)
        let currentMinute = calendar.component(.minute, from: now)
        let currentTime = currentHour * 60 + currentMinute

        let startTime = preferences.quietHoursStart.hour * 60 + preferences.quietHoursStart.minute
        let endTime = preferences.quietHoursEnd.hour * 60 + preferences.quietHoursEnd.minute

        if startTime <= endTime {
            // Same-day range (e.g., 9:00–17:00)
            return currentTime >= startTime && currentTime < endTime
        } else {
            // Overnight range (e.g., 22:00–07:00)
            return currentTime >= startTime || currentTime < endTime
        }
    }

    /// Returns the time when quiet hours end.
    func nextQuietHoursEnd(preferences: NotificationPreferences) -> Date? {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: .now)
        components.hour = preferences.quietHoursEnd.hour
        components.minute = preferences.quietHoursEnd.minute

        guard let endTime = calendar.date(from: components) else { return nil }

        // If end time is in the past (overnight quiet hours), add a day
        if endTime <= .now {
            return calendar.date(byAdding: .day, value: 1, to: endTime)
        }

        return endTime
    }

    // MARK: - Peak Hour Detection

    /// Finds the next peak engagement hour from user patterns.
    private func findNextPeakHour(
        patterns: TimePatternData,
        preferences: NotificationPreferences
    ) -> Date? {
        let calendar = Calendar.current
        let currentHour = calendar.component(.hour, from: .now)

        // Sort hours by engagement level (descending)
        let sortedHours = patterns.hourlyDistribution
            .enumerated()
            .sorted { $0.element > $1.element }
            .map(\.offset)

        // Find the next peak hour that's:
        // 1. In the future (or at most 1 hour from now)
        // 2. Not in quiet hours
        for peakHour in sortedHours {
            // Calculate when this hour next occurs
            var components = calendar.dateComponents([.year, .month, .day], from: .now)
            components.hour = peakHour
            components.minute = 0

            guard var peakDate = calendar.date(from: components) else { continue }

            // If this hour is in the past, move to tomorrow
            if peakHour <= currentHour {
                guard let nextDay = calendar.date(byAdding: .day, value: 1, to: peakDate) else {
                    continue
                }
                peakDate = nextDay
            }

            // Check if it's not in quiet hours
            let tempPrefs = preferences
            let peakTimeHour = calendar.component(.hour, from: peakDate)
            let peakTimeMinute = calendar.component(.minute, from: peakDate)
            let peakTime = peakTimeHour * 60 + peakTimeMinute

            if tempPrefs.quietHoursEnabled {
                let startTime = tempPrefs.quietHoursStart.hour * 60 + tempPrefs.quietHoursStart.minute
                let endTime = tempPrefs.quietHoursEnd.hour * 60 + tempPrefs.quietHoursEnd.minute

                let isInQuiet: Bool
                if startTime <= endTime {
                    isInQuiet = peakTime >= startTime && peakTime < endTime
                } else {
                    isInQuiet = peakTime >= startTime || peakTime < endTime
                }

                if isInQuiet { continue }
            }

            return peakDate
        }

        // No suitable peak found — deliver at quiet hours end
        return nextQuietHoursEnd(preferences: preferences) ?? .now
    }

    // MARK: - Throttling

    private func pruneOldNotifications() {
        let oneHourAgo = Date.now.addingTimeInterval(-3600)
        recentNotifications = recentNotifications.filter { $0 > oneHourAgo }
    }
}

// MARK: - Notification Preferences

/// User preferences for notification behavior.
///
/// Persisted via `UserDefaults` through `NotificationsViewModel`.
struct NotificationPreferences: Sendable {

    /// Whether smart timing is enabled.
    var smartTimingEnabled: Bool = false

    /// Whether quiet hours are active.
    var quietHoursEnabled: Bool = true

    /// Quiet hours start time.
    var quietHoursStart: HourMinute = HourMinute(hour: 22, minute: 0)

    /// Quiet hours end time.
    var quietHoursEnd: HourMinute = HourMinute(hour: 7, minute: 0)

    /// Whether breaking news alerts are enabled.
    var breakingNewsEnabled: Bool = true

    /// Notification frequency level.
    var frequency: NotificationFrequency = .medium
}

/// Simple hour:minute representation.
struct HourMinute: Sendable, Codable, Equatable {
    let hour: Int
    let minute: Int
}

/// Notification frequency levels.
enum NotificationFrequency: String, Sendable, CaseIterable, Codable {
    case low       // 1–2 per day
    case medium    // 3–5 per day
    case high      // 5–8 per day

    var displayName: String {
        switch self {
        case .low: "Low (1–2/day)"
        case .medium: "Medium (3–5/day)"
        case .high: "High (5–8/day)"
        }
    }
}
