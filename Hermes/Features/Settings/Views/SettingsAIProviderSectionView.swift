//
//  SettingsAIProviderSectionView.swift
//  Hermes
//
//  Created for Phase 21: Multi-Provider AI Foundation.
//
//  Provider selection and management UI within Settings.
//  Shows all available AI providers, their configuration status,
//  and allows the user to switch between them.
//
//  - SeeAlso: `AIProviderRegistry` for selection logic
//  - SeeAlso: `SettingsView` for the parent Settings screen

import SwiftUI
import os.log

// MARK: - AI Provider Metadata

/// Metadata for AI providers including signup URLs.
private struct AIProviderURLMetadata {
    let keyURL: URL

    static let urls: [AIProviderID: AIProviderURLMetadata] = [
        .claude: AIProviderURLMetadata(keyURL: URL(string: "https://console.anthropic.com/")!),
        .openAI: AIProviderURLMetadata(keyURL: URL(string: "https://platform.openai.com/api-keys")!),
        .gemini: AIProviderURLMetadata(keyURL: URL(string: "https://aistudio.google.com/app/apikey")!),
        .mistral: AIProviderURLMetadata(keyURL: URL(string: "https://console.mistral.ai/api-keys")!),
    ]
}

// MARK: - Settings AI Provider Section View

struct SettingsAIProviderSectionView: View {

    // MARK: - State

    @State private var registry = AIProviderRegistry.shared
    @State private var showingKeyEntry = false
    @State private var keyEntryProvider: AIProviderID?
    @State private var newAPIKey = ""
    @State private var showingValidationAlert = false
    @State private var validationMessage = ""
    @State private var attemptedProviderID: AIProviderID?

    @Environment(AppState.self) private var appState
    @Environment(APIStatusManager.self) private var apiStatusManager

    // MARK: - Body

