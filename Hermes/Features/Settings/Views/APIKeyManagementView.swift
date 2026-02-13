//
//  APIKeyManagementView.swift
//  Hermes
//
//  Created for Phase 15: Settings & Appearance.
//
//  Dedicated API key management screen showing status for all
//  configured services (Claude, NewsAPI, Alpha Vantage, Finnhub)
//  with update and validation capabilities for the Claude key.
//
//  - SeeAlso: `KeychainService` for secure storage
//  - SeeAlso: `SettingsViewModel` for key status operations

import SwiftUI

// MARK: - API Metadata

/// Metadata for API services including descriptions and signup URLs.
private struct APIMetadata {
    let name: String
    let description: String
    let keyURL: URL
    let isFree: Bool

    static let all: [KeychainService.APIKeyIdentifier: APIMetadata] = [
        .claude: APIMetadata(name: "Anthropic Claude", description: "Powers AI enrichment, reports, and briefings", keyURL: URL(string: "https://console.anthropic.com/")!, isFree: false),
        .newsAPI: APIMetadata(name: "NewsAPI", description: "Expands news coverage to 80+ sources", keyURL: URL(string: "https://newsapi.org/register")!, isFree: true),
        .finnhub: APIMetadata(name: "Finnhub", description: "Real-time stock and market data", keyURL: URL(string: "https://finnhub.io/register")!, isFree: true),
        .alphaVantage: APIMetadata(name: "Alpha Vantage", description: "Historical stock prices and financials", keyURL: URL(string: "https://www.alphavantage.co/support/#api-key")!, isFree: true),
        .openAI: APIMetadata(name: "OpenAI", description: "Alternative AI provider for enrichment and reports", keyURL: URL(string: "https://platform.openai.com/api-keys")!, isFree: false),
        .gemini: APIMetadata(name: "Google Gemini", description: "Multimodal AI provider with vision capabilities", keyURL: URL(string: "https://aistudio.google.com/app/apikey")!, isFree: true),
    ]
}

// MARK: - API Key Management View

struct APIKeyManagementView: View {

    // MARK: - State

    @State private var viewModel: SettingsViewModel
    @State private var showingUpdateAlert = false
    @State private var newAPIKey = ""
    @State private var isValidating = false

    @Environment(AppState.self) private var appState
    @Environment(APIStatusManager.self) private var apiStatusManager

    // MARK: - Initialization

    init(viewModel: SettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    // MARK: - Body

    var body: some View {
        Form {
            // Tier indicator
            tierIndicatorSection

            // Primary: Claude API
            claudeSection

            // Secondary: Other data APIs
            dataAPIsSection

            // Info section
            securityInfoSection
        }
        .navigationTitle("API Keys")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadOtherKeyStatuses()
        }
        .alert("Update Claude API Key", isPresented: $showingUpdateAlert) {
            SecureField("Enter API key", text: $newAPIKey)
            Button("Save") {
                Task {
                    await viewModel.updateClaudeKey(newAPIKey)
                    newAPIKey = ""
                }
            }
            Button("Cancel", role: .cancel) {
                newAPIKey = ""
            }
        } message: {
            Text("Enter your Anthropic API key. It will be stored securely in the device Keychain.")
        }
    }

    // MARK: - Tier Indicator Section

    private var tierIndicatorSection: some View {
        Section {
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
                HStack(spacing: HermesDesign.Spacing.md) {
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                        Text("Current Tier")
                            .font(.hermesBodyStandard)
                            .fontWeight(.semibold)

                        Text(appState.currentTier.displayName)
                            .font(.hermesCaption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: HermesDesign.Spacing.xxs) {
                        Text(appState.currentTier == .tier0 ? "No Keys" : "Active")
                            .font(.hermesBodySmall)
                            .fontWeight(.semibold)
                            .foregroundStyle(appState.currentTier == .tier0 ? Color.orange : Color.green)

                        Text(appState.currentTier == .tier0 ? "Basic Features" : "Enhanced")
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.tertiary)
                    }
                }

                // Tier progression indicator
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                    Text("Add API keys to unlock features:")
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.tertiary)

