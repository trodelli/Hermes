//
//  DataServicesView.swift
//  Hermes
//
//  Created for Phase 4: Settings & Configuration Overhaul.
//
//  Manages data service API keys (NewsAPI, Finnhub, Alpha Vantage,
//  Perigon, Polygon.io, YouTube) and displays the service tier system.
//  Separated from AI Providers for clarity per SET-04/SET-07.
//
//  - SeeAlso: `AIProvidersView` for AI provider management
//  - SeeAlso: `APIStatusManager` for unified status
//  - SeeAlso: Implementation Roadmap Task 4.1

import SwiftUI
import os.log

// MARK: - Data Service Metadata

/// Metadata for each data service, including display info and signup URLs.
private struct DataServiceInfo: Identifiable {
    let id: KeychainService.APIKeyIdentifier
    let name: String
    let description: String
    let icon: String
    let iconColor: Color
    let keyURL: URL
    let isFree: Bool

    static let services: [DataServiceInfo] = [
        DataServiceInfo(
            id: .newsAPI,
            name: "NewsAPI",
            description: "Expands news coverage to 80+ global sources",
            icon: "newspaper.fill",
            iconColor: .orange,
            keyURL: URL(string: "https://newsapi.org/register")!,
            isFree: true
        ),
        DataServiceInfo(
            id: .finnhub,
            name: "Finnhub",
            description: "Real-time stock prices and financial data",
            icon: "chart.xyaxis.line",
            iconColor: .green,
            keyURL: URL(string: "https://finnhub.io/register")!,
            isFree: true
        ),
        DataServiceInfo(
            id: .alphaVantage,
            name: "Alpha Vantage",
            description: "Historical stock prices and company financials",
            icon: "chart.bar.fill",
            iconColor: .blue,
            keyURL: URL(string: "https://www.alphavantage.co/support/#api-key")!,
            isFree: true
        ),
        DataServiceInfo(
            id: .perigon,
            name: "Perigon",
            description: "AI-curated news with enriched metadata and clustering",
            icon: "globe.americas.fill",
            iconColor: .purple,
            keyURL: URL(string: "https://www.goperigon.com/")!,
            isFree: false
        ),
        DataServiceInfo(
            id: .polygon,
            name: "Polygon.io",
            description: "Real-time and historical market data for stocks and crypto",
            icon: "chart.line.uptrend.xyaxis",
            iconColor: .teal,
            keyURL: URL(string: "https://polygon.io/dashboard/signup")!,
            isFree: true
        ),
        DataServiceInfo(
            id: .youtube,
            name: "YouTube Data",
            description: "Tech talks, keynotes, and industry content",
            icon: "play.rectangle.fill",
            iconColor: .red,
            keyURL: URL(string: "https://console.cloud.google.com/apis/credentials")!,
            isFree: true
        ),
    ]
}

// MARK: - Data Services View

/// Settings screen for managing data service API keys and viewing
/// the service tier system.
///
/// Shows the current tier with a redesigned display explaining what
/// each tier unlocks, followed by individual data service configurations
/// with status, "Get Key" links, and configure/remove actions.
struct DataServicesView: View {

    // MARK: - State

    @State private var showingKeyEntry = false
    @State private var keyEntryService: KeychainService.APIKeyIdentifier?
    @State private var newAPIKey = ""

    @Environment(AppState.self) private var appState
    @Environment(APIStatusManager.self) private var apiStatusManager

    // MARK: - Body

