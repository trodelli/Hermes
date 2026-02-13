//
//  VoiceSettingsView.swift
//  Hermes
//
//  Phase 5, Task 5.2: Voice & Audio Settings
//
//  Provides configuration for voice playback: voice selection with
//  preview, gender filter, and default playback speed. Accessed from
//  the Settings screen under "Voice & Audio."
//
//  - SeeAlso: `VoiceBriefingService` for the underlying speech engine
//  - SeeAlso: `SettingsView` for navigation entry point

import SwiftUI
import AVFoundation

// MARK: - Voice Settings View

/// Configuration screen for voice playback preferences.
///
/// Sections:
/// - **Default Speed** — Picker for the default playback speed
/// - **Voice Selection** — List of available system voices with preview
/// - **Gender Filter** — Filter voices by gender
struct VoiceSettingsView: View {

    // MARK: - Properties

    @Environment(VoiceBriefingService.self) private var voiceService
    @State private var selectedSpeed: PlaybackSpeed = .normal
    @State private var genderFilter: GenderFilter = .all
    @State private var selectedVoiceId: String?
    @State private var previewingVoiceId: String?

    // MARK: - Gender Filter

    enum GenderFilter: String, CaseIterable {
        case all = "All"
        case female = "Female"
        case male = "Male"
    }

    // MARK: - Body

    var body: some View {
        List {
            // Default Speed
            Section {
                Picker("Default Speed", selection: $selectedSpeed) {
                    ForEach(PlaybackSpeed.allCases, id: \.rawValue) { speed in
                        Text(speed.label).tag(speed)
                    }
                }
                .onChange(of: selectedSpeed) { _, newSpeed in
                    voiceService.setSpeed(newSpeed)
                    HermesDesign.Haptic.selection()
                }
            } header: {
                Text("Playback Speed")
            } footer: {
                Text("Sets the default speed for all voice playback.")
            }

            // Gender Filter
            Section {
                Picker("Filter", selection: $genderFilter) {
                    ForEach(GenderFilter.allCases, id: \.rawValue) { filter in
                        Text(filter.rawValue).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Voice Filter")
            }

            // Voice List
            Section {
                ForEach(filteredVoices, id: \.identifier) { voice in
                    voiceRow(voice)
                }
            } header: {
                Text("Available Voices")
            } footer: {
                Text("Select a voice for text-to-speech playback. Premium voices offer higher quality.")
            }
        }
        .navigationTitle("Voice & Audio")
        .onAppear {
            selectedSpeed = voiceService.currentSpeed
        }
    }

    // MARK: - Voice Row

    private func voiceRow(_ voice: AVSpeechSynthesisVoice) -> some View {
        let isSelected = selectedVoiceId == voice.identifier

        return Button {
            selectedVoiceId = voice.identifier
            voiceService.setVoice(voice.identifier)
            HermesDesign.Haptic.selection()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: HermesDesign.Spacing.xs) {
                        Text(voice.name)
                            .font(.hermesBodySmall)
                            .foregroundStyle(.primary)

                        if voice.quality == .enhanced {
                            Text("Enhanced")
                                .font(.hermesCaptionSmall)
                                .fontWeight(.medium)
                                .foregroundStyle(Color.hermesAccent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule()
                                        .fill(Color.hermesAccent.opacity(0.12))
                                )
                        }
                    }

                    Text(voice.language)
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                // Preview button
                Button {
                    previewVoice(voice)
                } label: {
                    Image(systemName: previewingVoiceId == voice.identifier
                          ? "speaker.wave.3.fill" : "play.circle")
                        .font(.title3)
                        .foregroundStyle(Color.hermesAccent)
                }
                .buttonStyle(.plain)

                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.hermesAccent)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Filtered Voices

    private var filteredVoices: [AVSpeechSynthesisVoice] {
        let voices = voiceService.availableVoices()

        switch genderFilter {
        case .all:
            return voices
        case .female:
            return voices.filter { $0.gender == .female }
        case .male:
            return voices.filter { $0.gender == .male }
        }
    }

    // MARK: - Preview

    private func previewVoice(_ voice: AVSpeechSynthesisVoice) {
        previewingVoiceId = voice.identifier

        let utterance = AVSpeechUtterance(
            string: "Good morning. Here is your intelligence briefing."
        )
        utterance.voice = voice
        utterance.rate = selectedSpeed.rawValue

        let synthesizer = AVSpeechSynthesizer()
        synthesizer.speak(utterance)

        // Reset preview indicator after a delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            previewingVoiceId = nil
        }
    }
}

// MARK: - Previews

#Preview("Voice Settings") {
    NavigationStack {
        VoiceSettingsView()
    }
    .environment(VoiceBriefingService())
}
