//
//  Date+Extensions.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation

extension Date {

    // MARK: - Time-of-Day Greeting

    /// Returns a time-appropriate greeting for the morning briefing banner.
    ///
    /// - "Good Morning" (5:00–11:59)
    /// - "Good Afternoon" (12:00–16:59)
    /// - "Good Evening" (17:00–4:59)
    var greeting: String {
        let hour = Calendar.current.component(.hour, from: self)
        switch hour {
        case 5..<12:
            return "Good Morning"
        case 12..<17:
            return "Good Afternoon"
        default:
            return "Good Evening"
        }
    }

    // MARK: - Relative Date Headers

    /// Returns a human-readable date header for content grouping.
    ///
    /// - "Today" for today's date
    /// - "Yesterday" for yesterday's date
    /// - "Monday, February 3" for older dates
    var relativeHeader: String {
        let calendar = Calendar.current

        if calendar.isDateInToday(self) {
            return "Today"
        } else if calendar.isDateInYesterday(self) {
            return "Yesterday"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "EEEE, MMMM d"
            return formatter.string(from: self)
        }
    }

    // MARK: - Formatted Date Strings

    /// Short date format: "Feb 8, 2026"
    var shortFormatted: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: self)
    }

    /// Full date format for briefing banner: "February 8, 2026"
    var fullFormatted: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM d, yyyy"
        return formatter.string(from: self)
    }

    /// Relative time format: "2h ago", "3d ago"
    var relativeFormatted: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: self, relativeTo: .now)
    }

    // MARK: - Date Comparison Helpers

    /// Returns the number of days since this date.
    var daysSinceNow: Int {
        Calendar.current.dateComponents([.day], from: self, to: .now).day ?? 0
    }

    /// Whether this date is within the specified number of days from now.
    func isWithinDays(_ days: Int) -> Bool {
        daysSinceNow <= days
    }
}
