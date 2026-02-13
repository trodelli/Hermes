//
//  NotificationsViewModel.swift
//  Hermes
//
//  Created for Phase 21: Advanced Notification Features.
//
//  ViewModel for advanced notification settings, managing
//  breaking news, quiet hours, frequency, and smart timing
//  preferences. Persists all preferences via UserDefaults.
//
//  - SeeAlso: `NotificationSettingsView` for the UI
//  - SeeAlso: `SmartNotificationScheduler` for scheduling logic
//  - SeeAlso: `BreakingNewsDetector` for detection logic

import Foundation
import os.log

// MARK: - Notifications ViewModel

/// Manages advanced notification preferences for Settings.
///
/// Persists all preferences to `UserDefaults` and provides
/// a clean interface for the notification settings UI.
@MainActor
@Observable
final class NotificationsViewModel {

    // MARK: - UserDefaults Keys

    private enum Keys {
        static let breakingNewsEnabled = "hermes.notifications.breakingNews"
        static let smartTimingEnabled = "hermes.notifications.smartTiming"
        static let quietHoursEnabled = "hermes.notifications.quietHours"
        static let quietHoursStartHour = "hermes.notifications.quietHoursStartHour"
        static let quietHoursStartMinute = "hermes.notifications.quietHoursStartMinute"
        static let quietHoursEndHour = "hermes.notifications.quietHoursEndHour"
        static let quietHoursEndMinute = "hermes.notifications.quietHoursEndMinute"
        static let frequency = "hermes.notifications.frequency"
    }

    // MARK: - Published State

    /// Whether breaking news alerts are enabled.
    var breakingNewsEnabled: Bool {
        didSet { save(breakingNewsEnabled, for: Keys.breakingNewsEnabled) }
    }

    /// Whether smart timing (peak-hour scheduling) is active.
    var smartTimingEnabled: Bool {
        didSet { save(smartTimingEnabled, for: Keys.smartTimingEnabled) }
    }

    /// Whether quiet hours are enforced.
    var quietHoursEnabled: Bool {
        didSet { save(quietHoursEnabled, for: Keys.quietHoursEnabled) }
    }

    /// Quiet hours start time.
    var quietHoursStart: Date {
        didSet {
            let components = Calendar.current.dateComponents([.hour, .minute], from: quietHoursStart)
            save(components.hour ?? 22, for: Keys.quietHoursStartHour)
            save(components.minute ?? 0, for: Keys.quietHoursStartMinute)
        }
    }

    /// Quiet hours end time.
    var quietHoursEnd: Date {
        didSet {
            let components = Calendar.current.dateComponents([.hour, .minute], from: quietHoursEnd)
            save(components.hour ?? 7, for: Keys.quietHoursEndHour)
            save(components.minute ?? 0, for: Keys.quietHoursEndMinute)
        }
    }

    /// Notification frequency level.
    var frequency: NotificationFrequency {
        didSet { save(frequency.rawValue, for: Keys.frequency) }
    }

    // MARK: - Logger

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "notifications-vm")

    // MARK: - Initialization

    init() {
        let defaults = UserDefaults.standard

        self.breakingNewsEnabled = defaults.object(forKey: Keys.breakingNewsEnabled) as? Bool ?? true
        self.smartTimingEnabled = defaults.object(forKey: Keys.smartTimingEnabled) as? Bool ?? false
        self.quietHoursEnabled = defaults.object(forKey: Keys.quietHoursEnabled) as? Bool ?? true
        self.frequency = NotificationFrequency(
            rawValue: defaults.string(forKey: Keys.frequency) ?? ""
        ) ?? .medium

        // Load quiet hours times
        let startHour = defaults.object(forKey: Keys.quietHoursStartHour) as? Int ?? 22
        let startMinute = defaults.object(forKey: Keys.quietHoursStartMinute) as? Int ?? 0
        let endHour = defaults.object(forKey: Keys.quietHoursEndHour) as? Int ?? 7
        let endMinute = defaults.object(forKey: Keys.quietHoursEndMinute) as? Int ?? 0

        let calendar = Calendar.current
        var startComponents = DateComponents()
        startComponents.hour = startHour
        startComponents.minute = startMinute
        self.quietHoursStart = calendar.date(from: startComponents) ?? .now

        var endComponents = DateComponents()
        endComponents.hour = endHour
        endComponents.minute = endMinute
        self.quietHoursEnd = calendar.date(from: endComponents) ?? .now
    }

    // MARK: - Preference Object

    /// Returns the current preferences as a `NotificationPreferences` struct.
    func currentPreferences() -> NotificationPreferences {
        let calendar = Calendar.current
        let startComponents = calendar.dateComponents([.hour, .minute], from: quietHoursStart)
        let endComponents = calendar.dateComponents([.hour, .minute], from: quietHoursEnd)

        return NotificationPreferences(
            smartTimingEnabled: smartTimingEnabled,
            quietHoursEnabled: quietHoursEnabled,
            quietHoursStart: HourMinute(
                hour: startComponents.hour ?? 22,
                minute: startComponents.minute ?? 0
            ),
            quietHoursEnd: HourMinute(
                hour: endComponents.hour ?? 7,
                minute: endComponents.minute ?? 0
            ),
            breakingNewsEnabled: breakingNewsEnabled,
            frequency: frequency
        )
    }

    // MARK: - Persistence

    private func save(_ value: Any, for key: String) {
        UserDefaults.standard.set(value, forKey: key)
    }
}
