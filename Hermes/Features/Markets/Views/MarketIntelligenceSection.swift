//
//  MarketIntelligenceSection.swift
//  Hermes
//
//  Created by Thomas Rodelli on 10/02/2026.
//

import SwiftUI

// MARK: - Market Intelligence Section

/// Horizontal scrolling intelligence panel displaying three context cards:
/// 1. Central Bank Watch — latest monetary policy signals
/// 2. Sector Analysis — performance heatmap across major sectors
/// 3. Upcoming Events — earnings, Fed meetings, economic releases
///
/// Each card features an icon, title, and a brief AI-generated or
/// template-based summary. The section augments the Market Movers
/// with forward-looking context.
///
/// - SeeAlso: Implementation Roadmap Task 3D.6
/// - SeeAlso: UI/UX Design Document §12 — Markets View
struct MarketIntelligenceSection: View {

    // MARK: - Properties

    let stocks: [MarketData]

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            HStack(spacing: HermesDesign.Spacing.sm) {
                Image(systemName: "brain.head.profile")
                    .font(.hermesCaption)
                    .foregroundStyle(Color.hermesAccent)
                SectionHeader(title: "Market Intelligence")
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: HermesDesign.Spacing.cardGap) {
                    centralBankCard
                    sectorAnalysisCard
                    upcomingEventsCard
                }
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            }
        }
    }

    // MARK: - Central Bank Watch

    private var centralBankCard: some View {
        intelligenceCard(
            icon: "building.columns.fill",
            title: "Central Bank Watch",
            tint: .blue
        ) {
            centralBankContent
        }
    }

    private var centralBankContent: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            intelRow(
                label: "Fed Funds Rate",
                value: "5.25–5.50%",
                icon: "arrow.right",
                color: .orange
            )
            intelRow(
                label: "Next Meeting",
                value: nextFedMeeting,
                icon: "calendar",
                color: .secondary
            )
            intelRow(
                label: "Market Expectation",
                value: marketExpectation,
                icon: "chart.line.uptrend.xyaxis",
                color: .green
            )

            Text("Policy signals suggest a cautious approach to rate adjustments in the near term.")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(3)
                .padding(.top, HermesDesign.Spacing.xxs)
        }
    }

    // MARK: - Sector Analysis

    private var sectorAnalysisCard: some View {
        intelligenceCard(
            icon: "chart.pie.fill",
            title: "Sector Analysis",
            tint: .purple
        ) {
            sectorAnalysisContent
        }
    }

    private var sectorAnalysisContent: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            sectorRow("Technology", change: sectorChange(for: "tech"), isPositive: true)
            sectorRow("Healthcare", change: sectorChange(for: "health"), isPositive: false)
            sectorRow("Financials", change: sectorChange(for: "finance"), isPositive: true)
            sectorRow("Energy", change: sectorChange(for: "energy"), isPositive: false)
            sectorRow("Consumer", change: sectorChange(for: "consumer"), isPositive: true)
        }
    }

    // MARK: - Upcoming Events

    private var upcomingEventsCard: some View {
        intelligenceCard(
            icon: "calendar.badge.clock",
            title: "Upcoming Events",
            tint: .orange
        ) {
            upcomingEventsContent
        }
    }

    private var upcomingEventsContent: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            eventRow(
                date: nextBusinessDay(offset: 1),
                event: "Earnings: Major Tech",
                icon: "chart.bar.doc.horizontal",
                tint: .blue
            )
            eventRow(
                date: nextBusinessDay(offset: 3),
                event: "CPI Report Release",
                icon: "doc.text.magnifyingglass",
                tint: .orange
            )
            eventRow(
                date: nextBusinessDay(offset: 5),
                event: "Fed Chair Speech",
                icon: "person.fill",
                tint: .purple
            )
            eventRow(
                date: nextBusinessDay(offset: 8),
                event: "Jobs Report",
                icon: "person.3.fill",
                tint: .green
            )
        }
    }

    // MARK: - Card Template

    private func intelligenceCard<Content: View>(
        icon: String,
        title: String,
        tint: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            // Card header
            HStack(spacing: HermesDesign.Spacing.xs) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(tint)
                Text(title)
                    .font(.hermesCaptionSmall)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
            }

            content()

            // Push content to top — shorter cards show whitespace at bottom
            Spacer(minLength: 0)
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .frame(width: 240, height: 140, alignment: .top)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
        .hermesShadow(HermesDesign.Elevation.card)
    }

    // MARK: - Sub-Components

    private func intelRow(label: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: HermesDesign.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 9))
                .foregroundStyle(color)
                .frame(width: 14)

            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.primary)
        }
    }

    private func sectorRow(_ name: String, change: String, isPositive: Bool) -> some View {
        HStack {
            Image(systemName: isPositive ? "arrow.up.right" : "arrow.down.right")
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(isPositive ? .green : .red)
                .frame(width: 12)

            Text(name)
                .font(.system(size: 10))
                .foregroundStyle(.primary)

            Spacer()

            Text(change)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(isPositive ? .green : .red)
        }
    }

    private func eventRow(date: String, event: String, icon: String, tint: Color) -> some View {
        HStack(spacing: HermesDesign.Spacing.xs) {
            Image(systemName: icon)
                .font(.system(size: 9))
                .foregroundStyle(tint)
                .frame(width: 14)

            Text(event)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Spacer()

            Text(date)
                .font(.system(size: 9, weight: .medium, design: .monospaced))
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Data Helpers

    private var nextFedMeeting: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        // Approximate next meeting — 6 weeks out
        let nextMeeting = Calendar.current.date(byAdding: .weekOfYear, value: 6, to: Date.now) ?? Date.now
        return formatter.string(from: nextMeeting)
    }

    private var marketExpectation: String {
        // Derive from overall market sentiment
        let avgChange = stocks.isEmpty ? 0 : stocks.map(\.changePercent).reduce(0, +) / Double(stocks.count)
        if avgChange > 0.5 { return "Hold Likely" }
        if avgChange < -0.5 { return "Cut Expected" }
        return "Data Dependent"
    }

    private func sectorChange(for sector: String) -> String {
        // Generate sector-level change from underlying stocks
        let sectorStocks: [MarketData]
        switch sector {
        case "tech":
            sectorStocks = stocks.filter { ["AAPL", "MSFT", "NVDA", "GOOGL", "META", "AMZN"].contains($0.symbol) }
        case "health":
            sectorStocks = stocks.filter { ["JNJ", "UNH", "PFE", "ABT", "MRK"].contains($0.symbol) }
        case "finance":
            sectorStocks = stocks.filter { ["JPM", "BAC", "GS", "MS", "WFC"].contains($0.symbol) }
        case "energy":
            sectorStocks = stocks.filter { ["XOM", "CVX", "COP", "SLB"].contains($0.symbol) }
        default:
            sectorStocks = stocks.filter { ["WMT", "PG", "KO", "PEP", "COST"].contains($0.symbol) }
        }

        let avg: Double
        if sectorStocks.isEmpty {
            // Fallback: simulate based on sector tendency
            avg = Double.random(in: -1.5...1.8)
        } else {
            avg = sectorStocks.map(\.changePercent).reduce(0, +) / Double(sectorStocks.count)
        }

        let sign = avg >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.2f", avg))%"
    }

    private func nextBusinessDay(offset: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        var calendar = Calendar.current
        calendar.firstWeekday = 2 // Monday
        var date = Date.now
        var businessDays = 0
        while businessDays < offset {
            date = calendar.date(byAdding: .day, value: 1, to: date) ?? date
            let weekday = calendar.component(.weekday, from: date)
            if weekday != 1 && weekday != 7 { businessDays += 1 }
        }
        return formatter.string(from: date)
    }
}

// MARK: - Previews

#Preview {
    ScrollView {
        MarketIntelligenceSection(stocks: MockDataProvider.marketData())
    }
}
