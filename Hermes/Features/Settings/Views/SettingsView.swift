//
//  SettingsView.swift
//  Hermes
//
//  Created for Phase 15: Settings & Appearance.
//  Updated for Phase 4: Settings & Configuration Overhaul.
//
//  The comprehensive Settings hub — a modal sheet presented from
//  HomeView's gear icon. Organized into thematic sections:
//
//  1. Profile — Identity, industry, interests summary
//  2. Appearance — Dark mode, reduce motion, high contrast
//  3. Content Preferences — Depth, notification tier
//  4. AI Providers — Provider selection and key management
//  5. Data Services — Tier system and data API keys
//  6. Notifications — Link to notification settings
//  7. Data & Privacy — Cache, reset, export
//  8. About — Version, AI usage, legal
//
//  - SeeAlso: `SettingsViewModel` for state coordination
//  - SeeAlso: Implementation Roadmap Task 4.1

import SwiftUI
import SwiftData

// MARK: - Settings View

struct SettingsView: View {

    // MARK: - State

    @State private var viewModel = SettingsViewModel()
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // MARK: - Appearance Preferences (via @AppStorage)

    @AppStorage("hermes.appearance") private var appearanceMode: String = "dark"
    @AppStorage("hermes.reduceMotion") private var reduceMotion: Bool = false
    @AppStorage("hermes.highContrast") private var highContrast: Bool = false

    // MARK: - Alerts

    @State private var showingClearCacheConfirmation = false
    @State private var showingResetPersonalizationConfirmation = false

    // MARK: - Collapsible Sections

    @State private var isFeedHealthExpanded = false

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                // Section 1: Profile
                SettingsProfileSectionView(
                    persona: viewModel.persona,
                    viewModel: viewModel
                )

                // Section 2: Appearance
                appearanceSection

                // Section 3: Content Preferences
                contentPreferencesSection

                // Section 4: Voice & Audio
                Section {
                    NavigationLink {
                        VoiceSettingsView()
                    } label: {
                        Label("Voice & Audio", systemImage: "speaker.wave.2")
                    }
                    .accessibilityIdentifier("settings.voiceAudio")
                }

                // Section 5: AI Providers
                aiProvidersSection

                // Section 6: Data Services
                dataServicesSection

                // Section 6.5: Feed Health
                feedHealthSection

                // Section 7: Notifications
                notificationsSection

                // Section 7: Data & Privacy
                dataPrivacySection

