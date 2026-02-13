//
//  SettingsViewModel.swift
//  Hermes
//
//  Created for Phase 15: Settings & Appearance.
//
//  Coordinates all Settings state: persona loading, API key status,
//  cache management, AI usage statistics, and data privacy operations.
//
//  - SeeAlso: `SettingsView` for the UI container
//  - SeeAlso: Foundation Vision §9.4 — Settings Architecture

import Foundation
import SwiftData
import os.log

// MARK: - API Key Status

/// Visual status indicator for an API key stored in the Keychain.
enum APIKeyStatus: Sendable {
    /// Key exists and is assumed valid (not yet tested against API).
    case configured
    /// No key found in Keychain.
    case missing
    /// Key was tested and confirmed valid.
    case validated
    /// Key was tested and found invalid.
    case invalid

    var displayName: String {
        switch self {
        case .configured: "Configured"
        case .missing: "Not Set"
        case .validated: "Valid"
        case .invalid: "Invalid"
        }
    }

    var iconName: String {
        switch self {
        case .configured: "checkmark.circle"
        case .missing: "xmark.circle"
        case .validated: "checkmark.seal.fill"
        case .invalid: "exclamationmark.triangle.fill"
        }
    }

    var isHealthy: Bool {
        switch self {
        case .configured, .validated: true
        case .missing, .invalid: false
        }
    }
}

// MARK: - Settings ViewModel

/// State management for the Settings experience.
///
/// Loads persona data from SwiftData, checks API key status from
/// `APIStatusManager` (delegating to `KeychainService`), calculates
/// cache size, and provides data management operations (cache
/// clearing, persona reset, data export).
@Observable
@MainActor
final class SettingsViewModel {

    // MARK: - State

    /// The user's persona loaded from SwiftData.
    var persona: UserPersona?

    /// Status of the Claude API key.
    var claudeKeyStatus: APIKeyStatus = .missing

    /// Formatted cache size string (e.g., "12.3 MB").
    var cacheSize: String = "Calculating…"

    /// Whether initial data is still loading.
    var isLoading: Bool = true

    /// Error message for display.
    var errorMessage: String?

    /// Whether a destructive operation is in progress.
    var isPerformingOperation: Bool = false

    /// Confirmation message after a successful operation.
    var successMessage: String?

    /// Reference to the app state for tier re-detection after key changes.
    private weak var appStateRef: AppState?

    // MARK: - AI Usage Statistics

    /// Total token usage across all AI operations this session.
    var totalTokens: Int = 0

    /// Total AI request count this session.
    var totalRequests: Int = 0

    // MARK: - Logger

    private let log = Logger(subsystem: "theway.ink.Hermes", category: "settings")

    // MARK: - Data Loading

    /// Loads all settings-related data: persona, API key status, cache size, usage.
    ///
    /// Called from `SettingsView.task` when the view appears.
    ///
    /// - Parameters:
    ///   - modelContext: The SwiftData model context for persona queries.
    ///   - appState: The app state for tier re-detection after key changes.
    func loadData(modelContext: ModelContext, appState: AppState) async {
        self.appStateRef = appState
        isLoading = true
        defer { isLoading = false }

        // Load persona (synchronous)
        fetchPersona(from: modelContext)

        // Parallel: API key status + AI usage stats (independent operations)
        async let apiStatus: () = refreshAPIKeyStatus()
        async let usageStats: () = loadAIUsageStatistics()
        _ = await (apiStatus, usageStats)

        // Cache size (synchronous, runs after both complete)
        calculateCacheSize(modelContext: modelContext)
    }

    /// Fetches the user's persona from SwiftData.
    ///
    /// Queries for the most recently created UserPersona. Typically there
    /// should be only one persona per user.
    ///
    /// - Parameter context: The SwiftData model context to fetch from.
    func fetchPersona(from context: ModelContext) {
        let descriptor = FetchDescriptor<UserPersona>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        do {
            self.persona = try context.fetch(descriptor).first
            if persona == nil {
                log.warning("No UserPersona found in SwiftData")
            }
        } catch {
            log.error("Failed to fetch UserPersona: \(error.localizedDescription)")
            self.persona = nil
        }
    }

    // MARK: - API Key Status

