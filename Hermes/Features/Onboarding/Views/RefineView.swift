//
//  RefineView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI

// MARK: - Refine View

/// Step 3 of onboarding: Sub-sector refinement.
///
/// Shows the sub-sectors of the selected primary industry
/// as toggle chips. All are pre-selected — the executive
/// deselects those they don't follow. At least one must remain.
///
/// Skippable — "Skip" keeps all sub-sectors active.
struct RefineView: View {
    let sectorName: String
    let subSectors: [IndustryTaxonomy.SubSector]
    @Binding var selectedSubSectorIds: Set<String>
    let onContinue: () -> Void
    let onSkip: () -> Void
    let onBack: () -> Void

    @State private var showMinimumWarning = false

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
                Text("Refine")
                    .font(.hermesDisplayMedium)

                Text("Which areas of \(sectorName)\ndo you follow most closely?")
                    .font(.hermesBodySmall)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, HermesDesign.Spacing.lg)
            .padding(.bottom, HermesDesign.Spacing.xxl + HermesDesign.Spacing.md)

            // Sub-sector chips
            ScrollView(.vertical, showsIndicators: false) {
                FlowLayout(spacing: HermesDesign.Spacing.sm) {
                    ForEach(subSectors) { subSector in
                        SubSectorChip(
                            name: subSector.name,
                            isSelected: selectedSubSectorIds.contains(subSector.id)
                        ) {
                            toggleSubSector(subSector.id)
                        }
                    }
                }
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            }

            if showMinimumWarning {
                Text("Keep at least one area selected")
                    .font(.hermesCaption)
                    .foregroundStyle(.red)
                    .padding(.top, HermesDesign.Spacing.sm)
                    .transition(.opacity)
            }

            Spacer()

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
                                .fill(Color.hermesAccent)
                        )
                }

                Button("Skip") {
                    onSkip()
                }
                .font(.hermesBodySmall)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            .padding(.bottom, HermesDesign.Spacing.xxl)
        }
    }

    private func toggleSubSector(_ id: String) {
        if selectedSubSectorIds.contains(id) {
            // Don't allow deselecting the last one
            if selectedSubSectorIds.count <= 1 {
                hermesWithAnimation(.easeInOut(duration: HermesDesign.Motion.quick)) {
                    showMinimumWarning = true
                }
                // Auto-dismiss warning
                Task {
                    try? await Task.sleep(for: .seconds(2))
                    hermesWithAnimation {
                        showMinimumWarning = false
                    }
                }
                return
            }
            selectedSubSectorIds.remove(id)
        } else {
            selectedSubSectorIds.insert(id)
            showMinimumWarning = false
        }
    }
}

