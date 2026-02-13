//
//  VoiceBriefingService.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import AVFoundation
import Foundation
import Observation
import os.log

// MARK: - Playback Speed

/// Available playback speed options for voice briefing.
enum PlaybackSpeed: Float, CaseIterable, Sendable {
    case slow     = 0.42
    case normal   = 0.50
    case fast     = 0.55
    case fastest  = 0.62
    case double   = 0.70

    /// Human-readable label for the speed.
    var label: String {
        switch self {
        case .slow:    "0.8×"
        case .normal:  "1×"
        case .fast:    "1.25×"
        case .fastest: "1.5×"
        case .double:  "2×"
        }
    }
}

// MARK: - Voice Briefing Service

/// Service wrapping `AVSpeechSynthesizer` for text-to-speech
/// playback of the morning briefing.
///
/// Provides play/pause/resume/stop/skip controls and speed
/// adjustment. Configures background audio via `AVAudioSession`.
///
/// Usage:
/// ```swift
/// let service = VoiceBriefingService()
/// service.play(briefing: morningBriefing)
/// service.setSpeed(.fast)
/// service.pause()
/// ```
///
/// - SeeAlso: `VoiceBriefingPlayerView` for the player UI
/// - SeeAlso: `MorningBriefingBanner` for the "Listen" integration
@Observable
@MainActor
final class VoiceBriefingService: NSObject {

    // MARK: - State

    /// Whether speech is currently being synthesized.
    private(set) var isPlaying = false

    /// Whether playback is paused.
    private(set) var isPaused = false

    /// Estimated playback progress (0.0 to 1.0).
    private(set) var progress: Double = 0.0

    /// The current playback speed.
    private(set) var currentSpeed: PlaybackSpeed = .normal

    /// Title of the current section being read.
    private(set) var currentSectionTitle: String = ""

    /// Title of the content currently being played (for MiniAudioPlayerBar display).
    private(set) var currentContentTitle: String = ""

    // MARK: - Private

    private let synthesizer = AVSpeechSynthesizer()
    private var sections: [(title: String, text: String)] = []
    private var currentSectionIndex = 0
    private var totalCharacters = 0
    private var spokenCharacters = 0

    /// The identifier of the user-selected voice, or nil for system default.
    private var selectedVoiceIdentifier: String?

    /// Monotonic generation counter. Incremented on `stop()` to invalidate
    /// stale `AVSpeechSynthesizerDelegate` callbacks that were dispatched
    /// before the user stopped/restarted playback.
    private var generation: Int = 0

    // MARK: - Initialization

    override init() {
        super.init()
        synthesizer.delegate = self
    }

    // MARK: - Audio Session

    /// Whether the audio session has been configured.
    private var audioSessionConfigured = false

