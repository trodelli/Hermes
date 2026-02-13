//
//  APIKeyView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 11/02/2026 – Simplified layout for paste-only API key
//  entry. Removed ScrollViewReader and keyboard workarounds; action
//  buttons return to fixed position at the bottom of the screen.
//  Updated on 11/02/2026 – Centered "What is this?" explainer toggle.
//

import SwiftUI

// MARK: - API Key View

/// Step 5 of onboarding: AI provider selection and API key entry.
///
/// Displays all supported AI providers in a 2-column grid. The user selects
/// their preferred provider, enters its API key, and validates it via a
/// lightweight API call. Claude is marked as "Recommended."
///
/// The user can skip this step — Hermes will operate in limited mode
/// (content aggregation without AI enrichment) until a key is added
/// in Settings.
struct APIKeyView: View {
    @Binding var selectedProvider: AIProviderID?
    @Binding var apiKey: String
    let validationState: APIKeyValidationState
    let onValidate: () -> Void
    let onContinue: () -> Void
    let onSkip: () -> Void
    let onBack: () -> Void

    @State private var showExplainer = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let providerColumns = [
        GridItem(.flexible(), spacing: HermesDesign.Spacing.cardGap),
        GridItem(.flexible(), spacing: HermesDesign.Spacing.cardGap)
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Back button
            HStack {
                Button {
                    HermesDesign.Haptic.light()
                    onBack()
                } label: {
                    HStack(spacing: HermesDesign.Spacing.xxs) {
                        Image(systemName: "chevron.left")
                            .font(.body.weight(.semibold))
                        Text("Back")
                            .font(.hermesBodySmall)
                    }
                    .foregroundStyle(Color.hermesAccent)
                }
                .padding(.leading, HermesDesign.Spacing.contentMargin)
                .padding(.top, HermesDesign.Spacing.xl)
                Spacer()
            }

            // Header
            VStack(spacing: HermesDesign.Spacing.sm) {
                Text("Intelligence Engine")
                    .font(.hermesDisplayMedium)

                Text("Choose your AI provider and connect\nyour API key to unlock intelligence features.")
                    .font(.hermesBodySmall)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, HermesDesign.Spacing.lg)
            .padding(.bottom, HermesDesign.Spacing.xxl + HermesDesign.Spacing.md)

            // Scrollable content
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: HermesDesign.Spacing.xl) {
                    // Provider selection grid
                    providerGrid
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                    // API key field (shown when a provider is selected)
                    if let provider = selectedProvider {
                        APIKeyField(
                            text: $apiKey,
                            validationState: validationState,
                            onValidate: onValidate,
                            providerLabel: "\(provider.displayName) API Key",
                            placeholder: placeholderText(for: provider)
                        )
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    // "What is this?" explainer
                    explainerSection
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                }
                .padding(.bottom, HermesDesign.Spacing.xxl)
            }

            // Fixed action buttons at the bottom — always visible since
            // no keyboard can appear with the paste-only API key field.
            VStack(spacing: HermesDesign.Spacing.md) {
                Button(action: {
                    HermesDesign.Haptic.medium()
                    onContinue()
                }) {
                    Text("Continue")
                        .font(.hermesBody)
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, HermesDesign.Spacing.md)
                        .background(
                            RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                                .fill(canContinue ? Color.hermesAccent : Color.hermesAccent.opacity(0.3))
                        )
                }
                .disabled(!canContinue)

