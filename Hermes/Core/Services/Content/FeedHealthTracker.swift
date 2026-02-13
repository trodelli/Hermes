//
//  FeedHealthTracker.swift
//  Hermes
//
//  Created by Thomas Rodelli on 11/02/2026.
//

import Foundation
import os.log

// MARK: - Feed Health Record

/// Encapsulates the health history of a single RSS or podcast feed.
///
/// Tracks success/failure counts, consecutive failures for auto-disabling,
/// and average item counts for trending analysis.
struct FeedHealthRecord: Codable, Sendable, Identifiable {
    var id: String { feedURL }

    let feedName: String
    let feedURL: String
    var lastSuccessDate: Date?
    var lastFailureDate: Date?
    var consecutiveFailures: Int
    var lastError: String?
    var totalSuccesses: Int
    var totalFailures: Int
    var averageItemCount: Double

    /// Whether this feed has been auto-disabled due to repeated failures.
    var isAutoDisabled: Bool {
        consecutiveFailures >= FeedHealthTracker.autoDisableThreshold
    }

    /// Health status for UI display.
    var status: FeedHealthStatus {
        if isAutoDisabled { return .disabled }
        if consecutiveFailures > 0 { return .failing }
        if lastSuccessDate == nil { return .unknown }
        return .healthy
    }
}

// MARK: - Feed Health Status

/// Visual status indicator for feed health in the Settings UI.
enum FeedHealthStatus: String, Codable, Sendable {
    case healthy   // Green  — last fetch succeeded
    case failing   // Yellow — recent failures but not yet disabled
    case disabled  // Red    — auto-disabled after consecutive failures
    case unknown   // Gray   — no data yet
}

// MARK: - Feed Health Tracker

/// Tracks per-feed success and failure history across pipeline runs.
///
/// Persists health records to `UserDefaults` and surfaces them
/// for display in Settings. Feeds that fail 5+ consecutive times
/// are auto-disabled until manually re-enabled by the user.
///
/// Usage:
/// ```swift
/// // After a successful feed fetch:
/// FeedHealthTracker.shared.recordSuccess(feedName: "TechCrunch", feedURL: url, itemCount: 12)
///
/// // After a failed feed fetch:
/// FeedHealthTracker.shared.recordFailure(feedName: "TechCrunch", feedURL: url, error: "HTTP 404")
///
/// // Check if a feed should be skipped:
/// if FeedHealthTracker.shared.isDisabled(feedURL: url) { ... }
/// ```
///
/// - SeeAlso: `ContentPipeline` for integration points
/// - SeeAlso: `SettingsView` for UI display
@MainActor
@Observable
final class FeedHealthTracker: @unchecked Sendable {

    // MARK: - Shared Instance

    static let shared = FeedHealthTracker()

    // MARK: - Constants

    /// Number of consecutive failures before a feed is auto-disabled.
    static let autoDisableThreshold = 5

    /// UserDefaults key for persisted health records.
    private static let storageKey = "feedHealthRecords"

    // MARK: - State

    /// All tracked feed health records, keyed by feed URL.
    private(set) var records: [String: FeedHealthRecord] = [:]

    // MARK: - Initialization

    private init() {
        loadRecords()
    }

    // MARK: - Recording

    /// Records a successful feed fetch.
    ///
    /// Updates the consecutive failure count to 0, increments
    /// the success count, and updates the rolling average item count.
    ///
    /// - Parameters:
    ///   - feedName: Display name of the feed.
    ///   - feedURL: Canonical URL of the feed.
    ///   - itemCount: Number of items returned by the feed.
    func recordSuccess(feedName: String, feedURL: String, itemCount: Int) {
        var record = records[feedURL] ?? newRecord(feedName: feedName, feedURL: feedURL)
        record.lastSuccessDate = .now
        record.consecutiveFailures = 0
        record.lastError = nil
        record.totalSuccesses += 1

        // Rolling average: weighted towards recent result
        let total = Double(record.totalSuccesses)
        record.averageItemCount = record.averageItemCount * ((total - 1) / total) + Double(itemCount) / total

        records[feedURL] = record
        saveRecords()
    }