    /// Checks whether the Claude API key exists via APIStatusManager.
    func refreshAPIKeyStatus() async {
        await APIStatusManager.shared.refreshStatus(for: .claude)
        let status = APIStatusManager.shared.providerStatuses[.claude] ?? .notConfigured
        claudeKeyStatus = status.isUsable ? .configured : .missing
    }

    /// Validates the Claude API key by making a lightweight API call.
    func validateClaudeKey() async {
        guard claudeKeyStatus != .missing else { return }
        isPerformingOperation = true
        defer { isPerformingOperation = false }

        do {
            // Build a minimal validation prompt
            let prompt = AIPrompt(
                systemPrompt: "Respond with exactly: OK",
                userMessage: "Validate",
                maxTokens: 10,
                operationType: .enrichment
            )

            let _ = try await ClaudeService.shared.complete(prompt: prompt)
            claudeKeyStatus = .validated
            successMessage = "API key validated successfully"
            log.info("Claude API key validated successfully")
        } catch {
            claudeKeyStatus = .invalid
            errorMessage = "API key validation failed"
            log.error("Claude API key validation failed: \(error.localizedDescription)")
        }
    }

    /// Stores a new Claude API key in the Keychain.
    ///
    /// Triggers tier re-detection after storage so the UI reflects
    /// the updated tier immediately.
    ///
    /// - Parameter key: The raw API key string.
    func updateClaudeKey(_ key: String) async {
        guard !key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "API key cannot be empty"
            return
        }

