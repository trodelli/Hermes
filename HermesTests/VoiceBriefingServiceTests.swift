//
//  VoiceBriefingServiceTests.swift
//  HermesTests
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Voice Briefing Service Tests

/// Tests for `VoiceBriefingService` and related types.
///
/// ⚠️ Tests that call `play()` are excluded because
/// `AVAudioSession.setActive(true)` crashes the simulator
/// test runner and cascades across the entire suite. Those
/// scenarios should be verified via manual/UI testing or
/// a dedicated integration test target with audio entitlements.
///
/// These tests cover:
/// - PlaybackSpeed enum (cases, values, labels, ordering)
/// - MorningBriefing model structure and conformances
/// - Service initial state and speed management
@MainActor
struct VoiceBriefingServiceTests {

    // MARK: - Helpers

    private func makeBriefing(
        themeCount: Int = 2
    ) -> MorningBriefing {
        let themes = (0..<themeCount).map { i in
            MorningBriefing.Theme(
                name: "Theme \(i + 1)",
                summary: "Summary for theme \(i + 1).",
                sentiment: "neutral"
            )
        }

        return MorningBriefing(
            greeting: "Good morning, Thomas",
            date: "Sunday, February 9, 2026",
            executiveSummary: "Markets are moving. Technology sector leads.",
            themes: themes,
            strategicOutlook: "The outlook remains cautiously optimistic."
        )
    }

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - PlaybackSpeed Enum
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    @Test("PlaybackSpeed has 5 cases")
    func playbackSpeedCaseCount() {
        #expect(PlaybackSpeed.allCases.count == 5)
    }