    /// Records a failed feed fetch.
    ///
    /// Increments the consecutive failure count. If the threshold
    /// is reached, the feed is auto-disabled.
    ///
    /// - Parameters:
    ///   - feedName: Display name of the feed.
    ///   - feedURL: Canonical URL of the feed.
    ///   - error: Human-readable error description.
    func recordFailure(feedName: String, feedURL: String, error: String) {
        var record = records[feedURL] ?? newRecord(feedName: feedName, feedURL: feedURL)
        record.lastFailureDate = .now
        record.consecutiveFailures += 1
        record.lastError = error
        record.totalFailures += 1

        if record.isAutoDisabled {
            os.Logger.content.warning("Feed '\(feedName)' auto-disabled after \(record.consecutiveFailures) consecutive failures")
        }

        records[feedURL] = record
        saveRecords()
    }

    // MARK: - Queries

    /// Whether a feed is currently disabled due to repeated failures.
    ///
    /// - Parameter feedURL: Canonical URL of the feed.
    /// - Returns: `true` if the feed should be skipped.
    func isDisabled(feedURL: String) -> Bool {
        records[feedURL]?.isAutoDisabled ?? false
    }

    /// All records sorted by feed name for display.
    var sortedRecords: [FeedHealthRecord] {
        records.values.sorted { $0.feedName < $1.feedName }
    }

    /// Summary string for pipeline log output.
    ///
    /// Example: `"Feed Health: 12/16 healthy, 3 failing (MIT Tech, Hard Fork, NVIDIA), 1 disabled"`
    var summaryLog: String {
        let all = records.values
        let healthy = all.filter { $0.status == .healthy }.count
        let failing = all.filter { $0.status == .failing }
        let disabled = all.filter { $0.status == .disabled }

        var parts: [String] = ["\(healthy)/\(all.count) healthy"]

        if !failing.isEmpty {
            let names = failing.map(\.feedName).joined(separator: ", ")
            parts.append("\(failing.count) failing (\(names))")
        }
        if !disabled.isEmpty {
            let names = disabled.map(\.feedName).joined(separator: ", ")
            parts.append("\(disabled.count) disabled (\(names))")
        }

        return "Feed Health: \(parts.joined(separator: ", "))"
    }

    // MARK: - Management

    /// Resets a disabled feed so it will be retried on the next pipeline run.
    ///
    /// - Parameter feedURL: Canonical URL of the feed to re-enable.
    func resetFeed(feedURL: String) {
        guard var record = records[feedURL] else { return }
        record.consecutiveFailures = 0
        record.lastError = nil
        records[feedURL] = record
        saveRecords()
        os.Logger.content.info("Feed '\(record.feedName)' manually re-enabled")
    }

    /// Resets all auto-disabled feeds on a fresh app launch.
    ///
    /// Prevents permanently-dead feeds when failures were caused by
    /// transient issues (network blips, Xcode build restarts, etc.).
    /// Called once per app launch from `HermesApp.init`.
    func resetDisabledFeedsOnLaunch() {
        var resetCount = 0
        for (url, record) in records where record.isAutoDisabled {
            var updated = record
            updated.consecutiveFailures = 0
            updated.lastError = nil
            records[url] = updated
            resetCount += 1
        }
        if resetCount > 0 {
            saveRecords()
            os.Logger.content.info("Feed health: reset \(resetCount) auto-disabled feed(s) on launch")
        }
    }

    // MARK: - Persistence

    private func loadRecords() {
        guard let data = UserDefaults.standard.data(forKey: Self.storageKey) else { return }
        do {
            records = try JSONDecoder().decode([String: FeedHealthRecord].self, from: data)
        } catch {
            os.Logger.persistence.warning("Failed to load feed health records: \(error.localizedDescription)")
        }
    }

    private func saveRecords() {
        do {
            let data = try JSONEncoder().encode(records)
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        } catch {
            os.Logger.persistence.warning("Failed to save feed health records: \(error.localizedDescription)")
        }
    }

    private func newRecord(feedName: String, feedURL: String) -> FeedHealthRecord {
        FeedHealthRecord(
            feedName: feedName,
            feedURL: feedURL,
            lastSuccessDate: nil,
            lastFailureDate: nil,
            consecutiveFailures: 0,
            lastError: nil,
            totalSuccesses: 0,
            totalFailures: 0,
            averageItemCount: 0
        )
    }
}
