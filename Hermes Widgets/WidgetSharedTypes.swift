//
//  WidgetSharedTypes.swift
//  Hermes Widgets
//
//  Created by Thomas Rodelli on 09/02/2026.
//
//  Lightweight data transfer types shared between the main app
//  and widget extension. Duplicated here because widget extensions
//  cannot import the main app module. Changes to these types must
//  be kept in sync with WidgetDataProvider.swift in the main app.
//

import Foundation

// MARK: - Widget Data Provider (Widget-Side Reader)

/// Reads data written by the main Hermes app via App Group UserDefaults.
enum WidgetDataProvider {

    static let suiteName = "group.theway.ink.Hermes"

    enum Key {
        static let briefingData = "widget.briefing.data"
        static let marketData = "widget.market.data"
        static let lastUpdated = "widget.last-updated"
    }

    static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: suiteName)
    }

    /// Reads the latest briefing snapshot.
    static func readBriefingSnapshot() -> BriefingWidgetSnapshot? {
        guard let defaults = sharedDefaults,
              let data = defaults.data(forKey: Key.briefingData) else {
            return nil
        }
        return try? JSONDecoder().decode(BriefingWidgetSnapshot.self, from: data)
    }

    /// Reads the latest market snapshot.
    static func readMarketSnapshot() -> [MarketWidgetItem] {
        guard let defaults = sharedDefaults,
              let data = defaults.data(forKey: Key.marketData) else {
            return []
        }
        return (try? JSONDecoder().decode([MarketWidgetItem].self, from: data)) ?? []
    }
}

// MARK: - Briefing Widget Snapshot

/// Lightweight Codable DTO for the briefing widget.
///
/// Must stay in sync with the identically named struct in
/// `WidgetDataProvider.swift` in the main Hermes target.
struct BriefingWidgetSnapshot: Codable, Sendable {
    let date: String
    let greeting: String
    let headline: String
    let subheadlines: [String]
    let themeCount: Int
    let lastRefreshed: Date
}

// MARK: - Market Widget Item

/// Lightweight Codable DTO for a single market index in the widget.
///
/// Must stay in sync with the identically named struct in
/// `WidgetDataProvider.swift` in the main Hermes target.
struct MarketWidgetItem: Codable, Sendable, Identifiable {
    let id: String
    let symbol: String
    let name: String
    let price: Double
    let change: Double
    let changePercent: Double

    var isPositive: Bool { change >= 0 }

    var formattedChange: String {
        let sign = change >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.1f", changePercent))%"
    }
}