                    tierProgressionView()
                }
                .padding(.top, HermesDesign.Spacing.sm)
            }
        } footer: {
            Text("Hermes works without any API keys using RSS and arXiv feeds. Adding keys unlocks AI enrichment and expanded data sources.")
        }
    }

    /// Displays the tier progression and what each tier unlocks.
    private func tierProgressionView() -> some View {
        let newsConfigured = apiStatusManager.dataSourceStatuses.first { $0.identifier == .newsAPI }?.status.isUsable ?? false
        let finnhubConfigured = apiStatusManager.dataSourceStatuses.first { $0.identifier == .finnhub }?.status.isUsable ?? false
        let alphaVantageConfigured = apiStatusManager.dataSourceStatuses.first { $0.identifier == .alphaVantage }?.status.isUsable ?? false

        return VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            tierProgressRow(tier: "Tier 1", key: "Claude API", icon: "sparkles.fill", isActive: viewModel.claudeKeyStatus.isHealthy)
            tierProgressRow(tier: "Tier 2", key: "NewsAPI", icon: "newspaper.fill", isActive: newsConfigured)
            tierProgressRow(tier: "Tier 3", key: "Financial APIs", icon: "chart.line.uptrend.xyaxis", isActive: finnhubConfigured || alphaVantageConfigured)
        }
    }

    private func tierProgressRow(tier: String, key: String, icon: String, isActive: Bool) -> some View {
        HStack(spacing: HermesDesign.Spacing.sm) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundStyle(isActive ? Color.green : Color.gray.opacity(0.5))

            VStack(alignment: .leading, spacing: 2) {
                Text(tier)
                    .font(.hermesCaptionSmall)
                    .fontWeight(.semibold)
                    .foregroundStyle(isActive ? .primary : .tertiary)

                Text(key)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if isActive {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.green)
                    .font(.system(size: 12))
            }
        }
        .padding(HermesDesign.Spacing.sm)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.small))
    }

    // MARK: - Claude Section

    private var claudeSection: some View {
        Section {
            // Status row
            HStack {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                    Text("Claude (Anthropic)")
                        .font(.hermesBodyStandard)
                        .fontWeight(.medium)

                    Text(maskedKeyDisplay)
                        .font(.hermesDataSmall)
                        .foregroundStyle(.tertiary)
                        .fontDesign(.monospaced)
                }

                Spacer()

                statusBadge(
                    status: viewModel.claudeKeyStatus.displayName,
                    isHealthy: viewModel.claudeKeyStatus.isHealthy
                )
            }

            // Actions
            Button("Update Key") {
                showingUpdateAlert = true
            }

            if viewModel.claudeKeyStatus == .configured {
                Button {
                    Task {
                        isValidating = true
                        await viewModel.validateClaudeKey()
                        isValidating = false
                    }
                } label: {
                    HStack {
                        Text("Validate Key")
                        if isValidating {
                            Spacer()
                            ProgressView()
                                .scaleEffect(0.8)
                        }
                    }
                }
                .disabled(isValidating)
            }

            if viewModel.claudeKeyStatus.isHealthy {
                Button("Remove Key", role: .destructive) {
                    Task {
                        await viewModel.removeClaudeKey()
                    }
                }
            }
        } header: {
            Text("Primary AI Service")
        } footer: {
            Text("Claude powers all AI features: summaries, enrichment, reports, and briefings.")
        }
    }

    // MARK: - Data APIs Section

    private var dataAPIsSection: some View {
        let newsConfigured = apiStatusManager.dataSourceStatuses.first { $0.identifier == .newsAPI }?.status.isUsable ?? false
        let alphaVantageConfigured = apiStatusManager.dataSourceStatuses.first { $0.identifier == .alphaVantage }?.status.isUsable ?? false
        let finnhubConfigured = apiStatusManager.dataSourceStatuses.first { $0.identifier == .finnhub }?.status.isUsable ?? false

        return Section {
            apiStatusRow(name: "NewsAPI", identifier: "News & articles", isConfigured: newsConfigured, serviceType: .newsAPI)
            apiStatusRow(name: "Alpha Vantage", identifier: "Market data", isConfigured: alphaVantageConfigured, serviceType: .alphaVantage)
            apiStatusRow(name: "Finnhub", identifier: "Financial data", isConfigured: finnhubConfigured, serviceType: .finnhub)
            apiStatusRow(name: "arXiv", identifier: "Research papers", isConfigured: true)
        } header: {
            Text("Data Service APIs")
        } footer: {
            Text("Data APIs expand content sources. Free APIs provide immediate access; paid APIs may require account setup. Contact support if you need to update them.")
        }
    }

    // MARK: - Security Info Section

    private var securityInfoSection: some View {
        Section {
            Label {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                    Text("Keychain Storage")
                        .font(.hermesBodyStandard)
                    Text("API keys are encrypted and stored in the iOS Keychain. They never leave your device and are not included in backups.")
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(Color.hermesAccent)
            }
        }
    }

    // MARK: - Helper Views

    private func apiStatusRow(name: String, identifier: String, isConfigured: Bool, serviceType: KeychainService.APIKeyIdentifier? = nil) -> some View {
        HStack(alignment: .top, spacing: HermesDesign.Spacing.md) {
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                Text(name)
                    .font(.hermesBodyStandard)
                Text(identifier)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: HermesDesign.Spacing.md)

            VStack(alignment: .trailing, spacing: HermesDesign.Spacing.xs) {
                HStack(spacing: HermesDesign.Spacing.xs) {
                    if let serviceType = serviceType,
                       let metadata = APIMetadata.all[serviceType] {
                        // Free/Paid badge
                        Text(metadata.isFree ? "Free" : "Paid")
                            .font(.hermesCaptionSmall)
                            .fontWeight(.semibold)
                            .foregroundStyle(metadata.isFree ? .green : .orange)
                            .padding(.horizontal, HermesDesign.Spacing.xs)
                            .padding(.vertical, 2)
                            .background(metadata.isFree ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
                            .clipShape(Capsule())
                    }

                    statusBadge(
                        status: isConfigured ? "Configured" : "Not Set",
                        isHealthy: isConfigured
                    )
                }

                // Get Key button for unconfigured APIs
                if !isConfigured,
                   let serviceType = serviceType,
                   let metadata = APIMetadata.all[serviceType] {
                    Link(destination: metadata.keyURL) {
                        HStack(spacing: HermesDesign.Spacing.xxs) {
                            Text("Get Key")
                                .font(.hermesCaptionSmall)
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 10))
                        }
                        .foregroundStyle(Color.hermesAccent)
                    }
                }
            }
        }
    }

    private func statusBadge(status: String, isHealthy: Bool) -> some View {
        HStack(spacing: HermesDesign.Spacing.xxs) {
            Circle()
                .fill(isHealthy ? Color.green : Color.red.opacity(0.8))
                .frame(width: 8, height: 8)

            Text(status)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.secondary)
        }
    }

    /// Masked display of the Claude API key prefix.
    private var maskedKeyDisplay: String {
        guard viewModel.claudeKeyStatus.isHealthy else {
            return "No key configured"
        }
        return "Key configured ••••••••"
    }

    // MARK: - Data Loading

    private func loadOtherKeyStatuses() async {
        await apiStatusManager.refreshAllStatuses()
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        APIKeyManagementView(viewModel: SettingsViewModel())
    }
}
