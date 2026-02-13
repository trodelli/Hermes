//
//  DataPrivacyView.swift
//  Hermes
//
//  Created for Phase 15: Settings & Appearance.
//
//  Data management and privacy screen with cache clearing,
//  personalization reset, and data export capabilities.
//  All destructive operations require user confirmation.
//
//  - SeeAlso: `SettingsViewModel` for data operations

import SwiftUI
import SwiftData

// MARK: - Data & Privacy View

struct DataPrivacyView: View {

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext

    // MARK: - State

    @State private var viewModel: SettingsViewModel
    @State private var showingClearCacheConfirmation = false
    @State private var showingResetPersonalizationConfirmation = false
    @State private var exportFileURL: URL?
    @State private var showingShareSheet = false

    // MARK: - Initialization

    init(viewModel: SettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    // MARK: - Body

    var body: some View {
        Form {
            // Cache management
            cacheSection

            // Personalization reset
            personalizationSection

            // Data export
            exportSection

            // Privacy info
            privacyInfoSection
        }
        .navigationTitle("Data & Privacy")
        .navigationBarTitleDisplayMode(.inline)
        // Clear cache confirmation
        .confirmationDialog(
            "Clear Cache",
            isPresented: $showingClearCacheConfirmation,
            titleVisibility: .visible
        ) {
            Button("Clear Cache", role: .destructive) {
                Task {
                    await viewModel.clearCache(modelContext: modelContext)
                }
            }
        } message: {
            Text("This will remove cached articles older than 24 hours. Saved items and your profile will not be affected.")
        }
        // Reset personalization confirmation
        .confirmationDialog(
            "Reset Personalization",
            isPresented: $showingResetPersonalizationConfirmation,
            titleVisibility: .visible
        ) {
            Button("Reset", role: .destructive) {
                Task {
                    await viewModel.resetPersonalization(modelContext: modelContext)
                }
            }
        } message: {
            Text("This will clear learned preferences and article interaction signals. Your profile, industry selections, and API keys will be preserved.")
        }
        // Share sheet for export
        .sheet(isPresented: $showingShareSheet) {
            if let url = exportFileURL {
                ShareSheet(activityItems: [url])
            }
        }
        // Status overlay
        .overlay(alignment: .bottom) {
            if let message = viewModel.successMessage {
                statusBanner(message: message, isError: false)
            } else if let message = viewModel.errorMessage {
                statusBanner(message: message, isError: true)
            }
        }
    }

    // MARK: - Cache Section

    private var cacheSection: some View {
        Section {
            LabeledContent("Cache Size") {
                Text(viewModel.cacheSize)
                    .foregroundStyle(.secondary)
            }

            Button("Clear Cache") {
                showingClearCacheConfirmation = true
            }
        } header: {
            Text("Cache")
        } footer: {
            Text("Cached articles improve loading speed. Clearing removes stale data without affecting saved items.")
        }
    }

    // MARK: - Personalization Section

    private var personalizationSection: some View {
        Section {
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                Text("Hermes learns from your reading patterns to improve recommendations.")
                    .font(.hermesCaption)
                    .foregroundStyle(.secondary)

                Button("Reset Personalization", role: .destructive) {
                    showingResetPersonalizationConfirmation = true
                }
            }
        } header: {
            Text("Personalization Data")
        } footer: {
            Text("Resets learned preferences and interaction signals. Your profile and API keys are preserved.")
        }
    }

    // MARK: - Export Section

    private var exportSection: some View {
        Section {
            Button {
                Task {
                    exportFileURL = await viewModel.exportData(modelContext: modelContext)
                    if exportFileURL != nil {
                        showingShareSheet = true
                    }
                }
            } label: {
                Label("Export My Data", systemImage: "square.and.arrow.up")
            }
            .disabled(viewModel.isPerformingOperation)
        } header: {
            Text("Data Export")
        } footer: {
            Text("Exports your profile, preferences, and saved articles as a JSON file.")
        }
    }

    // MARK: - Privacy Info Section

    private var privacyInfoSection: some View {
        Section {
            Label {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    Text("Your Privacy Matters")
                        .font(.hermesBodyStandard)
                        .fontWeight(.medium)

                    ForEach(privacyPoints, id: \.self) { point in
                        HStack(alignment: .top, spacing: HermesDesign.Spacing.xs) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.hermesCaptionSmall)
                                .foregroundStyle(.green)
                            Text(point)
                                .font(.hermesCaptionSmall)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } icon: {
                Image(systemName: "hand.raised.fill")
                    .foregroundStyle(Color.hermesAccent)
            }
        }
    }

    // MARK: - Helpers

    private var privacyPoints: [String] {
        [
            "All data stored locally on your device",
            "API keys encrypted in the iOS Keychain",
            "No personal data shared with AI services",
            "No tracking or analytics telemetry",
            "Your data is never sold to third parties"
        ]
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
    NavigationStack {
        DataPrivacyView(viewModel: SettingsViewModel())
    }
    .modelContainer(PersistenceController.preview().container!)
}
