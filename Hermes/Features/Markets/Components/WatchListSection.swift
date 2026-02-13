//
//  WatchListSection.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Watch List Section

/// Displays the user's watched market symbols in the Markets view.
///
/// Shows section header "Your Watch List" with `MarketDataCell` rows.
/// Includes an empty state when no symbols are watched.
///
/// - SeeAlso: UI/UX Design Document §12.1 — Watch List
struct WatchListSection: View {

    // MARK: - Properties

    let watchedItems: [MarketData]
    var onSelect: (MarketData) -> Void = { _ in }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            SectionHeader(title: "Your Watch List")
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)

            if watchedItems.isEmpty {
                emptyState
            } else {
                VStack(spacing: 0) {
                    ForEach(watchedItems, id: \.symbol) { item in
                        Button {
                            onSelect(item)
                        } label: {
                            MarketDataCell(data: item)
                        }
                        .buttonStyle(.plain)

                        if item.symbol != watchedItems.last?.symbol {
                            Divider()
                                .padding(.leading, HermesDesign.Spacing.cardPadding)
                        }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
                .hermesShadow(HermesDesign.Elevation.card)
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: HermesDesign.Spacing.md) {
            Image(systemName: "star")
                .font(.system(size: 28))
                .foregroundStyle(.quaternary)

            Text("No watched symbols")
                .font(.hermesBodySmall)
                .foregroundStyle(.secondary)

            Text("Tap a company to add it to your watch list.")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, HermesDesign.Spacing.xxl)
    }
}

// MARK: - Previews

#Preview {
    ScrollView {
        WatchListSection(
            watchedItems: MockDataProvider.marketData().filter(\.isWatched)
        )
    }
}