                // Section 8: About
                aboutSection
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .accessibilityIdentifier(AccessibilityID.Settings.doneButton)
                }
            }
            .task {
                await viewModel.loadData(modelContext: modelContext, appState: appState)
            }
            // Status overlay
            .overlay(alignment: .bottom) {
                statusOverlay
            }
            // Alert: Clear cache
            .confirmationDialog(
                "Clear Cache",
                isPresented: $showingClearCacheConfirmation,
                titleVisibility: .visible
            ) {
                Button("Clear Cache", role: .destructive) {
                    Task {
                        await viewModel.clearCache(modelContext: modelContext)
                        viewModel.dismissMessages()
                    }
                }
            } message: {
                Text("This will remove cached articles older than 24 hours. Saved items will not be affected.")
            }
            // Alert: Reset personalization
            .confirmationDialog(
                "Reset Personalization",
                isPresented: $showingResetPersonalizationConfirmation,
                titleVisibility: .visible
            ) {
                Button("Reset", role: .destructive) {
                    Task {
                        await viewModel.resetPersonalization(modelContext: modelContext)
                        viewModel.dismissMessages()
                    }
                }
            } message: {
                Text("This will clear learned preferences and article signals. Your profile, industry, and API keys will be preserved.")
            }
        }
    }

    // MARK: - Appearance Section

    private var appearanceSection: some View {
        Section {
            // Appearance mode picker
            Picker("Appearance", selection: $appearanceMode) {
                Text("System").tag("system")
                Text("Light").tag("light")
                Text("Dark").tag("dark")
            }
            .pickerStyle(.segmented)

            // Reduce motion toggle
            Toggle("Reduce Motion", isOn: $reduceMotion)
                .accessibilityIdentifier(AccessibilityID.Settings.reduceMotionToggle)

            // High contrast toggle
            Toggle("High Contrast", isOn: $highContrast)
                .accessibilityIdentifier(AccessibilityID.Settings.highContrastToggle)
        } header: {
            Text("Appearance")
        } footer: {
            Text("System follows your device's appearance setting.")
        }
    }

    // MARK: - Content Preferences Section

    private var contentPreferencesSection: some View {
        Section {
            if let persona = viewModel.persona {
                NavigationLink {
                    ContentPreferencesView(viewModel: viewModel)
                } label: {
                    LabeledContent("Content Depth") {
                        Text(persona.preferredDepth.displayName)
                            .foregroundStyle(.secondary)
                    }
                }

                // Notification tier
                LabeledContent("Notification Tier") {
                    Text(persona.notificationTier.displayName)
                        .foregroundStyle(.secondary)
                }

                // Voice briefing
                LabeledContent("Voice Briefing") {
                    Text(persona.voiceBriefingEnabled ? "Enabled" : "Disabled")
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("Set up your profile to configure preferences")
                    .foregroundStyle(.secondary)
                    .font(.hermesCaption)
            }
        } header: {
            Text("Content Preferences")
        }
    }

    // MARK: - Notifications Section

    private var notificationsSection: some View {
        Section {
            NavigationLink {
                NotificationSettingsView()
            } label: {
                Label("Notification Settings", systemImage: "bell.badge")
            }
        } header: {
            Text("Notifications")
        }
    }

    // MARK: - AI Providers Section

    private var aiProvidersSection: some View {
        Section {
            NavigationLink {
                SettingsAIProviderSectionView()
            } label: {
                Label {
                    HStack {
                        Text("AI Providers")

                        Spacer()

                        Text(AIProviderRegistry.shared.activeProviderID.displayName)
                            .font(.hermesCaption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "brain")
                }
            }
        } header: {
            Text("AI Providers")
        } footer: {
            Text("Select and configure AI providers for intelligence features.")
        }
    }

    // MARK: - Data Services Section

    private var dataServicesSection: some View {
        Section {
            NavigationLink {
                DataServicesView()
            } label: {
                Label {
                    HStack {
                        Text("Data Services")

                        Spacer()

                        Text(appState.currentTier.displayName)
                            .font(.hermesCaption)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "server.rack")
                }
            }
        } header: {
            Text("Data Services")
        } footer: {
            Text("Manage data source API keys and view your service tier.")
        }
    }

    // MARK: - Data & Privacy Section

    private var dataPrivacySection: some View {
        Section {
            NavigationLink {
                DataPrivacyView(viewModel: viewModel)
            } label: {
                LabeledContent("Cache Size") {
                    Text(viewModel.cacheSize)
                        .foregroundStyle(.secondary)
                }
            }

            // Quick actions remain inline
            Button("Clear Cache") {
                showingClearCacheConfirmation = true
            }
            .accessibilityIdentifier(AccessibilityID.Settings.clearCacheButton)

            // Refresh My Profile — triggers the same pipeline as the automatic 12-hour recalculation
            Button {
                Task {
                    await viewModel.refreshPersonalizationProfile(modelContext: modelContext)
                    viewModel.dismissMessages()
                }
            } label: {
                HStack {
                    Label {
                        Text("Refresh My Profile")
                    } icon: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.body)
                            .imageScale(.small)
                    }
                    Spacer()
                    if viewModel.isPerformingOperation {
                        ProgressView()
                            .controlSize(.small)
                    } else if let lastDate = PersonalizationEngine.shared.lastRecalculationDate {
                        Text(lastDate, style: .relative)
                            .font(.hermesCaption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .disabled(viewModel.isPerformingOperation)
            .accessibilityIdentifier("settings.refreshProfile")

            Button("Reset Personalization", role: .destructive) {
                showingResetPersonalizationConfirmation = true
            }
            .accessibilityIdentifier(AccessibilityID.Settings.resetPersonalizationButton)
        } header: {
            Text("Data & Privacy")
        } footer: {
            Text("Refresh My Profile updates your content preferences based on your recent reading activity. This happens automatically every 12 hours. All data is stored locally on your device.")
        }
    }

    // MARK: - Feed Health Section

    private var feedHealthSection: some View {
        Section {
            // Collapsible disclosure toggle
            Button {
                withAnimation(.easeInOut(duration: HermesDesign.Motion.standard)) {
                    isFeedHealthExpanded.toggle()
                }
            } label: {
                HStack {
                    Label("Feed Health", systemImage: "heart.text.square")
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: isFeedHealthExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings.feedHealth.toggle")

            if isFeedHealthExpanded {
                let records = FeedHealthTracker.shared.sortedRecords
                if records.isEmpty {
                    Text("Feed health data will appear after the first content refresh.")
                        .foregroundStyle(.secondary)
                        .font(.hermesCaption)
                } else {
                    ForEach(records) { record in
                        HStack {
                            Circle()
                                .fill(feedStatusColor(record.status))
                                .frame(width: 8, height: 8)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(record.feedName)
                                    .font(.hermesBody)
                                if let error = record.lastError {
                                    Text(error)
                                        .font(.hermesCaption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                } else if record.averageItemCount > 0 {
                                    Text("Avg \(Int(record.averageItemCount)) items")
                                        .font(.hermesCaption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Spacer()

                            if record.isAutoDisabled {
                                Button("Retry") {
                                    FeedHealthTracker.shared.resetFeed(feedURL: record.feedURL)
                                }
                                .font(.hermesCaption)
                                .buttonStyle(.bordered)
                                .tint(.blue)
                            }
                        }
                        .accessibilityIdentifier("settings.feedHealth.\(record.feedName)")
                    }
                }
            }
        } footer: {
            if isFeedHealthExpanded {
                Text("Feeds that fail 5 times consecutively are auto-disabled. Tap Retry to re-enable.")
            }
        }
    }

    private func feedStatusColor(_ status: FeedHealthStatus) -> Color {
        switch status {
        case .healthy:  .green
        case .failing:  .yellow
        case .disabled: .red
        case .unknown:  .gray
        }
    }

    // MARK: - About Section

    private var aboutSection: some View {
        Section {
            NavigationLink {
                AboutView(viewModel: viewModel)
            } label: {
                LabeledContent("Version") {
                    Text("\(AppConstants.App.version) (\(AppConstants.App.build))")
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("About")
        } footer: {
            hermesAttribution
        }
    }

    // MARK: - Hermes Attribution

    /// The "colophon" — a restrained, elegant attribution block
    /// anchoring the bottom of Settings with identity and provenance.
    private var hermesAttribution: some View {
        VStack(spacing: HermesDesign.Spacing.md) {
            // App wordmark
            Text("Hermes")
                .font(.hermesHeadline)
                .foregroundStyle(.primary.opacity(0.8))

            // Brief explainer
            Text("AI-curated intelligence for executives\nwho shape the future of technology and business.")
                .font(.hermesCaption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)

            // Attribution
            Text("Developed by Moebius.ink & HSF Technologies")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .padding(.top, HermesDesign.Spacing.xs)

            // Provenance
            Text("Made with AI \u{00B7} Built in Marseille")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(.top, HermesDesign.Spacing.xxl)
        .padding(.bottom, HermesDesign.Spacing.lg)
    }

    // MARK: - Status Overlay

    /// Transient success/error message overlay.
    @ViewBuilder
    private var statusOverlay: some View {
        if let message = viewModel.successMessage {
            statusBanner(message: message, isError: false)
        } else if let message = viewModel.errorMessage {
            statusBanner(message: message, isError: true)
        }
    }

    private func statusBanner(message: String, isError: Bool) -> some View {
        Text(message)
            .font(.hermesCaption)
            .fontWeight(.medium)
            .foregroundStyle(.white)
            .padding(.horizontal, HermesDesign.Spacing.lg)
            .padding(.vertical, HermesDesign.Spacing.sm)
            .background(
                Capsule()
                    .fill(isError ? Color.red : Color.green)
            )
            .padding(.bottom, HermesDesign.Spacing.xl)
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .animation(.spring(response: HermesDesign.Motion.springResponse), value: message)
    }
}

// MARK: - Previews

#Preview {
    SettingsView()
        .environment(AppState())
        .modelContainer(PersistenceController.preview().container!)
}
