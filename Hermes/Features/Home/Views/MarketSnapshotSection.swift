//
//  MarketSnapshotSection.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Market Snapshot Section

/// Horizontal scrolling collection of market data mini-cards.
///
/// Displays watched indices and stocks with symbol, current price,
/// and change percentage. Cards are color-coded green (positive)
/// or red (negative) for immediate visual parsing.
///
/// Tapping a market card expands it in-place to show extended
/// metrics (market cap, P/E, 52-week range). A star icon
/// toggles the `isWatched` state.
///
/// - SeeAlso: UI/UX Design Document §9.1.4 — Market Snapshot
/// - SeeAlso: `MarketData` for the underlying data model
struct MarketSnapshotSection: View {

    // MARK: - Properties

    let data: [MarketData]
    var emptyMessage: String? = nil
    var onSeeAll: (() -> Void)? = nil
    var onToggleFavorite: ((MarketData) -> Void)? = nil
    var onSelectItem: ((MarketData) -> Void)? = nil

    // MARK: - State

    @State private var expandedItemID: UUID? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            SectionHeader(
                title: "Market Snapshot",
                subtitle: "Real-time indices & watchlist",
                action: onSeeAll
            )

            if data.isEmpty {
                emptyState
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: HermesDesign.Spacing.cardGap) {
                        ForEach(data) { item in
                            marketCard(item)
                        }
                    }
                    .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                }
            }
        }
        .accessibilityIdentifier(AccessibilityID.Home.marketSnapshotSection)
    }

    // MARK: - Market Card

    @ViewBuilder
    private func marketCard(_ item: MarketData) -> some View {
        let isExpanded = expandedItemID == item.id

        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            // Header: Symbol + favorite star
            HStack {
                Text(item.symbol)
                    .font(.hermesCaption)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)

                Spacer()

                // Favorite star
                Button {
                    HermesDesign.Haptic.selection()
                    onToggleFavorite?(item)
                } label: {
                    Image(systemName: item.isWatched ? "star.fill" : "star")
                        .font(.caption)
                        .foregroundStyle(item.isWatched ? .yellow : Color.secondary.opacity(0.3))
                }
                .buttonStyle(.plain)
            }

            // Name + direction arrow
            HStack(spacing: HermesDesign.Spacing.xxs) {
                Text(item.name)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Image(systemName: item.isPositive ? "arrow.up.right" : "arrow.down.right")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundStyle(changeColor(for: item))
            }

            Spacer(minLength: 0)

            // Price
            Text(item.formattedPrice)
                .font(.hermesDataSmall)
                .foregroundStyle(.primary)

            // Change + percent
            HStack(spacing: HermesDesign.Spacing.xs) {
                Text(item.formattedChange)
                    .font(.hermesCaptionSmall)
                    .fontWeight(.medium)
                    .foregroundStyle(changeColor(for: item))

                Text(item.formattedChangePercent)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(changeColor(for: item))
            }

            // Expanded details
            if isExpanded {
                Divider()

                // Mini sparkline (last 7 days simulated)
                sparkline(for: item)
                    .frame(height: 32)
                    .padding(.vertical, HermesDesign.Spacing.xxs)

                // 1-line AI summary
                Text(aiSummary(for: item))
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    metricRow("Mkt Cap", value: item.formattedMarketCap)
                    metricRow("P/E", value: item.formattedPERatio)
                    metricRow("52W Range", value: item.formatted52WeekRange)
                    metricRow("Vol", value: formatVolume(item.volume))
                }

                // Navigate to full analysis
                Button {
                    onSelectItem?(item)
                } label: {
                    Text("View Full Analysis")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Color.hermesAccent)
                }
                .buttonStyle(.plain)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .frame(width: isExpanded ? 200 : 140)
        .frame(minHeight: isExpanded ? 280 : 120)
        .padding(HermesDesign.Spacing.md)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
        .hermesShadow(isExpanded ? HermesDesign.Elevation.cardHover : HermesDesign.Elevation.card)
        .overlay(
            RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous)
                .stroke(
                    isExpanded ? changeColor(for: item).opacity(0.4) : changeColor(for: item).opacity(0.2),
                    lineWidth: isExpanded ? 1.5 : 1
                )
        )
        .contentShape(Rectangle())
        .onTapGesture {
            HermesDesign.Haptic.hermesTap()
            hermesWithAnimation(reduceMotion ? .none : HermesDesign.Motion.spring) {
                if expandedItemID == item.id {
                    expandedItemID = nil
                } else {
                    expandedItemID = item.id
                }
            }
        }
        .animation(reduceMotion ? .none : HermesDesign.Motion.spring, value: isExpanded)
        .hermesAccessibleCard(
            AccessibilityID.Markets.marketDataCell(item.symbol),
            label: "\(item.name), \(item.symbol)",
            value: "\(item.formattedPrice), \(item.formattedChange)",
            hint: isExpanded ? "Tap to collapse" : "Tap to expand details"
        )
    }

    // MARK: - Metric Row

    private func metricRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
            Spacer()
            Text(value)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Helpers

    private func changeColor(for item: MarketData) -> Color {
        item.isPositive ? .green : .red
    }

    private func formatVolume(_ volume: Int64) -> String {
        if volume >= 1_000_000_000 {
            return String(format: "%.1fB", Double(volume) / 1_000_000_000)
        } else if volume >= 1_000_000 {
            return String(format: "%.1fM", Double(volume) / 1_000_000)
        } else if volume >= 1_000 {
            return String(format: "%.1fK", Double(volume) / 1_000)
        } else {
            return "\(volume)"
        }
    }

    // MARK: - Sparkline

    /// Draws a mini 7-day sparkline Path for the stock.
    private func sparkline(for item: MarketData) -> some View {
        let points = generateSparklinePoints(for: item)
        let color = changeColor(for: item)

        return GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            guard points.count >= 2 else { return AnyView(EmptyView()) }
            let minY = points.min()!
            let maxY = points.max()!
            let range = max(maxY - minY, 0.01)

            return AnyView(
                ZStack {
                    // Fill gradient
                    Path { path in
                        for (i, point) in points.enumerated() {
                            let x = width * CGFloat(i) / CGFloat(points.count - 1)
                            let y = height - (height * CGFloat((point - minY) / range))
                            if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                            else { path.addLine(to: CGPoint(x: x, y: y)) }
                        }
                        path.addLine(to: CGPoint(x: width, y: height))
                        path.addLine(to: CGPoint(x: 0, y: height))
                        path.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            colors: [color.opacity(0.2), color.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    // Line
                    Path { path in
                        for (i, point) in points.enumerated() {
                            let x = width * CGFloat(i) / CGFloat(points.count - 1)
                            let y = height - (height * CGFloat((point - minY) / range))
                            if i == 0 { path.move(to: CGPoint(x: x, y: y)) }
                            else { path.addLine(to: CGPoint(x: x, y: y)) }
                        }
                    }
                    .stroke(color, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                }
            )
        }
    }

    /// Generates 7 deterministic price data points based on the stock's
    /// current price and change, seeded by the symbol hash so the sparkline
    /// remains stable across view redraws.
    private func generateSparklinePoints(for item: MarketData) -> [Double] {
        var points: [Double] = []
        let basePrice = item.currentPrice - item.change
        var price = basePrice

        // Use a deterministic seed derived from the symbol to prevent
        // visual flicker on SwiftUI view redraws.
        var seed: UInt64 = 0
        for byte in item.symbol.utf8 {
            seed = seed &* 31 &+ UInt64(byte)
        }
        var rng = SeededRandomGenerator(seed: seed)

        for _ in 0..<6 {
            let dailyChange = Double.random(in: -0.015...0.015, using: &rng) * basePrice
            price += dailyChange
            points.append(max(price, basePrice * 0.9))
        }
        // Ensure last point reflects actual current price
        points.append(item.currentPrice)
        return points
    }

    // MARK: - AI Summary

    /// Generates a 1-line contextual AI summary for the expanded card.
    private func aiSummary(for item: MarketData) -> String {
        let direction = item.isPositive ? "up" : "down"
        let magnitude = abs(item.changePercent)

        if item.dataType == .index {
            if magnitude > 2 {
                return "\(direction == "up" ? "Strong rally" : "Sharp decline") driven by broad market \(direction == "up" ? "optimism" : "uncertainty")."
            } else {
                return "\(item.symbol) trading \(direction) \(item.formattedChangePercent) amid mixed market signals."
            }
        } else {
            if magnitude > 3 {
                return "\(direction == "up" ? "Surging" : "Dropping") on \(item.volume > 30_000_000 ? "heavy volume" : "notable activity") — sector momentum in play."
            } else {
                return "\(direction == "up" ? "Modest gains" : "Slight pullback") with \(item.volume > 20_000_000 ? "strong" : "moderate") institutional flow."
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: HermesDesign.Spacing.md) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.title)
                .foregroundStyle(.quaternary)

            Text("No market data")
                .font(.hermesCaption)
                .foregroundStyle(.secondary)

            Text(emptyMessage ?? "Add symbols to your watchlist to see market data here.")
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

#Preview("With Data") {
    ScrollView {
        MarketSnapshotSection(data: MockDataProvider.marketData())
    }
}

#Preview("Empty") {
    ScrollView {
        MarketSnapshotSection(data: [])
    }
}

// MARK: - Seeded Random Generator

/// Deterministic random number generator using a simple xorshift algorithm.
/// Produces stable sequences from a given seed, preventing visual flicker
/// in sparkline charts when SwiftUI re-renders the view.
private struct SeededRandomGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 1 : seed
    }

    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}
