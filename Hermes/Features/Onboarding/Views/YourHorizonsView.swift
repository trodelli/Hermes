//
//  YourHorizonsView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI

// MARK: - Your Horizons View

/// Step 4 of onboarding: Secondary interest selection.
///
/// Shows the remaining 14 sectors (excluding the primary) plus
/// the 6 cross-sector tags. The executive can select multiple
/// secondary interests, or skip entirely.
///
/// These selections broaden the intelligence horizon beyond
/// the primary industry.
struct YourHorizonsView: View {
    let sectors: [IndustryTaxonomy.Sector]
    let crossSectorTags: [IndustryTaxonomy.CrossSectorTag]
    @Binding var selectedSectorIds: Set<String>
    @Binding var selectedTagIds: Set<String>
    let onContinue: () -> Void
    let onSkip: () -> Void
    let onBack: () -> Void

    private let columns = [
        GridItem(.flexible(), spacing: HermesDesign.Spacing.cardGap),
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
                Text("Your Horizons")
                    .font(.hermesDisplayMedium)

                Text("What else do you monitor?\nOptional — you can add these later.")
                    .font(.hermesBodySmall)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, HermesDesign.Spacing.lg)
            .padding(.bottom, HermesDesign.Spacing.xl + HermesDesign.Spacing.md)

            // Scrollable content
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: HermesDesign.Spacing.xxl) {
                    // Secondary industries
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
                        Text("Industries")
                            .font(.hermesSubheadline)
                            .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                        LazyVGrid(columns: columns, spacing: HermesDesign.Spacing.cardGap) {
                            ForEach(sectors) { sector in
                                IndustryCard(
                                    sector: sector,
                                    isSelected: selectedSectorIds.contains(sector.id)
                                ) {
                                    if selectedSectorIds.contains(sector.id) {
                                        selectedSectorIds.remove(sector.id)
                                    } else {
                                        selectedSectorIds.insert(sector.id)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                    }

                    // Cross-sector themes
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
                        Text("Cross-Sector Themes")
                            .font(.hermesSubheadline)
                            .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                        FlowLayout(spacing: HermesDesign.Spacing.sm) {
                            ForEach(crossSectorTags) { tag in
                                SubSectorChip(
                                    name: tag.name,
                                    isSelected: selectedTagIds.contains(tag.id)
                                ) {
                                    if selectedTagIds.contains(tag.id) {
                                        selectedTagIds.remove(tag.id)
                                    } else {
                                        selectedTagIds.insert(tag.id)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                    }
                }
                .padding(.bottom, HermesDesign.Spacing.xxl)
            }

            // Actions
            VStack(spacing: HermesDesign.Spacing.md) {
                Button(action: {
                    HermesDesign.Haptic.medium()
                    onContinue()
                }) {
                    Text(selectionCount > 0 ? "Continue (\(selectionCount) selected)" : "Continue")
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

    private var selectionCount: Int {
        selectedSectorIds.count + selectedTagIds.count
    }
}