                Button("Skip for Now") {
                    onSkip()
                }
                .font(.hermesBodySmall)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            .padding(.bottom, HermesDesign.Spacing.xxl)
        }
    }

    // MARK: - Provider Grid

    private var providerGrid: some View {
        LazyVGrid(columns: providerColumns, spacing: HermesDesign.Spacing.cardGap) {
            ForEach(AIProviderID.availableProviders, id: \.self) { provider in
                providerCard(provider)
            }
        }
    }

    // MARK: - Provider Card

    @ViewBuilder
    private func providerCard(_ provider: AIProviderID) -> some View {
        let isSelected = selectedProvider == provider

        Button {
            HermesDesign.Haptic.selection()
            hermesWithAnimation(reduceMotion ? .none : HermesDesign.Motion.quickSpring) {
                if selectedProvider == provider {
                    selectedProvider = nil
                    apiKey = ""
                } else {
                    selectedProvider = provider
                    apiKey = ""
                }
            }
        } label: {
            VStack(spacing: HermesDesign.Spacing.sm) {
                // Icon
                Image(systemName: provider.iconName)
                    .font(.system(size: 24))
                    .foregroundStyle(isSelected ? Color.hermesAccent : .secondary)
                    .frame(height: 28)

                // Name
                Text(provider.displayName)
                    .font(.hermesCaption)
                    .fontWeight(.semibold)
                    .foregroundStyle(isSelected ? .primary : .secondary)

                // Subtitle
                Text(provider.subtitle)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.tertiary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)

                // "Recommended" badge for Claude
                if provider == .claude {
                    Text("Recommended")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Color.hermesAccent)
                        .padding(.horizontal, HermesDesign.Spacing.xs)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(Color.hermesAccent.opacity(0.12))
                        )
                }
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 120)
            .padding(.vertical, HermesDesign.Spacing.sm)
            .padding(.horizontal, HermesDesign.Spacing.xs)
            .background {
                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                    .fill(isSelected ? Color.hermesAccent.opacity(0.08) : Color(.secondarySystemGroupedBackground))
            }
            .overlay {
                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                    .strokeBorder(isSelected ? Color.hermesAccent : .clear, lineWidth: 2)
            }
            .hermesShadow(isSelected ? HermesDesign.Elevation.cardHover : HermesDesign.Elevation.none)
            .scaleEffect(isSelected ? 1.02 : 1.0)
            .animation(reduceMotion ? .none : HermesDesign.Motion.quickSpring, value: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(provider.displayName), \(provider.subtitle)")
        .accessibilityHint(isSelected ? "Selected. Double tap to deselect." : "Double tap to select.")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Explainer Section

    private var explainerSection: some View {
        VStack(spacing: HermesDesign.Spacing.sm) {
            Button {
                hermesWithAnimation(.easeInOut(duration: HermesDesign.Motion.standard)) {
                    showExplainer.toggle()
                }
            } label: {
                HStack(spacing: HermesDesign.Spacing.xs) {
                    Text("What is this?")
                        .font(.hermesCaption)
                        .foregroundStyle(Color.hermesAccent)
                    Image(systemName: showExplainer ? "chevron.up" : "chevron.down")
                        .font(.caption2)
                        .foregroundStyle(Color.hermesAccent)
                }
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .center)

            if showExplainer {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                    explainerItem(
                        "Your Key, Your Control",
                        detail: "Your API key connects Hermes directly to the provider. Your data never passes through our servers."
                    )
                    explainerItem(
                        "Multiple Providers",
                        detail: "Choose Claude for advanced reasoning, OpenAI for versatility, or Gemini for speed. You can change providers anytime in Settings."
                    )
                    explainerItem(
                        "What It Enables",
                        detail: "AI-powered summaries, key insights, learn-more explainers, suggested actions, and morning briefings."
                    )
                    explainerItem(
                        "Skip for Now?",
                        detail: "Hermes works without AI — you'll see aggregated news and market data. Add a key anytime in Settings."
                    )
                }
                .padding(HermesDesign.Spacing.md)
                .background {
                    RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                        .fill(Color(.tertiarySystemGroupedBackground))
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    // MARK: - Helpers

    private var canContinue: Bool {
        switch validationState {
        case .valid: true
        default: false
        }
    }

    private var isTerminalState: Bool {
        switch validationState {
        case .valid, .validating: true
        default: false
        }
    }

    private func placeholderText(for provider: AIProviderID) -> String {
        switch provider {
        case .claude: "sk-ant-api03-..."
        case .openAI: "sk-proj-..."
        case .gemini: "AIzaSy..."
        case .mistral: "..."
        }
    }

    private func explainerItem(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
            Text(title)
                .font(.hermesCaption)
                .fontWeight(.semibold)
            Text(detail)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.secondary)
        }
    }
}
