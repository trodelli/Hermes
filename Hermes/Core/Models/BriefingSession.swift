//
//  BriefingSession.swift
//  Hermes
//
//  Created on 10/02/2026.
//
//  Purpose: Time-of-day briefing session model for contextual
//  intelligence delivery — morning preview, afternoon update,
//  evening recap.
//

import Foundation

// MARK: - Briefing Session

/// Represents the three daily briefing windows.
///
/// Each session tailors the AI-generated briefing to the time of day,
/// providing contextually relevant intelligence:
/// - **Morning:** Preview the day, overnight developments, market opens
/// - **Afternoon:** Midday momentum, breaking developments, market movement
/// - **Evening:** Day recap, overnight positioning, next-day outlook
///
/// Sessions are cached independently — each generates at most once per day
/// unless the user explicitly refreshes.
///
/// - SeeAlso: `BriefingPrompt` for prompt construction
/// - SeeAlso: `HomeViewModel` for briefing orchestration
enum BriefingSession: String, Sendable, CaseIterable {
    case morning
    case afternoon
    case evening

    // MARK: - Factory

    /// Determines the current briefing session from the hour of day.
    ///
    /// - Morning: 00:00–11:59
    /// - Afternoon: 12:00–16:59
    /// - Evening: 17:00–23:59
    static var current: BriefingSession {
        let hour = Calendar.current.component(.hour, from: Date.now)
        switch hour {
        case 0..<12: return .morning
        case 12..<17: return .afternoon
        default: return .evening
        }
    }

    // MARK: - Display

    /// Greeting text for the briefing banner.
    var greeting: String {
        switch self {
        case .morning: return "Good Morning"
        case .afternoon: return "Good Afternoon"
        case .evening: return "Good Evening"
        }
    }

    /// Emoji indicator for the session.
    var icon: String {
        switch self {
        case .morning: return "sunrise"
        case .afternoon: return "sun.max"
        case .evening: return "moon.stars"
        }
    }

    /// Human-readable session label.
    var displayName: String {
        rawValue.capitalized
    }

    // MARK: - Prompt Context

    /// Describes the focus and tone for this session's briefing.
    ///
    /// Injected into the `BriefingPrompt` to guide Claude's output
    /// toward session-appropriate content.
    var focusDescription: String {
        switch self {
        case .morning:
            return """
            SESSION: Morning Briefing
            FOCUS: Preview the day ahead. Summarize overnight developments, \
            pre-market signals, and what to watch today. Emphasize actionable \
            intelligence for the morning's decisions.
            TONE: Forward-looking, energized, strategic.
            """
        case .afternoon:
            return """
            SESSION: Afternoon Update
            FOCUS: Midday momentum report. Cover breaking developments since \
            this morning, intraday market movements, and emerging themes. \
            Highlight anything that changed the morning narrative.
            TONE: Dynamic, decisive, real-time.
            """
        case .evening:
            return """
            SESSION: Evening Recap
            FOCUS: Day-in-review. Summarize the day's key developments, \
            closing market positions, and after-hours signals. Provide \
            overnight positioning guidance and tomorrow's outlook.
            TONE: Reflective, comprehensive, forward-positioning.
            """
        }
    }

    // MARK: - Caching

    /// UserDefaults cache key for this session's last generation date.
    var cacheKey: String {
        "hermes.briefing.\(rawValue).date"
    }

    /// UserDefaults cache key for this session's cached briefing JSON.
    var cachedBriefingKey: String {
        "hermes.briefing.\(rawValue).content"
    }

    /// Whether a cached briefing for this session exists and is from today.
    var hasCachedBriefingToday: Bool {
        guard let lastDate = UserDefaults.standard.object(forKey: cacheKey) as? Date else {
            return false
        }
        return Calendar.current.isDateInToday(lastDate)
    }

    /// Stores a briefing's JSON data for this session.
    func cacheBriefing(_ jsonData: Data) {
        UserDefaults.standard.set(jsonData, forKey: cachedBriefingKey)
        UserDefaults.standard.set(Date.now, forKey: cacheKey)
    }

    /// Retrieves the cached briefing JSON, if available, fresh (same day),
    /// and within the 12-hour staleness window.
    func cachedBriefingData() -> Data? {
        guard hasCachedBriefingToday,
              let lastDate = UserDefaults.standard.object(forKey: cacheKey) as? Date,
              Date.now.timeIntervalSince(lastDate) < 12 * 60 * 60
        else { return nil }
        return UserDefaults.standard.data(forKey: cachedBriefingKey)
    }

    /// Clears the cached briefing for this session (used on explicit refresh).
    func clearCache() {
        UserDefaults.standard.removeObject(forKey: cacheKey)
        UserDefaults.standard.removeObject(forKey: cachedBriefingKey)
    }
}