    var body: some View {
        Form {
            tierDisplaySection
            dataServicesSection
            builtInSourcesSection
            securitySection
        }
        .navigationTitle("Data Services")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await apiStatusManager.refreshAllStatuses()
        }
        .alert("Configure API Key", isPresented: $showingKeyEntry) {
            SecureField("Enter API key", text: $newAPIKey)
            Button("Save") {
                Task {
                    await saveServiceKey()
                }
            }
            Button("Cancel", role: .cancel) {
                newAPIKey = ""
                keyEntryService = nil
            }
        } message: {
            if let service = keyEntryService,
               let info = DataServiceInfo.services.first(where: { $0.id == service }) {
                Text("Enter your \(info.name) API key. It will be stored securely in the device Keychain.")
            } else {
                Text("Enter the API key.")
            }
        }
    }

    // MARK: - Tier Display Section

    private var tierDisplaySection: some View {
        Section {
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
                // Current tier header
                HStack {
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                        Text("Current Tier")
                            .font(.hermesCaption)
                            .foregroundStyle(.secondary)
                        Text(appState.currentTier.displayName)
                            .font(.hermesSubheadline)
                            .fontWeight(.bold)
                    }

                    Spacer()

                    // Tier badge
                    Text(tierBadgeText)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, HermesDesign.Spacing.sm)
                        .padding(.vertical, HermesDesign.Spacing.xs)
                        .background(tierBadgeColor)
                        .clipShape(Capsule())
                }

                Divider()

                // Tier progression
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                    tierRow(
                        tier: "Tier 1",
                        name: "Light AI",
                        description: "RSS feeds + AI analysis",
                        requirement: "Any AI Provider key",
                        isActive: appState.currentTier.rawValue >= 1,
                        icon: "sparkles"
                    )

                    tierRow(
                        tier: "Tier 2",
                        name: "AI & Content Enriched",
                        description: "Expanded news sources + AI analysis",
                        requirement: "AI Provider + NewsAPI",
                        isActive: appState.currentTier.rawValue >= 2,
                        icon: "newspaper"
                    )

                    tierRow(
                        tier: "Tier 3",
                        name: "Full Intelligence",
                        description: "Complete data + AI + market analysis",
                        requirement: "AI Provider + News + Finance",
                        isActive: appState.currentTier.rawValue >= 3,
                        icon: "chart.line.uptrend.xyaxis"
                    )
                }
            }
        } footer: {
            Text("Hermes works without any API keys using RSS and arXiv feeds. Adding data service keys unlocks expanded content sources and market data.")
        }
    }

    private func tierRow(tier: String, name: String, description: String, requirement: String, isActive: Bool, icon: String) -> some View {
        HStack(spacing: HermesDesign.Spacing.sm) {
            // Status indicator
            ZStack {
                Circle()
                    .fill(isActive ? Color.hermesAccent : Color(.tertiarySystemFill))
                    .frame(width: 28, height: 28)

                Image(systemName: isActive ? "checkmark" : icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isActive ? .white : .secondary)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: HermesDesign.Spacing.xs) {
                    Text(tier)
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(isActive ? Color.hermesAccent : .secondary)

                    Text("— \(name)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(isActive ? .primary : .secondary)
                }

                Text(description)
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)

                Text("Requires: \(requirement)")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(isActive ? Color.hermesAccent.opacity(0.7) : Color.secondary.opacity(0.5))
            }

            Spacer()
        }
        .padding(HermesDesign.Spacing.sm)
        .background(isActive ? Color.hermesAccent.opacity(0.06) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.small, style: .continuous))
    }

    // MARK: - Data Services Section

    private var dataServicesSection: some View {
        Section {
            ForEach(DataServiceInfo.services) { service in
                dataServiceRow(service)
            }
        } header: {
            Text("API Keys")
        } footer: {
            Text("All keys are encrypted and stored in the iOS Keychain. They never leave your device.")
        }
    }

    private func dataServiceRow(_ service: DataServiceInfo) -> some View {
        let isConfigured = apiStatusManager.dataSourceStatuses
            .first { $0.identifier == service.id }?.status.isUsable ?? false

        return VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            // Top row: icon, info, and status badge
            HStack(alignment: .center, spacing: HermesDesign.Spacing.md) {
                // Branded icon
                ZStack {
                    Circle()
                        .fill(service.iconColor.opacity(0.15))
                        .frame(width: 32, height: 32)

                    Image(systemName: service.icon)
                        .font(.system(size: 13))
                        .foregroundStyle(service.iconColor)
                }

                // Info
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: HermesDesign.Spacing.xs) {
                        Text(service.name)
                            .font(.hermesBodySmall)
                            .fontWeight(.medium)

                        // Free/Paid badge
                        Text(service.isFree ? "Free" : "Paid")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(service.isFree ? .green : .orange)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(service.isFree ? Color.green.opacity(0.1) : Color.orange.opacity(0.1))
                            .clipShape(Capsule())

                        // Optional badge
                        Text("Optional")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(Capsule())
                    }

                    Text(service.description)
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }

                Spacer()

                // Status badge + configured action (trailing)
                VStack(alignment: .trailing, spacing: HermesDesign.Spacing.xs) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(isConfigured ? Color.green : Color.red.opacity(0.6))
                            .frame(width: 7, height: 7)

                        Text(isConfigured ? "Configured" : "Not Set")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }

                    if isConfigured {
                        Button("Remove", role: .destructive) {
                            removeServiceKey(service.id)
                        }
                        .font(.system(size: 10))
                        .buttonStyle(.borderless)
                    }
                }
            }

            // Bottom row: action buttons for unconfigured services
            // Inset to align with text labels (past the 32pt icon + spacing)
            if !isConfigured {
                HStack {
                    Link(destination: service.keyURL) {
                        Text("Get Key")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Color.hermesAccent)
                    }

                    Spacer()

                    Button("Configure") {
                        keyEntryService = service.id
                        showingKeyEntry = true
                    }
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Color.hermesAccent)
                    .buttonStyle(.borderless)
                }
                .padding(.leading, 32 + HermesDesign.Spacing.md)
            }
        }
        .padding(.vertical, HermesDesign.Spacing.xxs)
    }

    // MARK: - Built-in Sources

    private var builtInSourcesSection: some View {
        Section {
            HStack(spacing: HermesDesign.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(Color.purple.opacity(0.15))
                        .frame(width: 32, height: 32)

                    Image(systemName: "doc.text.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.purple)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("arXiv")
                        .font(.hermesBodySmall)
                        .fontWeight(.medium)
                    Text("Research papers — no API key required")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                }

                Spacer()

                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 7, height: 7)
                    Text("Built-in")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: HermesDesign.Spacing.md) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.15))
                        .frame(width: 32, height: 32)

                    Image(systemName: "antenna.radiowaves.left.and.right")
                        .font(.system(size: 13))
                        .foregroundStyle(.orange)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("RSS Feeds")
                        .font(.hermesBodySmall)
                        .fontWeight(.medium)
                    Text("50+ curated feeds — no API key required")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                }

                Spacer()

                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 7, height: 7)
                    Text("Built-in")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text("Built-in Sources")
        } footer: {
            Text("These sources work out of the box with no configuration needed.")
        }
    }

    // MARK: - Security Section

    private var securitySection: some View {
        Section {
            Label {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                    Text("Keychain Storage")
                        .font(.hermesBodySmall)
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

    // MARK: - Actions

    private func saveServiceKey() async {
        guard let serviceId = keyEntryService,
              !newAPIKey.trimmingCharacters(in: .whitespaces).isEmpty else {
            newAPIKey = ""
            keyEntryService = nil
            return
        }

        do {
            try await KeychainService.shared.storeAPIKey(
                newAPIKey.trimmingCharacters(in: .whitespaces),
                for: serviceId
            )
            await apiStatusManager.refreshStatus(for: serviceId)
            // Propagate tier change so gated features unlock immediately
            await appState.detectTier()
        } catch {
            Logger.app.error("Failed to store API key for \(serviceId.rawValue): \(error.localizedDescription)")
        }

        newAPIKey = ""
        keyEntryService = nil
    }

    private func removeServiceKey(_ identifier: KeychainService.APIKeyIdentifier) {
        Task {
            do {
                try await KeychainService.shared.deleteAPIKey(for: identifier)
                await apiStatusManager.refreshStatus(for: identifier)
                // Propagate tier change so gated features reflect removal
                await appState.detectTier()
            } catch {
                Logger.app.error("Failed to remove API key for \(identifier.rawValue): \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Helpers

    private var tierBadgeText: String {
        switch appState.currentTier {
        case .tier0: "Basic"
        case .tier1: "Light AI"
        case .tier2: "Enriched"
        case .tier3: "Full"
        }
    }

    private var tierBadgeColor: Color {
        switch appState.currentTier {
        case .tier0: .gray
        case .tier1: .blue
        case .tier2: .orange
        case .tier3: Color.hermesAccent
        }
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        DataServicesView()
    }
    .environment(AppState())
    .environment(APIStatusManager.shared)
}
