//
//  WidgetDataProvider.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation

// MARK: - Widget Data Provider

/// Manages data sharing between the main Hermes app and widget extensions.
///
/// Widgets cannot directly access the main app's SwiftData container,
/// so this provider uses a shared `UserDefaults` suite via an App Group
/// to bridge the data. The main app writes snapshots; widgets read them.
///
/// ## Data Flow
///
/// ```
/// Main App                    App Group UserDefaults              Widget
/// ┌──────────┐    write       ┌──────────────────┐    read        ┌──────────┐
/// │ Content  │ ─────────────→ │ Serialized JSON  │ ─────────────→ │ Timeline │
/// │ Pipeline │                │ (lightweight)    │                │ Provider │
/// └──────────┘                └──────────────────┘                └──────────┘
/// ```
///
/// ## App Group
///
/// Both the main app and widget extension must be configured with the
/// same App Group entitlement: `group.theway.ink.Hermes`
///
/// - SeeAlso: `BriefingWidgetEntry` for Home Screen widget data
/// - SeeAlso: `MarketWidgetEntry` for Lock Screen widget data
enum WidgetDataProvider {

    /// The shared App Group suite identifier.
    static let suiteName = "group.theway.ink.Hermes"

    /// Keys for data stored in the shared UserDefaults.
    enum Key {
        static let briefingData = "widget.briefing.data"
        static let marketData = "widget.market.data"
        static let lastUpdated = "widget.last-updated"
    }

    // MARK: - Shared UserDefaults

    /// The shared `UserDefaults` suite for app–widget communication.
    ///
    /// Returns `nil` if the App Group is not configured in entitlements.
    static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: suiteName)
    }

    // MARK: - Write (Main App → Shared Storage)

    /// Writes briefing data for the Home Screen widget.
    ///
    /// Called by the content pipeline after generating or refreshing
    /// the morning briefing. Encodes a lightweight snapshot suitable
    /// for widget display.
    ///
    /// - Parameter snapshot: The briefing snapshot to share.
    static func writeBriefingSnapshot(_ snapshot: BriefingWidgetSnapshot) {
        guard let defaults = sharedDefaults else { return }
        if let encoded = try? JSONEncoder().encode(snapshot) {
            defaults.set(encoded, forKey: Key.briefingData)
            defaults.set(Date.now.timeIntervalSince1970, forKey: Key.lastUpdated)
        }
    }

    /// Writes market data for the Lock Screen widget.
    ///
    /// Called by the content pipeline after refreshing market data.
    /// Encodes a lightweight snapshot of key indices.
    ///
    /// - Parameter snapshot: The market snapshot to share.
    static func writeMarketSnapshot(_ snapshot: [MarketWidgetItem]) {
        guard let defaults = sharedDefaults else { return }
        if let encoded = try? JSONEncoder().encode(snapshot) {
            defaults.set(encoded, forKey: Key.marketData)
        }
    }

    // MARK: - Read (Widget ← Shared Storage)

    /// Reads the latest briefing snapshot for the Home Screen widget.
    ///
    /// - Returns: The decoded snapshot, or `nil` if no data is available.
    static func readBriefingSnapshot() -> BriefingWidgetSnapshot? {
        guard let defaults = sharedDefaults,
              let data = defaults.data(forKey: Key.briefingData) else {
            return nil
        }
        return try? JSONDecoder().decode(BriefingWidgetSnapshot.self, from: data)
    }

    /// Reads the latest market snapshot for the Lock Screen widget.
    ///
    /// - Returns: The decoded items, or an empty array if none available.
    static func readMarketSnapshot() -> [MarketWidgetItem] {
        guard let defaults = sharedDefaults,
              let data = defaults.data(forKey: Key.marketData) else {
            return []
        }
        return (try? JSONDecoder().decode([MarketWidgetItem].self, from: data)) ?? []
    }

    /// The timestamp of the last data update.
    static var lastUpdated: Date? {
        guard let defaults = sharedDefaults else { return nil }
        let timestamp = defaults.double(forKey: Key.lastUpdated)
        return timestamp > 0 ? Date(timeIntervalSince1970: timestamp) : nil
    }
}

// MARK: - Briefing Widget Snapshot

/// Lightweight data transfer object for the Home Screen briefing widget.
///
/// Contains only the fields needed for widget display — no full
/// enrichment data, no raw AI responses. This keeps the shared
/// storage footprint small and serialization fast.
struct BriefingWidgetSnapshot: Codable, Sendable {
    let date: String
    let greeting: String
    let headline: String
    let subheadlines: [String]
    let themeCount: Int
    let lastRefreshed: Date

    /// Creates a snapshot from a `MorningBriefing` instance.
    init(from briefing: MorningBriefing) {
        self.date = briefing.date
        self.greeting = briefing.greeting
        self.headline = briefing.executiveSummary
        self.subheadlines = briefing.themes.prefix(3).map(\.name)
        self.themeCount = briefing.themes.count
        self.lastRefreshed = .now
    }

    /// Creates a placeholder snapshot for widget previews.
    init(placeholder: Bool = true) {
        self.date = "Sunday, February 9"
        self.greeting = "Good Morning"
        self.headline = "Markets poised for volatile week ahead as Fed signals rate adjustments."
        self.subheadlines = ["Fed Policy Shift", "AI Capex Acceleration", "EU Regulation"]
        self.themeCount = 3
        self.lastRefreshed = .now
    }
}

// MARK: - Market Widget Item

/// Lightweight data transfer object for a single market index in the widget.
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

    /// Creates a widget item from a `MarketData` model.
    init(from marketData: MarketData) {
        self.id = marketData.symbol
        self.symbol = marketData.symbol
        self.name = marketData.name
        self.price = marketData.currentPrice
        self.change = marketData.change
        self.changePercent = marketData.changePercent
    }

    init(symbol: String, name: String, price: Double, change: Double, changePercent: Double) {
        self.id = symbol
        self.symbol = symbol
        self.name = name
        self.price = price
        self.change = change
        self.changePercent = changePercent
    }
}
