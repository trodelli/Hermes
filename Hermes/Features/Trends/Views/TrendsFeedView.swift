//
//  TrendsFeedView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Trends Feed View

/// Masonry-style mixed layout feed for the Trends view.
///
/// Implements a deliberate visual rhythm that cycles through four row
/// types, creating the curated discovery feel described in UI/UX Design
/// Document §13:
///
/// ```
/// Pattern Cycle (repeats every 5 items / 4 rows):
///   Row 1:  LARGE CARD      (full width, hero image)
///   Row 2:  HALF  |  HALF   (two-column grid)
///   Row 3:  BANNER CARD     (full width, compact)
///   Row 4:  HALF  |  HALF   (two-column grid)
/// ```
///
/// The layout engine owns all card variant decisions — items are
/// assigned to slots deterministically based on their position in the
/// filtered, relevance-sorted feed.
///
/// **Width:** The parent view is responsible for measuring the available
/// width (via `GeometryReader`) and passing `columnWidth` as a parameter.
/// This avoids the well-known issues with `GeometryReader` inside
/// `ScrollView` / `LazyVStack` (infinite proposed sizes, layout loops,
/// PreferenceKey timing).
///
/// - SeeAlso: `TrendCardView` for individual card rendering
/// - SeeAlso: `TrendsViewModel.trendCategory(for:)` for category assignment
struct TrendsFeedView: View {

    // MARK: - Properties

    let items: [ContentItem]
    let viewModel: TrendsViewModel
    let expandedItemID: UUID?
    /// Pre-calculated column width for half-pair rows, provided by the parent.
    let columnWidth: CGFloat
    var onToggleExpand: (ContentItem) -> Void = { _ in }
    var onSave: (ContentItem) -> Void = { _ in }
    var onShare: (ContentItem) -> Void = { _ in }
    var onSelect: (ContentItem) -> Void = { _ in }

    // MARK: - Body

    var body: some View {
        if items.isEmpty {
            emptyState
        } else {
            LazyVStack(spacing: HermesDesign.Spacing.cardGap) {
                ForEach(Array(layoutRows.enumerated()), id: \.offset) { _, row in
                    switch row {
                    case .large(let item):
                        largeRow(item: item)

                    case .halfPair(let leading, let trailing):
                        halfPairRow(leading: leading, trailing: trailing, columnWidth: columnWidth)

                    case .banner(let item):
                        bannerRow(item: item)
                    }
                }
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        }
    }

    // MARK: - Layout Computation

    /// The rhythm pattern that repeats throughout the feed.
    ///
    /// Each cycle consumes 5 items across 4 rows:
    /// 1 large + 2 halves + 1 banner + 2 halves = 5 items per cycle.
    private static let pattern: [SlotType] = [.large, .halfPair, .banner, .halfPair]

    /// Slot types used by the rhythm algorithm.
    private enum SlotType {
        case large, halfPair, banner
    }

    /// Organizes items into layout rows following the deterministic rhythm pattern.
    ///
    /// The algorithm cycles through `[.large, .halfPair, .banner, .halfPair]`,
    /// consuming items sequentially. The ordering from ContentService (by
    /// relevance) determines which items get prominent (large) placement.
    private var layoutRows: [LayoutRow] {
        var rows: [LayoutRow] = []
        var position = 0
        var patternIndex = 0

        while position < items.count {
            let slotType = Self.pattern[patternIndex % Self.pattern.count]

            switch slotType {
            case .large:
                rows.append(.large(item: items[position]))
                position += 1

            case .halfPair:
                if position + 1 < items.count {
                    rows.append(.halfPair(leading: items[position], trailing: items[position + 1]))
                    position += 2
                } else {
                    rows.append(.halfPair(leading: items[position], trailing: nil))
                    position += 1
                }

            case .banner:
                rows.append(.banner(item: items[position]))
                position += 1
            }

            patternIndex += 1
        }

        return rows
    }

    // MARK: - Large Row

    /// Renders a single full-width large card.
    private func largeRow(item: ContentItem) -> some View {
        TrendCardView(
            item: item,
            variant: .large,
            category: viewModel.trendCategory(for: item),
            isExpanded: expandedItemID == item.id,
            onTap: {
                if expandedItemID == item.id {
                    onToggleExpand(item)
                } else {
                    onSelect(item)
                }
            },
            onSave: { onSave(item) },
            onShare: { onShare(item) }
        )
        .id(item.id)
    }

    // MARK: - Half Pair Row

    /// Renders a two-column row of half cards with explicit column widths.
    ///
    /// When only one item is available (end of feed), the card aligns to
    /// the leading edge with a trailing spacer.
    private func halfPairRow(leading: ContentItem, trailing: ContentItem?, columnWidth: CGFloat) -> some View {
        HStack(spacing: HermesDesign.Spacing.cardGap) {
            TrendCardView(
                item: leading,
                variant: .half,
                category: viewModel.trendCategory(for: leading),
                isExpanded: false,
                onTap: { onSelect(leading) },
                onSave: { onSave(leading) },
                onShare: { onShare(leading) }
            )
            .frame(width: columnWidth)
            .id(leading.id)

            if let trailing {
                TrendCardView(
                    item: trailing,
                    variant: .half,
                    category: viewModel.trendCategory(for: trailing),
                    isExpanded: false,
                    onTap: { onSelect(trailing) },
                    onSave: { onSave(trailing) },
                    onShare: { onShare(trailing) }
                )
                .frame(width: columnWidth)
                .id(trailing.id)
            } else {
                Spacer()
                    .frame(width: columnWidth)
            }
        }
    }

    // MARK: - Banner Row

    /// Renders a single full-width compact banner card.
    private func bannerRow(item: ContentItem) -> some View {
        TrendCardView(
            item: item,
            variant: .banner,
            category: viewModel.trendCategory(for: item),
            isExpanded: false,
            onTap: { onSelect(item) },
            onSave: { onSave(item) },
            onShare: { onShare(item) }
        )
        .id(item.id)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: HermesDesign.Spacing.lg) {
            Image(systemName: "sparkles")
                .font(.system(size: 40))
                .foregroundStyle(.quaternary)

            Text("No trends found")
                .font(.hermesSubheadline)
                .foregroundStyle(.secondary)

            Text("Try adjusting your filters or check back later.")
                .font(.hermesCaption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, HermesDesign.Spacing.huge)
    }
}

// MARK: - Layout Row

/// Internal layout model for the masonry feed rhythm pattern.
private enum LayoutRow {
    /// Full-width card with hero image.
    case large(item: ContentItem)
    /// Two half-width cards side by side. Trailing may be nil at end of feed.
    case halfPair(leading: ContentItem, trailing: ContentItem?)
    /// Full-width compact card.
    case banner(item: ContentItem)
}

// MARK: - Previews

#Preview {
    ScrollView {
        TrendsFeedView(
            items: MockDataProvider.trendItems(),
            viewModel: TrendsViewModel(),
            expandedItemID: nil,
            columnWidth: 174
        )
    }
    .environment(AppState())
}
