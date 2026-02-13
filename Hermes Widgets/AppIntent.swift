//
//  AppIntent.swift
//  Hermes Widgets
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import AppIntents
import WidgetKit

// MARK: - Get Daily Brief Intent

/// Siri Shortcut: "Give me my Hermes briefing"
///
/// Returns the morning briefing summary as a spoken/displayed result.
/// Available in the Shortcuts app and via Siri voice activation.
///
/// - SeeAlso: PRD REQ-APL-003 AC1, AC2
struct GetDailyBriefIntent: AppIntent {
    static var title: LocalizedStringResource = "Get Daily Brief"
    static var description: IntentDescription = "Get your personalized morning intelligence briefing from Hermes."

    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        if let snapshot = WidgetDataProvider.readBriefingSnapshot() {
            var response = "\(snapshot.greeting). \(snapshot.headline)"
            if !snapshot.subheadlines.isEmpty {
                response += " Key themes today: \(snapshot.subheadlines.joined(separator: ", "))."
            }
            return .result(dialog: IntentDialog(stringLiteral: response))
        } else {
            return .result(dialog: "Your briefing isn't ready yet. Open Hermes to generate today's intelligence digest.")
        }
    }
}

// MARK: - Check Markets Intent

/// Siri Shortcut: "Check markets on Hermes"
///
/// Returns a concise market summary with key index performance.
struct CheckMarketsIntent: AppIntent {
    static var title: LocalizedStringResource = "Check Markets"
    static var description: IntentDescription = "Get a quick market snapshot from Hermes."

    static var openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let items = WidgetDataProvider.readMarketSnapshot()
        if items.isEmpty {
            return .result(dialog: "Market data isn't available yet. Open Hermes to load the latest market information.")
        }

        let summaries = items.prefix(3).map { item in
            "\(item.name) is \(item.isPositive ? "up" : "down") \(String(format: "%.1f", abs(item.changePercent))) percent"
        }
        let response = "Here's your market snapshot. \(summaries.joined(separator: ". "))."
        return .result(dialog: IntentDialog(stringLiteral: response))
    }
}

// MARK: - Open Hermes Intent

/// Opens the Hermes app to a specific tab.
///
/// Used as a secondary action in Shortcuts workflows.
struct OpenHermesIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Hermes"
    static var description: IntentDescription = "Open the Hermes app."

    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        .result()
    }
}

// MARK: - App Shortcuts Provider

/// Exposes Hermes intents to the Shortcuts app with suggested phrases.
///
/// These shortcuts appear in the Shortcuts app gallery and can be
/// triggered via Siri with the specified phrases.
///
/// - SeeAlso: PRD REQ-APL-003 AC3
struct HermesShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: GetDailyBriefIntent(),
            phrases: [
                "Give me my \(.applicationName) briefing",
                "What's in my \(.applicationName) brief",
                "\(.applicationName) morning brief"
            ],
            shortTitle: "Daily Brief",
            systemImageName: "sun.max.fill"
        )

        AppShortcut(
            intent: CheckMarketsIntent(),
            phrases: [
                "Check markets on \(.applicationName)",
                "\(.applicationName) market snapshot",
                "How are the markets on \(.applicationName)"
            ],
            shortTitle: "Check Markets",
            systemImageName: "chart.line.uptrend.xyaxis"
        )
    }
}
