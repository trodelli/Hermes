//
//  MarketSnapshotWidget.swift
//  Hermes Widgets
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import WidgetKit
import SwiftUI

// MARK: - Market Timeline Provider

/// Provides timeline entries for the Lock Screen market snapshot widget.
///
/// Reads market data from the shared App Group `UserDefaults`.
/// Refreshes hourly to align with the app's market data update cadence.
struct MarketTimelineProvider: TimelineProvider {

    func placeholder(in context: Context) -> MarketEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (MarketEntry) -> Void) {
        completion(loadCurrentEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MarketEntry>) -> Void) {
        let entry = loadCurrentEntry()
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }

    private func loadCurrentEntry() -> MarketEntry {
        let items = WidgetDataProvider.readMarketSnapshot()
        if items.isEmpty {
            return .placeholder
        }
        return MarketEntry(date: .now, items: items, hasData: true)
    }
}

// MARK: - Market Entry

/// Timeline entry for the market snapshot widget.
struct MarketEntry: TimelineEntry {
    let date: Date
    let items: [MarketWidgetItem]
    let hasData: Bool

    static let placeholder = MarketEntry(
        date: .now,
        items: [
            MarketWidgetItem(id: "SPX", symbol: "SPX", name: "S&P 500", price: 5123.45, change: 42.31, changePercent: 0.83),
            MarketWidgetItem(id: "IXIC", symbol: "IXIC", name: "NASDAQ", price: 16234.12, change: -56.78, changePercent: -0.35),
            MarketWidgetItem(id: "DJI", symbol: "DJI", name: "Dow Jones", price: 38567.89, change: 123.45, changePercent: 0.32)
        ],
        hasData: false
    )
}

// MARK: - Market Snapshot Widget

/// Lock Screen and accessory widget showing a market data snapshot.
///
/// Supports Lock Screen widget families:
/// - **Circular:** Single index with directional indicator
/// - **Rectangular:** Three key indices with change percentages
/// - **Inline:** Compact text summary of lead index
///
/// Also supports small Home Screen size for market-focused users.
///
/// - SeeAlso: Foundation Vision §15.2 — Widget Support
/// - SeeAlso: PRD REQ-APL-002 AC2
struct MarketSnapshotWidget: Widget {
    let kind = "com.hermes.widget.market-snapshot"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MarketTimelineProvider()) { entry in
            MarketWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    Color(.systemBackground)
                }
        }
        .configurationDisplayName("Market Snapshot")
        .description("Key market indices at a glance.")
        .supportedFamilies([
            .accessoryCircular,
            .accessoryRectangular,
            .accessoryInline,
            .systemSmall
        ])
    }
}

// MARK: - Market Widget View

/// The view rendered inside the market snapshot widget.
struct MarketWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: MarketEntry

    var body: some View {
        switch family {
        case .accessoryCircular:
            circularView
        case .accessoryRectangular:
            rectangularView
        case .accessoryInline:
            inlineView
        case .systemSmall:
            smallView
        default:
            circularView
        }
    }

    // MARK: - Circular (Lock Screen)

    /// Single index change displayed in a circular gauge.
    private var circularView: some View {
        VStack(spacing: 2) {
            if let lead = entry.items.first {
                Text(lead.symbol)
                    .font(.caption2)
                    .fontWeight(.bold)
                    .minimumScaleFactor(0.8)

                Image(systemName: lead.isPositive ? "arrow.up.right" : "arrow.down.right")
                    .font(.caption)
                    .fontWeight(.bold)

                Text(lead.formattedChange)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .minimumScaleFactor(0.7)
            } else {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.title3)
                Text("--")
                    .font(.caption2)
            }
        }
        .widgetAccentable()
    }

    // MARK: - Rectangular (Lock Screen)

    /// Three key indices with change percentages.
    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(entry.items.prefix(3)) { item in
                HStack {
                    Text(item.symbol)
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .frame(width: 36, alignment: .leading)

                    Spacer()

                    Image(systemName: item.isPositive ? "arrow.up.right" : "arrow.down.right")
                        .font(.system(size: 8))
                        .fontWeight(.bold)

                    Text(item.formattedChange)
                        .font(.caption2)
                        .fontWeight(.medium)
                        .frame(width: 48, alignment: .trailing)
                }
            }
        }
        .widgetAccentable()
    }

    // MARK: - Inline (Lock Screen)

    /// Compact single-line market summary.
    private var inlineView: some View {
        if let lead = entry.items.first {
            Text("\(lead.symbol) \(lead.formattedChange)")
        } else {
            Text("Markets --")
        }
    }

    // MARK: - Small (Home Screen)

    /// Compact Home Screen widget showing key indices.
    private var smallView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("Markets")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Spacer()
            }

            Spacer()

            VStack(alignment: .leading, spacing: 4) {
                ForEach(entry.items.prefix(3)) { item in
                    HStack {
                        Text(item.symbol)
                            .font(.caption2)
                            .fontWeight(.semibold)
                        Spacer()
                        Image(systemName: item.isPositive ? "arrow.up.right" : "arrow.down.right")
                            .font(.system(size: 8))
                            .foregroundStyle(item.isPositive ? .green : .red)
                        Text(item.formattedChange)
                            .font(.caption2)
                            .foregroundStyle(item.isPositive ? .green : .red)
                    }
                }
            }

            if !entry.hasData {
                Text("Open Hermes to load")
                    .font(.system(size: 8))
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Previews

#Preview("Circular", as: .accessoryCircular) {
    MarketSnapshotWidget()
} timeline: {
    MarketEntry.placeholder
}

#Preview("Rectangular", as: .accessoryRectangular) {
    MarketSnapshotWidget()
} timeline: {
    MarketEntry.placeholder
}

#Preview("Small", as: .systemSmall) {
    MarketSnapshotWidget()
} timeline: {
    MarketEntry.placeholder
}
