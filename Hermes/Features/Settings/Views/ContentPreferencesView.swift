//
//  ContentPreferencesView.swift
//  Hermes
//
//  Created for Phase 15: Settings & Appearance.
//
//  Edit view for content consumption preferences: depth level,
//  notification tier, and voice briefing settings. Changes
//  sync to both `UserPersona` (SwiftData) and `AppState`.
//
//  - SeeAlso: `SettingsViewModel` for save operations

import SwiftUI
import SwiftData

// MARK: - Content Preferences View

struct ContentPreferencesView: View {

    // MARK: - Environment

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // MARK: - State

    @State private var viewModel: SettingsViewModel

    @State private var selectedDepth: DepthLevel = .standard
    @State private var selectedNotificationTier: NotificationTier = .standard
    @State private var voiceBriefingEnabled: Bool = false
    @State private var voiceBriefingSpeed: Double = 1.0
    @State private var hasChanges = false

    // MARK: - Initialization

    init(viewModel: SettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    // MARK: - Body

    var body: some View {
        Form {
            // Content Depth
            depthSection

            // Notification Tier
            notificationSection

            // Voice Briefing
            voiceBriefingSection
        }
        .navigationTitle("Content Preferences")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Save") {
                    saveChanges()
                }
                .fontWeight(.semibold)
                .disabled(!hasChanges)
            }
        }
        .onAppear {
            loadCurrentPreferences()
        }
    }

    // MARK: - Content Depth Section

    private var depthSection: some View {
        Section {
            Picker("Content Depth", selection: $selectedDepth) {
                ForEach(DepthLevel.allCases, id: \.self) { depth in
                    Text(depth.displayName).tag(depth)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedDepth) { hasChanges = true }

            // Description of current selection
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                Text(selectedDepth.descriptionText)
                    .font(.hermesCaption)
                    .foregroundStyle(.secondary)

                HStack(spacing: HermesDesign.Spacing.xs) {
                    Image(systemName: "text.word.spacing")
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.tertiary)
                    Text("\(selectedDepth.summaryWordRange.lowerBound)–\(selectedDepth.summaryWordRange.upperBound) words per summary")
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.top, HermesDesign.Spacing.xs)
        } header: {
            Text("Content Depth")
        } footer: {
            Text("Controls the length and detail of AI-generated summaries and analysis.")
        }
    }

    // MARK: - Notification Tier Section

    private var notificationSection: some View {
        Section {
            ForEach(NotificationTier.allCases, id: \.self) { tier in
                HStack {
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                        Text(tier.displayName)
                            .font(.hermesBodyStandard)

                        Text(tierDescription(tier))
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if selectedNotificationTier == tier {
                        Image(systemName: "checkmark")
                            .foregroundStyle(Color.hermesAccent)
                            .fontWeight(.semibold)
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    hermesWithAnimation(HermesDesign.Motion.quickSpring) {
                        selectedNotificationTier = tier
                        hasChanges = true
                        HermesDesign.Haptic.selection()
                    }
                }
            }
        } header: {
            Text("Notification Tier")
        } footer: {
            Text("Controls how frequently Hermes sends notifications.")
        }
    }

    // MARK: - Voice Briefing Section

    private var voiceBriefingSection: some View {
        Section {
            Toggle("Voice Briefing", isOn: $voiceBriefingEnabled)
                .onChange(of: voiceBriefingEnabled) { hasChanges = true }

            if voiceBriefingEnabled {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    HStack {
                        Text("Speed")
                            .font(.hermesBodyStandard)

                        Spacer()

                        Text(String(format: "%.1f×", voiceBriefingSpeed))
                            .font(.hermesDataSmall)
                            .foregroundStyle(.secondary)
                    }

                    Slider(
                        value: $voiceBriefingSpeed,
                        in: 0.5...2.0,
                        step: 0.1
                    ) {
                        Text("Playback Speed")
                    }
                    .tint(Color.hermesAccent)
                    .onChange(of: voiceBriefingSpeed) { hasChanges = true }
                }
            }
        } header: {
            Text("Voice Briefing")
        } footer: {
            Text("Enable spoken summaries of your daily briefings.")
        }
    }

    // MARK: - Helpers

    private func tierDescription(_ tier: NotificationTier) -> String {
        switch tier {
        case .minimal: "Breaking news only. 1–2 per day."
        case .standard: "Morning, midday, and evening updates."
        case .active: "Real-time alerts for your tracked topics."
        case .custom: "Configure individual notification types."
        }
    }

    // MARK: - Load Current Preferences

    /// Loads current content preferences from the persisted UserPersona.
    /// Called on view appearance to populate the UI with saved values.
    private func loadCurrentPreferences() {
        guard let persona = viewModel.persona else { return }
        selectedDepth = persona.preferredDepth
        selectedNotificationTier = persona.notificationTier
        voiceBriefingEnabled = persona.voiceBriefingEnabled
        voiceBriefingSpeed = persona.voiceBriefingSpeed
        hasChanges = false
    }

    // MARK: - Save

    /// Saves content preference changes back to SwiftData persistence.
    /// Updates both UserPersona and AppState to sync across the app.
    private func saveChanges() {
        guard let persona = viewModel.persona else { return }

        // Update persona in SwiftData
        persona.preferredDepth = selectedDepth
        persona.notificationTier = selectedNotificationTier
        persona.voiceBriefingEnabled = voiceBriefingEnabled
        persona.voiceBriefingSpeed = voiceBriefingSpeed

        // Sync depth level with AppState for immediate effect
        appState.currentDepthLevel = selectedDepth

        // Persist changes via ViewModel
        viewModel.savePersona(modelContext: modelContext)
        HermesDesign.Haptic.success()
        dismiss()
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        ContentPreferencesView(viewModel: SettingsViewModel())
    }
    .environment(AppState())
    .modelContainer(PersistenceController.preview().container!)
}