        do {
            try await KeychainService.shared.storeAPIKey(key, for: .claude)
            claudeKeyStatus = .configured
            successMessage = "API key updated"
            log.info("Claude API key updated")
            // Refresh centralized manager so all views stay in sync
            await APIStatusManager.shared.refreshStatus(for: .claude)
            await appStateRef?.detectTier()
        } catch {
            errorMessage = "Failed to store API key"
            log.error("Failed to store Claude API key: \(error.localizedDescription)")
        }
    }

    /// Removes the Claude API key from the Keychain.
    ///
    /// Triggers tier re-detection after removal.
    func removeClaudeKey() async {
        do {
            try await KeychainService.shared.deleteAPIKey(for: .claude)
            claudeKeyStatus = .missing
            successMessage = "API key removed"
            log.info("Claude API key removed")
            // Refresh centralized manager so all views stay in sync
            await APIStatusManager.shared.refreshStatus(for: .claude)
            await appStateRef?.detectTier()
        } catch {
            errorMessage = "Failed to remove API key"
            log.error("Failed to remove Claude API key: \(error.localizedDescription)")
        }
    }

    /// Calculates the cache size by examining the actual SwiftData store
    /// and estimating content item storage.
    ///
    /// - Parameter modelContext: The SwiftData context for content queries.
    private func calculateCacheSize(modelContext: ModelContext) {
        let cacheSizeBytes = estimateCacheSizeBytes(modelContext: modelContext)
        cacheSize = formatBytes(cacheSizeBytes)
    }

    /// Estimates cache storage by querying SwiftData item counts.
    ///
    /// Uses a two-pronged approach:
    /// 1. Attempts to measure the actual SQLite file size on disk
    /// 2. Falls back to heuristic estimation from item counts
    ///
    /// - Parameter modelContext: The SwiftData context for queries.
    /// - Returns: Estimated cache size in bytes.
    private func estimateCacheSizeBytes(modelContext: ModelContext) -> Int64 {
        // Strategy 1: Check actual SQLite file size
        let storeURL = modelContext.container.configurations.first?.url
        if let storeURL,
           FileManager.default.fileExists(atPath: storeURL.path()) {
            do {
                let attrs = try FileManager.default.attributesOfItem(atPath: storeURL.path())
                if let fileSize = attrs[.size] as? Int64 {
                    return fileSize
                }
            } catch {
                log.debug("Could not read store file size: \(error.localizedDescription)")
            }
        }

        // Strategy 2: Estimate from item counts
        let contentCount = (try? modelContext.fetchCount(FetchDescriptor<ContentItem>())) ?? 0
        let enrichmentCount = (try? modelContext.fetchCount(FetchDescriptor<EnrichmentData>())) ?? 0
        let reportCount = (try? modelContext.fetchCount(FetchDescriptor<Report>())) ?? 0

        // Approximate sizes: content ~3KB, enrichment ~2KB, report ~5KB
        let estimated = Int64(contentCount) * 3_000
            + Int64(enrichmentCount) * 2_000
            + Int64(reportCount) * 5_000

        return max(estimated, 0)
    }

    /// Formats a byte count into a human-readable string.
    private func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }

    /// Clears cached content items older than the retention period.
    ///
    /// - Parameter modelContext: The SwiftData model context.
    func clearCache(modelContext: ModelContext) async {
        isPerformingOperation = true
        defer { isPerformingOperation = false }

        do {
            let cutoffDate = Calendar.current.date(
                byAdding: .day,
                value: -1, // Clear all but today's content
                to: .now
            ) ?? .now

            let descriptor = FetchDescriptor<ContentItem>(
                predicate: #Predicate { item in
                    item.publishedAt < cutoffDate && !item.isSaved
                }
            )

            let items = try modelContext.fetch(descriptor)
            for item in items {
                modelContext.delete(item)
            }

            try modelContext.save()
            calculateCacheSize(modelContext: modelContext)
            successMessage = "Cache cleared — \(items.count) items removed"
            log.info("Cache cleared: \(items.count) items removed")
        } catch {
            errorMessage = "Failed to clear cache"
            log.error("Cache clear failed: \(error.localizedDescription)")
        }
    }

    /// Resets learned personalization data (signals, affinities, patterns)
    /// while preserving the user's profile (industry, interests, API keys).
    ///
    /// - Parameter modelContext: The SwiftData model context.
    func resetPersonalization(modelContext: ModelContext) async {
        isPerformingOperation = true
        defer { isPerformingOperation = false }

        do {
            // Delete all interaction signals
            let signalDescriptor = FetchDescriptor<InteractionSignal>()
            let signals = try modelContext.fetch(signalDescriptor)
            for signal in signals {
                modelContext.delete(signal)
            }

            // Delete all legacy topic affinities
            let affinityDescriptor = FetchDescriptor<TopicAffinity>()
            let affinities = try modelContext.fetch(affinityDescriptor)
            for affinity in affinities {
                modelContext.delete(affinity)
            }

            // Delete Phase 16 computed affinities
            try modelContext.delete(model: Affinity.self)

            // Delete time and depth patterns
            try modelContext.delete(model: TimePatternData.self)
            try modelContext.delete(model: DepthPatternData.self)

            try modelContext.save()

            // Reset AI usage tracking
            await ClaudeService.shared.resetUsage()
            totalTokens = 0
            totalRequests = 0

            let totalCleared = signals.count + affinities.count
            successMessage = "Personalization reset — \(totalCleared) signals/affinities and all patterns cleared"
            log.info("Personalization reset: \(signals.count) signals, \(affinities.count) legacy affinities, computed affinities, time/depth patterns cleared")
        } catch {
            errorMessage = "Failed to reset personalization"
            log.error("Personalization reset failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Profile Refresh

    /// Manually triggers personalization recalculation based on recent user activity.
    ///
    /// Runs the same full pipeline as the automatic 12-hour background recalculation:
    /// signal consolidation → affinity merging → pattern analysis → persistence.
    ///
    /// - Parameter modelContext: The SwiftData model context.
    func refreshPersonalizationProfile(modelContext: ModelContext) async {
        guard !isPerformingOperation else { return }
        isPerformingOperation = true

        await PersonalizationEngine.shared.runRecalculation(modelContext: modelContext)

        isPerformingOperation = false
        successMessage = "Your profile has been updated based on your recent activity."
        log.info("Manual profile refresh completed")
    }

    // MARK: - Data Export

    /// Generates a JSON export of all user data including personalization.
    ///
    /// - Parameter modelContext: The SwiftData model context.
    /// - Returns: URL to the exported JSON file, or nil on failure.
    func exportData(modelContext: ModelContext) async -> URL? {
        isPerformingOperation = true
        defer { isPerformingOperation = false }

        do {
            var exportData: [String: Any] = [:]
            exportData["exportDate"] = ISO8601DateFormatter().string(from: .now)
            exportData["appVersion"] = AppConstants.App.version

            // Export persona
            if let persona {
                exportData["primaryIndustry"] = persona.primaryIndustry?.sectorName ?? "None"
                exportData["secondaryInterests"] = persona.secondaryInterests.map(\.sectorName)
                exportData["crossSectorTags"] = persona.crossSectorTagIds
                exportData["preferredDepth"] = persona.preferredDepthRaw
                exportData["notificationTier"] = persona.notificationTierRaw
            }

            // Export signal count
            let signalDescriptor = FetchDescriptor<InteractionSignal>()
            let signalCount = (try? modelContext.fetchCount(signalDescriptor)) ?? 0
            exportData["interactionSignalCount"] = signalCount

            // Export saved items count
            let savedDescriptor = FetchDescriptor<ContentItem>(
                predicate: #Predicate { $0.isSaved }
            )
            let savedCount = (try? modelContext.fetchCount(savedDescriptor)) ?? 0
            exportData["savedItemCount"] = savedCount

            // Export computed affinities
            let affinities = PersonalizationEngine.shared.currentAffinities(modelContext: modelContext)
            let affinityExport = affinities.map { affinity -> [String: Any] in
                [
                    "category": affinity.categoryRaw,
                    "key": affinity.key,
                    "score": affinity.score,
                    "signalCount": affinity.signalCount
                ]
            }
            exportData["affinities"] = affinityExport

            // Export time patterns
            let timeDescriptor = FetchDescriptor<TimePatternData>()
            if let timePattern = try? modelContext.fetch(timeDescriptor).first {
                exportData["timePattern"] = [
                    "peakHour": timePattern.peakHour,
                    "peakDayOfWeek": timePattern.peakDayOfWeek,
                    "averageSessionDuration": timePattern.averageSessionDuration,
                    "sessionCount": timePattern.sessionCount,
                    "hourlyDistribution": timePattern.hourlyDistribution
                ] as [String: Any]
            }

            // Export depth patterns
            let depthDescriptor = FetchDescriptor<DepthPatternData>()
            if let depthPattern = try? modelContext.fetch(depthDescriptor).first {
                exportData["depthPattern"] = [
                    "briefFraction": depthPattern.briefFraction,
                    "standardFraction": depthPattern.standardFraction,
                    "deepFraction": depthPattern.deepFraction,
                    "preferredDepth": depthPattern.preferredDepth.rawValue,
                    "interactionCount": depthPattern.interactionCount
                ] as [String: Any]
            }

            // Write to temp file
            let jsonData = try JSONSerialization.data(
                withJSONObject: exportData,
                options: [.prettyPrinted, .sortedKeys]
            )

            let fileName = "hermes_export_\(DateFormatter.filenameDateFormatter.string(from: .now)).json"
            let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
            try jsonData.write(to: tempURL)

            successMessage = "Data exported successfully"
            log.info("Data exported to \(tempURL.lastPathComponent)")
            return tempURL
        } catch {
            errorMessage = "Failed to export data"
            log.error("Data export failed: \(error.localizedDescription)")
            return nil
        }
    }

    // MARK: - AI Usage Statistics

    /// Loads accumulated AI usage from ClaudeService.
    private func loadAIUsageStatistics() async {
        let usage = await ClaudeService.shared.totalUsage()
        totalTokens = usage.totalTokens
        totalRequests = usage.requestCount
    }

    // MARK: - Persona Updates

    /// Saves modifications to the user persona.
    ///
    /// - Parameter modelContext: The SwiftData model context.
    func savePersona(modelContext: ModelContext) {
        guard let persona else { return }
        persona.lastModifiedAt = .now
        do {
            try modelContext.save()
            successMessage = "Preferences saved"
            log.info("Persona saved")
        } catch {
            errorMessage = "Failed to save preferences"
            log.error("Persona save failed: \(error.localizedDescription)")
        }
    }



    /// Dismisses transient messages after a delay.
    func dismissMessages() {
        Task {
            try? await Task.sleep(for: .seconds(3))
            successMessage = nil
            errorMessage = nil
        }
    }
}

// MARK: - DateFormatter Extension

private extension DateFormatter {
    /// Date formatter for export filenames (e.g., "2026-02-09").
    static let filenameDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}
