//
//  AboutView.swift
//  Hermes
//
//  Created for Phase 15: Settings & Appearance.
//
//  Information screen showing app version, build details,
//  AI usage statistics, acknowledgements, and legal links.
//
//  - SeeAlso: `AppConstants.App` for version/build data
//  - SeeAlso: `SettingsViewModel` for AI usage stats

import SwiftUI

// MARK: - About View

struct AboutView: View {

    // MARK: - State

    @State private var viewModel: SettingsViewModel

    // MARK: - Initialization

    init(viewModel: SettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    // MARK: - Body

    var body: some View {
        Form {
            // App identity
            appIdentitySection

            // AI usage stats
            aiUsageSection

            // Legal
            legalSection

            // Credits
            creditsSection
        }
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - App Identity

    private var appIdentitySection: some View {
        Section {
            VStack(spacing: HermesDesign.Spacing.md) {
                // App icon placeholder
                Image(systemName: "newspaper.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Color.hermesAccent)
                    .frame(width: 80, height: 80)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(Color.hermesAccent.opacity(0.1))
                    )

                VStack(spacing: HermesDesign.Spacing.xxs) {
                    Text("Hermes")
                        .font(.hermesDisplayMedium)

                    Text("AI-Powered Business Intelligence")
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, HermesDesign.Spacing.md)

            LabeledContent("Version") {
                Text(AppConstants.App.version)
                    .foregroundStyle(.secondary)
            }

            LabeledContent("Build") {
                Text(AppConstants.App.build)
                    .foregroundStyle(.secondary)
            }

            LabeledContent("Platform") {
                Text("iOS / iPadOS")
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - AI Usage Section

    private var aiUsageSection: some View {
        Section {
            LabeledContent("Total Requests") {
                Text("\(viewModel.totalRequests)")
                    .foregroundStyle(.secondary)
                    .fontDesign(.monospaced)
            }

            LabeledContent("Input Tokens") {
                Text(viewModel.totalTokens.formatted())
                    .foregroundStyle(.secondary)
                    .fontDesign(.monospaced)
            }

            LabeledContent("AI Provider") {
                Text("Claude (Anthropic)")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("AI Usage (This Session)")
        } footer: {
            Text("Token counts reset when the app is closed. All AI processing uses the Claude API.")
        }
    }

    // MARK: - Legal Section

    private var legalSection: some View {
        Section {
            Link(destination: URL(string: "https://hermes.theway.ink/privacy")!) {
                Label("Privacy Policy", systemImage: "hand.raised.fill")
            }

            Link(destination: URL(string: "https://hermes.theway.ink/terms")!) {
                Label("Terms of Service", systemImage: "doc.text.fill")
            }

            Link(destination: URL(string: "https://hermes.theway.ink/licenses")!) {
                Label("Open Source Licenses", systemImage: "doc.plaintext")
            }
        } header: {
            Text("Legal")
        }
    }

    // MARK: - Credits Section

    private var creditsSection: some View {
        Section {
            VStack(spacing: HermesDesign.Spacing.sm) {
                Text("Made with ♡ by Moebius")
                    .font(.hermesCaption)
                    .foregroundStyle(.secondary)

                Text("© 2026 The Way, Inc.")
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, HermesDesign.Spacing.sm)
        }
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        AboutView(viewModel: SettingsViewModel())
    }
}