    var body: some View {
        Form {
            // Active provider picker
            activeProviderSection

            // Provider status cards
            providerStatusSection

            // Cost tracking summary
            costTrackingSection

            // Info
            infoSection
        }
        .navigationTitle("AI Provider")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadProviderStatuses()
        }
        .alert(
            "Enter API Key",
            isPresented: $showingKeyEntry
        ) {
            SecureField("API Key", text: $newAPIKey)
            Button("Save") {
                Task {
                    await saveAPIKey()
                }
            }
            Button("Cancel", role: .cancel) {
                newAPIKey = ""
                keyEntryProvider = nil
            }
        } message: {
            if let provider = keyEntryProvider {
                Text("Enter your \(provider.displayName) API key. It will be stored securely in the device Keychain.")
            }
        }
        .alert(
            "Provider Not Configured",
            isPresented: $showingValidationAlert
        ) {
            Button("Configure") {
                if let providerID = attemptedProviderID {
                    keyEntryProvider = providerID
                    showingKeyEntry = true
                }
            }
            Button("Cancel", role: .cancel) {
                attemptedProviderID = nil
            }
        } message: {
            Text(validationMessage)
        }
    }

    // MARK: - Active Provider Section

    private var activeProviderSection: some View {
        Section {
            Picker("Active Provider", selection: Binding(
                get: { registry.activeProviderID },
                set: { newID in
                    handleProviderSelection(newID)
                }
            )) {
                ForEach(AIProviderID.availableProviders, id: \.self) { providerID in
                    Label {
                        Text(providerID.displayName)
                    } icon: {
                        Image(systemName: providerID.iconName)
                    }
                    .tag(providerID)
                }
            }
            .pickerStyle(.inline)
        } header: {
            Text("Active Provider")
        } footer: {
            Text("The active provider is used for all AI features. If it fails, Hermes will automatically try other configured providers.")
        }
    }

    /// Validates provider configuration before switching.
    private func handleProviderSelection(_ providerID: AIProviderID) {
        let isConfigured = apiStatusManager.providerStatuses[providerID]?.isUsable ?? false
        if !isConfigured {
            // Provider doesn't have a configured API key
            validationMessage = "\(providerID.displayName) is not yet configured. Please add an API key to use this provider."
            attemptedProviderID = providerID
            showingValidationAlert = true
        } else {
            // Provider is configured or status is unknown — allow switch
            Task {
                await registry.setPreferredProvider(providerID)
            }
        }
    }

    // MARK: - Provider Status Section

    private var providerStatusSection: some View {
        Section {
            ForEach(AIProviderID.availableProviders, id: \.self) { providerID in
                providerRow(providerID)
            }
        } header: {
            Text("Provider Status")
        }
    }

    private func providerRow(_ providerID: AIProviderID) -> some View {
        HStack {
            // Branded circular icon
            ZStack {
                Circle()
                    .fill(providerID.brandColor.opacity(0.15))
                    .frame(width: 32, height: 32)

                Image(systemName: providerID.iconName)
                    .font(.system(size: 13))
                    .foregroundStyle(providerID.brandColor)
            }

            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                HStack(spacing: HermesDesign.Spacing.xs) {
                    Text(providerID.displayName)
                        .font(.hermesBodyStandard)
                        .fontWeight(.medium)

                    if providerID == registry.activeProviderID {
                        Text("Active")
                            .font(.hermesCaptionSmall)
                            .fontWeight(.semibold)
                            .padding(.horizontal, HermesDesign.Spacing.xs)
                            .padding(.vertical, 2)
                            .background(Color.hermesAccent.opacity(0.15))
                            .foregroundStyle(Color.hermesAccent)
                            .clipShape(Capsule())
                    }
                }

                Text(providerID.subtitle)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.tertiary)

                Text("Model: \(providerID.defaultModel)")
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.quaternary)
                    .fontDesign(.monospaced)
            }

            Spacer()

            if let status = apiStatusManager.providerStatuses[providerID] {
                let isConfigured = status.isUsable
                VStack(alignment: .trailing, spacing: HermesDesign.Spacing.xxs) {
                    statusBadge(isConfigured: isConfigured)

                    if !isConfigured {
                        if let urlMetadata = AIProviderURLMetadata.urls[providerID] {
                            Link(destination: urlMetadata.keyURL) {
                                HStack(spacing: HermesDesign.Spacing.xxs) {
                                    Text("Get Key")
                                        .font(.hermesCaptionSmall)
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 10))
                                }
                                .foregroundStyle(Color.hermesAccent)
                            }
                        } else {
                            Button("Add Key") {
                                keyEntryProvider = providerID
                                showingKeyEntry = true
                            }
                            .font(.hermesCaptionSmall)
                            .buttonStyle(.borderless)
                        }
                    } else {
                        // Update / Remove actions for configured providers
                        HStack(spacing: HermesDesign.Spacing.sm) {
                            Button("Update Key") {
                                keyEntryProvider = providerID
                                showingKeyEntry = true
                            }
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(Color.hermesAccent)
                            .buttonStyle(.borderless)

                            Button("Remove", role: .destructive) {
                                removeProviderKey(providerID)
                            }
                            .font(.hermesCaptionSmall)
                            .buttonStyle(.borderless)
                        }
                    }
                }
            } else {
                ProgressView()
                    .scaleEffect(0.7)
            }
        }
        .padding(.vertical, HermesDesign.Spacing.xxs)
    }

    // MARK: - Cost Tracking Section

    private var costTrackingSection: some View {
        Section {
            LabeledContent("Total Requests") {
                Text("\(registry.totalRequestCount)")
                    .font(.hermesDataSmall)
                    .fontDesign(.monospaced)
            }

            LabeledContent("Estimated Cost") {
                Text(String(format: "$%.4f", registry.totalEstimatedCostUSD))
                    .font(.hermesDataSmall)
                    .fontDesign(.monospaced)
            }

            if registry.totalRequestCount > 0 {
                Button("Reset Cost Tracking", role: .destructive) {
                    registry.resetCostTracking()
                }
            }
        } header: {
            Text("Usage & Cost")
        } footer: {
            Text("Cost estimates are approximate and based on published provider pricing.")
        }
    }

    // MARK: - Info Section

    private var infoSection: some View {
        Section {
            Label {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                    Text("Automatic Fallback")
                        .font(.hermesBodyStandard)
                    Text("If the active provider fails, Hermes will automatically try other configured providers before showing an error.")
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .foregroundStyle(Color.hermesAccent)
            }
        }
    }

    // MARK: - Helper Views

    private func statusBadge(isConfigured: Bool) -> some View {
        HStack(spacing: HermesDesign.Spacing.xxs) {
            Circle()
                .fill(isConfigured ? Color.green : Color.red.opacity(0.8))
                .frame(width: 8, height: 8)

            Text(isConfigured ? "Configured" : "Not Set")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Data Loading

    private func loadProviderStatuses() async {
        await apiStatusManager.refreshAllStatuses()
    }

    private func saveAPIKey() async {
        guard let providerID = keyEntryProvider,
              !newAPIKey.trimmingCharacters(in: .whitespaces).isEmpty else {
            newAPIKey = ""
            keyEntryProvider = nil
            return
        }

        do {
            try await KeychainService.shared.storeAPIKey(
                newAPIKey.trimmingCharacters(in: .whitespaces),
                for: providerID.keychainIdentifier
            )
            // Refresh the centralized manager so all views stay in sync
            await apiStatusManager.refreshStatus(for: providerID.keychainIdentifier)
            // Propagate tier change so gated features unlock immediately
            await appState.detectTier()
        } catch {
            Logger.app.error("Failed to store API key for \(providerID.displayName): \(error.localizedDescription)")
        }

        newAPIKey = ""
        keyEntryProvider = nil
    }

    private func removeProviderKey(_ providerID: AIProviderID) {
        Task {
            do {
                try await KeychainService.shared.deleteAPIKey(for: providerID.keychainIdentifier)
                await apiStatusManager.refreshStatus(for: providerID.keychainIdentifier)
                // Propagate tier change so gated features reflect removal
                await appState.detectTier()
            } catch {
                Logger.app.error("Failed to remove API key for \(providerID.displayName): \(error.localizedDescription)")
            }
        }
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        SettingsAIProviderSectionView()
    }
    .environment(AppState())
    .environment(APIStatusManager.shared)
}