    @Test("PlaybackSpeed raw values are ascending")
    func playbackSpeedAscending() {
        let speeds = PlaybackSpeed.allCases
        for i in 1..<speeds.count {
            #expect(
                speeds[i].rawValue > speeds[i - 1].rawValue,
                "\(speeds[i]) should be faster than \(speeds[i - 1])"
            )
        }
    }

    @Test("PlaybackSpeed labels are correct")
    func playbackSpeedLabels() {
        #expect(PlaybackSpeed.slow.label == "0.8×")
        #expect(PlaybackSpeed.normal.label == "1×")
        #expect(PlaybackSpeed.fast.label == "1.25×")
        #expect(PlaybackSpeed.fastest.label == "1.5×")
        #expect(PlaybackSpeed.double.label == "2×")
    }

    @Test("PlaybackSpeed raw values are in valid AVSpeech range (0..1)")
    func playbackSpeedInRange() {
        for speed in PlaybackSpeed.allCases {
            #expect(speed.rawValue > 0.0, "\(speed) rate should be positive")
            #expect(speed.rawValue <= 1.0, "\(speed) rate should be ≤ 1.0")
        }
    }

    @Test("PlaybackSpeed labels contain the × symbol")
    func playbackSpeedLabelFormat() {
        for speed in PlaybackSpeed.allCases {
            #expect(speed.label.contains("×"), "Label '\(speed.label)' should contain ×")
        }
    }

    @Test("PlaybackSpeed order is slow→normal→fast→fastest→double")
    func playbackSpeedOrder() {
        let expected: [PlaybackSpeed] = [.slow, .normal, .fast, .fastest, .double]
        #expect(PlaybackSpeed.allCases == expected)
    }

    @Test("PlaybackSpeed normal is the default (index 1)")
    func playbackSpeedNormalIsDefault() {
        #expect(PlaybackSpeed.allCases[1] == .normal)
    }

    @Test("PlaybackSpeed slow label starts with 0")
    func slowLabelFormat() {
        #expect(PlaybackSpeed.slow.label.hasPrefix("0"))
    }

    @Test("PlaybackSpeed fastest is under 1.0 rate value")
    func fastestUnder1() {
        #expect(PlaybackSpeed.fastest.rawValue < 1.0)
    }

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - MorningBriefing Model
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    @Test("MorningBriefing stores all properties")
    func morningBriefingProperties() {
        let briefing = makeBriefing(themeCount: 3)
        #expect(briefing.greeting == "Good morning, Thomas")
        #expect(briefing.date == "Sunday, February 9, 2026")
        #expect(briefing.executiveSummary.contains("Markets"))
        #expect(briefing.themes.count == 3)
        #expect(briefing.strategicOutlook.contains("optimistic"))
    }

    @Test("MorningBriefing.Theme has unique IDs")
    func themeUniqueIDs() {
        let briefing = makeBriefing(themeCount: 5)
        let ids = Set(briefing.themes.map(\.id))
        #expect(ids.count == 5, "All theme IDs should be unique")
    }

    @Test("MorningBriefing.Theme stores name, summary, sentiment")
    func themeProperties() {
        let theme = MorningBriefing.Theme(
            name: "AI Regulation",
            summary: "New frameworks emerging.",
            sentiment: "cautious"
        )
        #expect(theme.name == "AI Regulation")
        #expect(theme.summary == "New frameworks emerging.")
        #expect(theme.sentiment == "cautious")
    }

    @Test("MorningBriefing with 0 themes has empty array")
    func emptyThemes() {
        let briefing = makeBriefing(themeCount: 0)
        #expect(briefing.themes.isEmpty)
    }

    @Test("MorningBriefing.Theme conforms to Identifiable")
    func themeIdentifiable() {
        let theme = MorningBriefing.Theme(
            name: "Test",
            summary: "Summary",
            sentiment: "positive"
        )
        let _ = theme.id // Verifies Identifiable conformance
    }

    @Test("MorningBriefing conforms to Sendable")
    func briefingSendable() {
        let briefing = makeBriefing()
        Task { @Sendable in
            let _ = briefing.greeting
        }
    }

    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
    // MARK: - Service State (no play() calls)
    // ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

    @Test("VoiceBriefingService initializes in idle state")
    func initialState() {
        let service = VoiceBriefingService()
        #expect(service.isPlaying == false)
        #expect(service.isPaused == false)
        #expect(service.progress == 0.0)
        #expect(service.currentSpeed == .normal)
        #expect(service.currentSectionTitle.isEmpty)
    }

    @Test("setSpeed updates current speed without playback")
    func setSpeedUpdates() {
        let service = VoiceBriefingService()
        service.setSpeed(.fast)
        #expect(service.currentSpeed == .fast)

        service.setSpeed(.slow)
        #expect(service.currentSpeed == .slow)
    }

    @Test("cycleSpeed cycles through all speeds in order")
    func cycleSpeedOrder() {
        let service = VoiceBriefingService()
        #expect(service.currentSpeed == .normal)

        service.cycleSpeed()
        #expect(service.currentSpeed == .fast)

        service.cycleSpeed()
        #expect(service.currentSpeed == .fastest)

        service.cycleSpeed()
        #expect(service.currentSpeed == .double)

        service.cycleSpeed()
        #expect(service.currentSpeed == .slow)

        service.cycleSpeed()
        #expect(service.currentSpeed == .normal, "Should wrap back to normal")
    }

    @Test("stop on idle service is safe")
    func stopOnIdleSafe() {
        let service = VoiceBriefingService()
        service.stop()
        #expect(service.isPlaying == false)
    }

    @Test("pause when not playing is a no-op")
    func pauseWhenNotPlaying() {
        let service = VoiceBriefingService()
        service.pause()
        #expect(service.isPaused == false)
    }

    @Test("resume when not paused is a no-op")
    func resumeWhenNotPaused() {
        let service = VoiceBriefingService()
        service.resume()
        #expect(service.isPlaying == false)
    }

    @Test("Progress starts at 0")
    func progressStartsAtZero() {
        let service = VoiceBriefingService()
        #expect(service.progress == 0.0)
    }
}
