//
//  YourWorldView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI

// MARK: - Your World View

/// Step 2 of onboarding: Primary industry selection.
///
/// Displays all 15 industry sectors in a responsive grid.
/// The executive selects a single primary industry, which
/// becomes the foundation of their Hermes persona.
///
/// Design spec: 3-column grid on iPhone, with haptic feedback
/// on selection and an amber-accented Continue button.
struct YourWorldView: View {
    let sectors: [IndustryTaxonomy.Sector]
    @Binding var selectedSectorId: String?
    let onContinue: () -> Void
    let onSkip: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: HermesDesign.Spacing.cardGap),
        GridItem(.flexible(), spacing: HermesDesign.Spacing.cardGap),
        GridItem(.flexible(), spacing: HermesDesign.Spacing.cardGap)
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Header
            VStack(spacing: HermesDesign.Spacing.sm) {
                Text("Your World")
                    .font(.hermesDisplayMedium)

                Text("Select your primary industry. This shapes\nevery insight Hermes delivers.")
                    .font(.hermesBodySmall)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, HermesDesign.Spacing.xxl)
            .padding(.bottom, HermesDesign.Spacing.xl)

            // Industry grid
            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(columns: columns, spacing: HermesDesign.Spacing.cardGap) {
                    ForEach(sectors) { sector in
                        IndustryCard(
                            sector: sector,
                            isSelected: selectedSectorId == sector.id
                        ) {
                            if selectedSectorId == sector.id {
                                selectedSectorId = nil
                            } else {
                                selectedSectorId = sector.id
                            }
                        }
                    }
                }
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                .padding(.top, 4)
                .padding(.bottom, HermesDesign.Spacing.xxl)
            }

            // Actions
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
                                .fill(selectedSectorId != nil ? Color.hermesAccent : Color.hermesAccent.opacity(0.3))
                        )
                }
                .disabled(selectedSectorId == nil)

                Button("Skip") {
                    onSkip()
                }
                .font(.hermesBodySmall)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            .padding(.bottom, HermesDesign.Spacing.xxl)
            .animation(.easeInOut(duration: HermesDesign.Motion.quick), value: selectedSectorId)
        }
    }
}
