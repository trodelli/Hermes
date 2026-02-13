//
//  BriefingWidget.swift
//  Hermes Widgets
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import WidgetKit
import SwiftUI

// MARK: - Briefing Timeline Provider

/// Provides timeline entries for the Home Screen briefing widget.
///
/// Reads briefing data from the shared App Group `UserDefaults`
/// written by the main Hermes app. Refreshes hourly to stay current
/// with the app's content pipeline cadence.
struct BriefingTimelineProvider: TimelineProvider {

    func placeholder(in context: Context) -> BriefingEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (BriefingEntry) -> Void) {
        let entry = loadCurrentEntry()
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BriefingEntry>) -> Void) {
        let entry = loadCurrentEntry()
        // Refresh hourly to match the app's content refresh cadence
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 1, to: .now) ?? .now
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        completion(timeline)
    }

    private func loadCurrentEntry() -> BriefingEntry {
        if let snapshot = WidgetDataProvider.readBriefingSnapshot() {
            return BriefingEntry(
                date: .now,
                greeting: snapshot.greeting,
                headline: snapshot.headline,
                subheadlines: snapshot.subheadlines,
                themeCount: snapshot.themeCount,
                briefingDate: snapshot.date,
                hasData: true
            )
        }
        return .placeholder
    }
}

// MARK: - Briefing Entry

/// Timeline entry for the briefing widget.
struct BriefingEntry: TimelineEntry {
    let date: Date
    let greeting: String
    let headline: String
    let subheadlines: [String]
    let themeCount: Int
    let briefingDate: String
    let hasData: Bool

    static let placeholder = BriefingEntry(
        date: .now,
        greeting: "Good Morning",
        headline: "Markets poised for volatile week ahead as Federal Reserve signals rate adjustments.",
        subheadlines: ["Fed Policy Shift", "AI Capex Acceleration", "EU Regulation"],
        themeCount: 3,
        briefingDate: "Sunday, February 9",
        hasData: false
    )
}

// MARK: - Briefing Widget

/// Home Screen widget displaying the daily intelligence briefing summary.
///
/// Supports three sizes with progressive information density:
/// - **Small:** Lead headline only
/// - **Medium:** Lead headline + 2 theme names
/// - **Large:** Lead headline + 3 themes + briefing date
///
/// Tapping the widget deep-links into the Home tab of Hermes.
///
/// - SeeAlso: Foundation Vision §15.2 — Widget Support
/// - SeeAlso: PRD REQ-APL-002
struct BriefingWidget: Widget {
    let kind = "com.hermes.widget.briefing"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BriefingTimelineProvider()) { entry in
            BriefingWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    briefingBackground
                }
        }
        .configurationDisplayName("Morning Brief")
        .description("Your daily intelligence digest at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }

    private var briefingBackground: some View {
        LinearGradient(
            colors: [
                Color.orange.opacity(0.85),
                Color.orange.opacity(0.6),
                Color(.systemBackground).opacity(0.3)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

// MARK: - Briefing Widget View

/// The view rendered inside the briefing widget.
struct BriefingWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: BriefingEntry

    var body: some View {
        switch family {
        case .systemSmall:
            smallView
        case .systemMedium:
            mediumView
        case .systemLarge:
            largeView
        default:
            smallView
        }
    }

    // MARK: - Small

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "sun.max.fill")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.9))
                Text("Brief")
                    .font(.caption.bold())
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
            }

            Spacer()

            Text(entry.headline)
                .font(.caption)
                .foregroundStyle(.white)
                .lineLimit(4)
                .fixedSize(horizontal: false, vertical: true)

            if entry.hasData {
                Text(entry.briefingDate)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.6))
            } else {
                Text("Open Hermes to load")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Medium

    private var mediumView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "sun.max.fill")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.9))
                Text(entry.greeting)
                    .font(.caption.bold())
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                Text(entry.briefingDate)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.6))
            }

            Text(entry.headline)
                .font(.callout)
                .foregroundStyle(.white)
                .lineLimit(2)

            Spacer()

            HStack(spacing: 8) {
                ForEach(entry.subheadlines.prefix(3), id: \.self) { theme in
                    Text(theme)
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.white.opacity(0.2))
                        .clipShape(Capsule())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Large

    private var largeView: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Header
            HStack {
                Image(systemName: "sun.max.fill")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
                Text(entry.greeting)
                    .font(.subheadline.bold())
                    .foregroundStyle(.white.opacity(0.9))
                Spacer()
                Text(entry.briefingDate)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.6))
            }

            // Headline
            Text(entry.headline)
                .font(.callout)
                .foregroundStyle(.white)
                .lineLimit(3)

            Divider()
                .background(.white.opacity(0.3))

            // Themes
            Text("KEY THEMES")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.5))
                .tracking(1)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(entry.subheadlines.prefix(3), id: \.self) { theme in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(.white.opacity(0.6))
                            .frame(width: 5, height: 5)
                        Text(theme)
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.9))
                        Spacer()
                    }
                }
            }

            Spacer()

            // Footer
            HStack {
                if entry.themeCount > 3 {
                    Text("+\(entry.themeCount - 3) more themes")
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.5))
                }
                Spacer()
                Text("Hermes")
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white.opacity(0.4))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Previews

#Preview("Small", as: .systemSmall) {
    BriefingWidget()
} timeline: {
    BriefingEntry.placeholder
}

#Preview("Medium", as: .systemMedium) {
    BriefingWidget()
} timeline: {
    BriefingEntry.placeholder
}

#Preview("Large", as: .systemLarge) {
    BriefingWidget()
} timeline: {
    BriefingEntry.placeholder
}