    /// Configures the audio session for playback, enabling
    /// background audio support. Only runs once per lifetime.
    private func configureAudioSessionIfNeeded() {
        guard !audioSessionConfigured else { return }
        audioSessionConfigured = true

        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback,
                mode: .default,
                options: [.duckOthers]
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            Logger.app.error(
                "Voice briefing: failed to configure audio session: \(error.localizedDescription)"
            )
        }
    }

    // MARK: - Playback Controls

    /// Begins playing the morning briefing.
    ///
    /// Breaks the briefing into sections (greeting, summary,
    /// themes, outlook) and speaks them sequentially.
    ///
    /// - Parameter briefing: The morning briefing data to read.
    func play(briefing: MorningBriefing) {
        stop()
        configureAudioSessionIfNeeded()

        // Build sections from briefing
        sections = buildSections(from: briefing)
        totalCharacters = sections.reduce(0) { $0 + $1.text.count }
        spokenCharacters = 0
        currentSectionIndex = 0
        currentContentTitle = "Morning Briefing"

        guard !sections.isEmpty else { return }

        speakCurrentSection()
        isPlaying = true
        isPaused = false
        HermesDesign.Haptic.light()
    }

    /// Speaks arbitrary text content (for ContentActionBar "Listen").
    ///
    /// Wraps the text into a single section and plays it.
    ///
    /// - Parameters:
    ///   - text: The text to speak.
    ///   - title: The title to display in the mini player bar.
    func speakText(_ text: String, title: String) {
        stop()
        configureAudioSessionIfNeeded()

        sections = [(title: title, text: text)]
        totalCharacters = text.count
        spokenCharacters = 0
        currentSectionIndex = 0
        currentContentTitle = title

        guard !text.isEmpty else { return }

        speakCurrentSection()
        isPlaying = true
        isPaused = false
        HermesDesign.Haptic.light()
    }

    /// Pauses the current speech.
    func pause() {
        guard isPlaying, !isPaused else { return }
        synthesizer.pauseSpeaking(at: .immediate)
        isPlaying = false
        isPaused = true
    }

    /// Resumes paused speech.
    func resume() {
        guard isPaused else { return }
        synthesizer.continueSpeaking()
        isPlaying = true
        isPaused = false
    }

    /// Stops all speech and resets state.
    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        isPlaying = false
        isPaused = false
        progress = 0.0
        currentSectionIndex = 0
        spokenCharacters = 0
        sections = []
        currentSectionTitle = ""
        currentContentTitle = ""
        generation += 1  // Invalidate in-flight delegate callbacks
    }

    /// Skips to the next section.
    func skip() {
        guard !sections.isEmpty,
              currentSectionIndex < sections.count,
              currentSectionIndex < sections.count - 1 else {
            stop()
            return
        }

        // Account for skipped section characters
        spokenCharacters += sections[currentSectionIndex].text.count
        currentSectionIndex += 1

        synthesizer.stopSpeaking(at: .immediate)
        speakCurrentSection()
        HermesDesign.Haptic.selection()
    }

    /// Cycles through playback speeds.
    func cycleSpeed() {
        let allSpeeds = PlaybackSpeed.allCases
        guard let currentIndex = allSpeeds.firstIndex(of: currentSpeed) else { return }
        let nextIndex = (currentIndex + 1) % allSpeeds.count
        currentSpeed = allSpeeds[nextIndex]

        // If currently playing, restart section with new speed
        if isPlaying {
            let wasPlaying = isPlaying
            synthesizer.stopSpeaking(at: .immediate)
            if wasPlaying {
                speakCurrentSection()
            }
        }

        HermesDesign.Haptic.selection()
    }

    /// Sets a specific playback speed.
    func setSpeed(_ speed: PlaybackSpeed) {
        currentSpeed = speed
    }

    // MARK: - Section Building

    /// Decomposes a `MorningBriefing` into ordered speech sections.
    private func buildSections(from briefing: MorningBriefing) -> [(title: String, text: String)] {
        var result: [(title: String, text: String)] = []

        // Greeting
        result.append((
            title: "Greeting",
            text: "\(briefing.greeting). \(briefing.date)."
        ))

        // Executive Summary
        result.append((
            title: "Executive Summary",
            text: stripMarkdown(briefing.executiveSummary)
        ))

        // Themes
        for theme in briefing.themes {
            result.append((
                title: stripMarkdown(theme.name),
                text: "\(stripMarkdown(theme.name)). \(stripMarkdown(theme.summary))"
            ))
        }

        // Strategic Outlook
        result.append((
            title: "Strategic Outlook",
            text: stripMarkdown(briefing.strategicOutlook)
        ))

        return result
    }

    /// Strips common markdown formatting markers from AI-generated text
    /// so the speech synthesizer reads natural prose, not raw markup.
    private func stripMarkdown(_ text: String) -> String {
        text
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "__", with: "")
            .replacingOccurrences(of: "~~", with: "")
            .replacingOccurrences(of: "###", with: "")
            .replacingOccurrences(of: "##", with: "")
            .replacingOccurrences(of: "# ", with: "")
    }

    // MARK: - Speaking

    /// Speaks the section at `currentSectionIndex`.
    private func speakCurrentSection() {
        guard currentSectionIndex < sections.count else {
            stop()
            return
        }

        let section = sections[currentSectionIndex]
        currentSectionTitle = section.title

        let utterance = AVSpeechUtterance(string: section.text)
        utterance.rate = currentSpeed.rawValue
        utterance.pitchMultiplier = 1.0
        utterance.preUtteranceDelay = 0.2
        utterance.postUtteranceDelay = 0.3

        // Use selected voice, or fall back to enhanced quality en-US
        if let voiceId = selectedVoiceIdentifier,
           let voice = AVSpeechSynthesisVoice(identifier: voiceId) {
            utterance.voice = voice
        } else if let voice = AVSpeechSynthesisVoice(language: "en-US") {
            utterance.voice = voice
        }

        synthesizer.speak(utterance)
    }

    // MARK: - Voice Selection

    /// Sets the voice used for speech synthesis.
    ///
    /// - Parameter identifier: The `AVSpeechSynthesisVoice.identifier`
    ///   string, or `nil` to reset to system default.
    func setVoice(_ identifier: String?) {
        selectedVoiceIdentifier = identifier
    }

    /// Returns available high-quality voices for English.
    ///
    /// Filters the system voice list to English-language voices,
    /// prioritizing enhanced/premium quality when available.
    func availableVoices() -> [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") }
            .sorted { v1, v2 in
                // Sort by quality (premium first), then by name
                if v1.quality.rawValue != v2.quality.rawValue {
                    return v1.quality.rawValue > v2.quality.rawValue
                }
                return v1.name < v2.name
            }
    }
}

// MARK: - AVSpeechSynthesizerDelegate

extension VoiceBriefingService: AVSpeechSynthesizerDelegate {

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        Task { @MainActor in
            // Capture generation at dispatch time. If stop() was called
            // between the delegate firing and this Task executing,
            // generation will have incremented.
            let expectedGeneration = generation

            // Guard against stop() having cleared the sections array
            // while this Task was pending dispatch to MainActor.
            guard !sections.isEmpty,
                  currentSectionIndex < sections.count else {
                // State was reset — nothing to advance.
                if isPlaying { stop() }
                return
            }

            // Verify generation hasn't changed during our execution
            guard expectedGeneration == generation else { return }

            spokenCharacters += sections[currentSectionIndex].text.count
            currentSectionIndex += 1

            if currentSectionIndex < sections.count {
                speakCurrentSection()
            } else {
                stop()
            }
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        willSpeakRangeOfSpeechString characterRange: NSRange,
        utterance: AVSpeechUtterance
    ) {
        Task { @MainActor in
            guard totalCharacters > 0, !sections.isEmpty else { return }
            let currentProgress = Double(spokenCharacters + characterRange.location + characterRange.length)
                / Double(totalCharacters)
            progress = min(currentProgress, 1.0)
        }
    }
}
