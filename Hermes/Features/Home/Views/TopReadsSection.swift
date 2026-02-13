//
//  TopReadsSection.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Top Reads Section

/// Displays a curated list of the day's most important content items.
///
/// Each item is rendered using the unified `ContentCardView` with
/// `.standard` style. Expansion state and enrichment loading are
/// managed by the parent `HomeViewModel` — this section is purely
/// presentational.
///
/// - SeeAlso: UI/UX Design Document §9.1.3 — Top Reads
/// - SeeAlso: `ContentCardView` for the unified card implementation
/// - SeeAlso: `HomeViewModel` for expansion and enrichment orchestration
struct TopReadsSection: View {

    // MARK: - Properties

    let items: [ContentItem]

    /// ID of the currently expanded top read card (nil = all collapsed).
    /// Managed by `HomeViewModel.expandedTopReadItemID`.
    var expandedItemID: UUID? = nil

    /// Whether enrichment is currently loading for an expanded card.
    /// Managed by `HomeViewModel.isEnrichmentLoading`.
    var isEnrichmentLoading: Bool = false

    /// Called when a card is tapped to toggle expansion.
    var onToggleExpand: ((ContentItem) -> Void)? = nil

    /// Called when the "See All" button is tapped.
    var onSeeAll: (() -> Void)? = nil

    /// Called when enrichment is requested for a card.
    var onRequestEnrichment: ((ContentItem) -> Void)? = nil

    /// Called when a Learn More term is tapped in the expanded enrichment.
    var onTermTapped: ((LearnMoreTerm) -> Void)? = nil

    /// Called when a card's save/bookmark state should be toggled.
    var onToggleSave: ((ContentItem) -> Void)? = nil

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            SectionHeader(
                title: "Top Reads",
                subtitle: "Today's essentials",
                action: onSeeAll
            )

            if items.isEmpty {
                emptyState
            } else {
                VStack(spacing: HermesDesign.Spacing.cardGap) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        ContentCardView(
                            item: item,
                            isExpanded: expandedItemID == item.id,
                            style: .standard,
                            isEnrichmentLoading: isEnrichmentLoading
                                && expandedItemID == item.id,
                            onTap: { onToggleExpand?(item) },
                            onTermTapped: onTermTapped
                        )
                        .accessibilityIdentifier(AccessibilityID.Home.topReadCard(index))
                    }
                }
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            }
        }
        .accessibilityIdentifier(AccessibilityID.Home.topReadsSection)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: HermesDesign.Spacing.md) {
            Image(systemName: "newspaper")
                .font(.title)
                .foregroundStyle(.quaternary)

            Text("No top reads yet")
                .font(.hermesCaption)
                .foregroundStyle(.secondary)

            Text("Content will appear as articles are ingested.")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, HermesDesign.Spacing.xxl)
        .hermesCard()
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }
}

// MARK: - Previews

#Preview("With Items") {
    ScrollView {
        TopReadsSection(items: Array(MockDataProvider.contentItems().prefix(5)))
    }
    .environment(AppState())
}

#Preview("Empty") {
    ScrollView {
        TopReadsSection(items: [])
    }
    .environment(AppState())
}
