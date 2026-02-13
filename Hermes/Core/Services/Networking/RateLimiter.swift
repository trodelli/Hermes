//
//  RateLimiter.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 13/02/2026 — Added pruning + hard cap in recordRequest
//  to bound timestamp array growth (Phase 4, item 4.3).
//

import Foundation
import os.log

// MARK: - Rate Limiter

/// Actor-isolated rate limiter with per-provider token buckets.
///
/// Each API provider has its own rate-limit strategy:
/// - **Per-minute:** Claude, Finnhub — sliding window of request timestamps
/// - **Per-day:** NewsAPI, Alpha Vantage — daily quota tracking
/// - **Interval:** arXiv — minimum delay between requests
/// - **None:** RSS — no rate limiting
///
/// The limiter blocks callers (using async suspension) when the
/// limit is reached, rather than throwing errors. This ensures
/// requests are naturally paced without burdening callers with
/// retry logic for rate-limit scenarios.
///
/// - SeeAlso: `AppConstants.RateLimit` for provider-specific limits
/// - SeeAlso: Technical Architecture Document §6.3
actor RateLimiter {

    // MARK: Shared Instance

    static let shared = RateLimiter()

    // MARK: Private State

    /// Timestamps of recent requests per provider.
    private var requestTimestamps: [APIProvider: [Date]] = [:]
    /// Daily request counts per provider.
    private var dailyCounts: [APIProvider: (date: Date, count: Int)] = [:]

    // MARK: Initialization

    private init() {}

    // MARK: Public API

    /// Acquires permission to make a request for the given provider.
    ///
    /// If the rate limit has been reached, this method suspends
    /// until a slot becomes available. Callers do not need to
    /// handle rate-limit errors — the limiter manages pacing.
    ///
    /// - Parameter provider: The API provider to acquire a slot for.
    func acquire(for provider: APIProvider) async {
        switch provider {
        case .claude:
            await acquirePerMinute(provider: provider, limit: AppConstants.RateLimit.claudeRequestsPerMinute)
        case .finnhub:
            await acquirePerMinute(provider: provider, limit: AppConstants.RateLimit.finnhubRequestsPerMinute)
        case .newsAPI:
            await acquirePerDay(provider: provider, limit: AppConstants.RateLimit.newsAPIRequestsPerDay)
        case .alphaVantage:
            await acquirePerDay(provider: provider, limit: AppConstants.RateLimit.alphaVantageRequestsPerDay)
        case .arXiv:
            await acquireInterval(provider: provider, interval: AppConstants.RateLimit.arxivMinIntervalSeconds)
        case .rss:
            break // No rate limiting for RSS
        case .perigon:
            await acquirePerDay(provider: provider, limit: AppConstants.RateLimit.perigonRequestsPerDay)
        case .polygon:
            await acquirePerMinute(provider: provider, limit: AppConstants.RateLimit.polygonRequestsPerMinute)
        case .youtube:
            await acquirePerDay(provider: provider, limit: AppConstants.RateLimit.youtubeRequestsPerDay)
        case .openAI:
            await acquirePerMinute(provider: provider, limit: AppConstants.RateLimit.openAIRequestsPerMinute)
        case .gemini:
            await acquirePerMinute(provider: provider, limit: AppConstants.RateLimit.geminiRequestsPerMinute)
        }

        recordRequest(for: provider)
    }

    /// Returns the remaining quota for a provider.
    ///
    /// - Parameter provider: The API provider.
    /// - Returns: Remaining requests, or `nil` if unlimited.
    func remainingQuota(for provider: APIProvider) -> Int? {
        switch provider {
        case .newsAPI:
            return remainingDaily(provider: provider, limit: AppConstants.RateLimit.newsAPIRequestsPerDay)
        case .alphaVantage:
            return remainingDaily(provider: provider, limit: AppConstants.RateLimit.alphaVantageRequestsPerDay)
        case .claude:
            return remainingPerMinute(provider: provider, limit: AppConstants.RateLimit.claudeRequestsPerMinute)
        case .finnhub:
            return remainingPerMinute(provider: provider, limit: AppConstants.RateLimit.finnhubRequestsPerMinute)
        case .arXiv, .rss:
            return nil
        case .perigon:
            return remainingDaily(provider: provider, limit: AppConstants.RateLimit.perigonRequestsPerDay)
        case .polygon:
            return remainingPerMinute(provider: provider, limit: AppConstants.RateLimit.polygonRequestsPerMinute)
        case .youtube:
            return remainingDaily(provider: provider, limit: AppConstants.RateLimit.youtubeRequestsPerDay)
        case .openAI:
            return remainingPerMinute(provider: provider, limit: AppConstants.RateLimit.openAIRequestsPerMinute)
        case .gemini:
            return remainingPerMinute(provider: provider, limit: AppConstants.RateLimit.geminiRequestsPerMinute)
        }
    }

    // MARK: Per-Minute Strategy

    private func acquirePerMinute(provider: APIProvider, limit: Int) async {
        pruneOldTimestamps(for: provider, window: 60)

        let timestamps = requestTimestamps[provider] ?? []
        if timestamps.count >= limit {
            // Wait until the oldest request in the window expires
            let oldestInWindow = timestamps[0]
            let waitTime = 60.0 - Date.now.timeIntervalSince(oldestInWindow) + 0.1
            if waitTime > 0 {
                Logger.network.debug("Rate limit reached for \(provider.rawValue), waiting \(String(format: "%.1f", waitTime))s")
                try? await Task.sleep(for: .seconds(waitTime))
            }
        }
    }

    private func remainingPerMinute(provider: APIProvider, limit: Int) -> Int {
        pruneOldTimestamps(for: provider, window: 60)
        let count = requestTimestamps[provider]?.count ?? 0
        return max(0, limit - count)
    }

    // MARK: Per-Day Strategy

    private func acquirePerDay(provider: APIProvider, limit: Int) async {
        let today = Calendar.current.startOfDay(for: .now)

        if let record = dailyCounts[provider] {
            let recordDay = Calendar.current.startOfDay(for: record.date)
            if recordDay == today && record.count >= limit {
                // Daily limit exhausted — log and return (callers handle gracefully)
                Logger.network.warning("Daily rate limit exhausted for \(provider.rawValue) (\(record.count)/\(limit))")
                return
            } else if recordDay != today {
                // New day — reset counter
                dailyCounts[provider] = (date: .now, count: 0)
            }
        }
    }

    private func remainingDaily(provider: APIProvider, limit: Int) -> Int {
        let today = Calendar.current.startOfDay(for: .now)

        guard let record = dailyCounts[provider] else { return limit }
        let recordDay = Calendar.current.startOfDay(for: record.date)

        if recordDay == today {
            return max(0, limit - record.count)
        } else {
            return limit // New day
        }
    }

    // MARK: Interval Strategy

    private func acquireInterval(provider: APIProvider, interval: TimeInterval) async {
        if let timestamps = requestTimestamps[provider], let last = timestamps.last {
            let elapsed = Date.now.timeIntervalSince(last)
            if elapsed < interval {
                let waitTime = interval - elapsed
                Logger.network.debug("Interval limit for \(provider.rawValue), waiting \(String(format: "%.1f", waitTime))s")
                try? await Task.sleep(for: .seconds(waitTime))
            }
        }
    }

    // MARK: Helpers

    /// Maximum timestamp entries retained per provider.
    /// Prevents unbounded growth during high-throughput bursts.
    private let maxTimestampEntries = 200

    private func recordRequest(for provider: APIProvider) {
        // Update timestamps
        var timestamps = requestTimestamps[provider] ?? []
        timestamps.append(.now)

        // Prune entries older than 60s
        let cutoff = Date.now.addingTimeInterval(-60)
        timestamps.removeAll { $0 < cutoff }

        // Hard cap for safety (e.g., if many providers share a burst)
        if timestamps.count > maxTimestampEntries {
            timestamps = Array(timestamps.suffix(maxTimestampEntries))
        }

        requestTimestamps[provider] = timestamps

        // Update daily count
        let today = Calendar.current.startOfDay(for: .now)
        if let record = dailyCounts[provider] {
            let recordDay = Calendar.current.startOfDay(for: record.date)
            if recordDay == today {
                dailyCounts[provider] = (date: .now, count: record.count + 1)
            } else {
                dailyCounts[provider] = (date: .now, count: 1)
            }
        } else {
            dailyCounts[provider] = (date: .now, count: 1)
        }
    }

    private func pruneOldTimestamps(for provider: APIProvider, window: TimeInterval) {
        let cutoff = Date.now.addingTimeInterval(-window)
        requestTimestamps[provider] = (requestTimestamps[provider] ?? []).filter { $0 > cutoff }
    }
}
