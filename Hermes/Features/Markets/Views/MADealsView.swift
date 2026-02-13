//
//  MADealsView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - MA Deals View

/// M&A Deals sub-tab showing active deals and recent completions.
///
/// Deals are grouped by status: active (pending + approved)
/// and completed/blocked. Each card shows acquirer→target,
/// deal value, status badge, and relevance indicator.
///
/// - SeeAlso: UI/UX Design Document §12.3 — M&A Deals Tab
/// - SeeAlso: `MADeal` for the data model
struct MADealsView: View {

    // MARK: - Properties

    let deals: [MADeal]
    var onSelect: (MADeal) -> Void = { _ in }

    // MARK: - Computed

    private var activeDeals: [MADeal] {
        deals.filter { $0.status.isActive }
    }

    private var completedDeals: [MADeal] {
        deals.filter { !$0.status.isActive }
    }

    // MARK: - Body

    var body: some View {
        if deals.isEmpty {
            emptyState
        } else {
            VStack(spacing: HermesDesign.Spacing.sectionSpacing) {
                // Active Deals
                if !activeDeals.isEmpty {
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
                        SectionHeader(title: "Active Deals")
                            .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                        ForEach(activeDeals, id: \.id) { deal in
                            Button {
                                onSelect(deal)
                            } label: {
                                dealCard(deal)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                        }
                    }
                }

                // Recent Completions
                if !completedDeals.isEmpty {
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
                        SectionHeader(title: "Recent Completions")
                            .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                        ForEach(completedDeals, id: \.id) { deal in
                            Button {
                                onSelect(deal)
                            } label: {
                                dealCard(deal)
                            }
                            .buttonStyle(.plain)
                            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Deal Card

    private func dealCard(_ deal: MADeal) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            // Headline: Acquirer → Target
            HStack {
                Text(deal.headline)
                    .font(.hermesBodySmall)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)

                Spacer()

                // Status badge
                HStack(spacing: HermesDesign.Spacing.xxs) {
                    Image(systemName: deal.status.icon)
                        .font(.caption2)
                    Text(deal.status.displayName)
                        .font(.hermesCaptionSmall)
                        .fontWeight(.medium)
                }
                .foregroundStyle(deal.status.color)
            }

            // Value + Sector
            HStack {
                Text(deal.formattedValue)
                    .font(.hermesDataSmall)
                    .monospacedDigit()
                    .foregroundStyle(.primary)

                Text("·")
                    .foregroundStyle(.tertiary)

                Text(deal.industrySector)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)

                Spacer()

                // Relevance
                Text("Relevance: \(deal.relevanceLabel)")
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(deal.relevanceColor)
            }

            // Age
            Text(deal.ageDescription)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
        }
        .hermesCard()
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: HermesDesign.Spacing.lg) {
            Image(systemName: "arrow.triangle.merge")
                .font(.system(size: 40))
                .foregroundStyle(.quaternary)

            Text("No M&A deals")
                .font(.hermesSubheadline)
                .foregroundStyle(.secondary)

            Text("Active and recent deals will appear here.")
                .font(.hermesCaption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, HermesDesign.Spacing.huge)
    }
}

// MARK: - Previews

#Preview {
    ScrollView {
        MADealsView(deals: MockDataProvider.maDeals())
    }
}
