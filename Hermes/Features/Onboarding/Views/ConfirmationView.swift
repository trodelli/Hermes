//
//  ConfirmationView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI

// MARK: - Confirmation View

/// Step 6 of onboarding: Summary and launch.
///
/// Displays a summary card of the executive's selections and
/// a prominent "Enter Hermes" CTA button to complete onboarding
/// and transition to the main app.
struct ConfirmationView: View {
    let primaryIndustryName: String
    let subSectorNames: [String]
    let secondaryInterestNames: [String]
    let hasAPIKey: Bool
    let onComplete: () -> Void
    let onBack: () -> Void

    @State private var showContent = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Whether the user skipped industry selection entirely.
    private var isQuickStart: Bool {
        primaryIndustryName.isEmpty
    }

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

            Spacer()

            // Summary card
            VStack(spacing: HermesDesign.Spacing.xl) {
                // Header
                VStack(spacing: HermesDesign.Spacing.sm) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(Color.hermesAccent)
                        .opacity(showContent ? 1 : 0)
                        .scaleEffect(showContent ? 1 : 0.5)

                    Text("You're Ready")
                        .font(.hermesDisplayMedium)
                        .opacity(showContent ? 1 : 0)
                }

                // Selections
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
                    if isQuickStart {
                        summaryRow(
                            label: "Industry Focus",
                            value: "Not set — Hermes will show general intelligence. Customize in Settings."
                        )
                    } else {
                        summaryRow(label: "Primary Focus", value: primaryIndustryName)

                        if !subSectorNames.isEmpty {
                            summaryRow(label: "Sub-Sectors", value: subSectorNames.joined(separator: ", "))
                        }

                        if !secondaryInterestNames.isEmpty {
                            summaryRow(label: "Also Monitoring", value: secondaryInterestNames.joined(separator: ", "))
                        }
                    }

                    summaryRow(
                        label: "AI Intelligence",
                        value: hasAPIKey ? "Connected" : "Not configured — add key in Settings"
                    )
                }
                .padding(HermesDesign.Spacing.lg)
                .background {
                    RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                        .fill(Color(.secondarySystemGroupedBackground))
                }
                .opacity(showContent ? 1 : 0)
                .offset(y: showContent ? 0 : 20)
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)

            Spacer()

            // CTA button
            Button(action: {
                HermesDesign.Haptic.success()
                onComplete()
            }) {
                Text("Enter Hermes")
                    .font(.hermesBody)
                    .fontWeight(.bold)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, HermesDesign.Spacing.lg)
                    .background(
                        RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                            .fill(Color.hermesAccent)
                    )
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            .padding(.bottom, HermesDesign.Spacing.xxl)
            .opacity(showContent ? 1 : 0)
            .scaleEffect(showContent ? 1 : 0.95)
        }
        .onAppear {
            if reduceMotion {
                showContent = true
            } else {
                hermesWithAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.2)) {
                    showContent = true
                }
            }
        }
    }

    // MARK: - Summary Row

    private func summaryRow(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
            Text(label)
                .font(.hermesCaption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.hermesBodySmall)
                .fontWeight(.medium)
        }
    }
}
