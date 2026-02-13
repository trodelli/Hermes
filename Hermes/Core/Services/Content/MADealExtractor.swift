//
//  MADealExtractor.swift
//  Hermes
//
//  Created on 13/02/2026.
//  Updated on 13/02/2026 — Added fallback scan (Option D) that
//  keyword-filters recent general content for M&A signals when
//  pre-classified items are insufficient (<5).
//
//  Purpose: AI-powered extraction of structured M&A deal data from
//  content items classified as .maActivity by the content pipeline.
//  Uses Claude to analyze article text and produce MADeal records.
//

import Foundation
import SwiftData
import os.log

// MARK: - M&A Deal Extractor

/// Actor-isolated service that extracts structured M&A deal data
/// from content items classified as `.maActivity`.
///
/// Pipeline:
/// 1. Fetches unprocessed `.maActivity` content items from SwiftData
/// 2. If insufficient (<5), performs a fallback keyword scan of recent
///    general content to find M&A signals the classifier missed
/// 3. Batches candidates (5 items per Claude call for cost efficiency)
/// 4. Sends each batch to Claude via `MADealExtractionPrompt`
/// 5. Parses the JSON response using `ClaudeService.parseJSON()`
/// 6. Deduplicates against existing `MADeal` records (by acquirer+target)
/// 7. Persists new `MADeal` instances to SwiftData
///
/// - SeeAlso: `MADealExtractionPrompt` for the prompt template
/// - SeeAlso: `MADeal` for the persisted model
/// - SeeAlso: `MarketsViewModel.loadDeals()` for the trigger point
actor MADealExtractor {

    // MARK: - Shared Instance

    static let shared = MADealExtractor()

    // MARK: - Configuration

    private let batchSize = 5
    private let maxItemsPerCycle = 20

    /// When fewer than this many pre-classified items are found,
    /// the fallback scan activates to supplement from general content.
    private let fallbackThreshold = 5

    // MARK: - Sendable Snapshot

    /// Lightweight, Sendable snapshot of ContentItem data needed for AI processing.
    /// Extracts necessary properties on the caller's actor before crossing the boundary.
    struct ArticleSnapshot: Sendable {
        let title: String
        let sourceName: String
        let rawExcerpt: String
        let rawContent: String
        let publishedAt: Date
    }

    // MARK: - Extraction State

    /// UserDefaults key for tracking the last successful extraction timestamp.
    /// Items ingested before this date are skipped on subsequent runs,
    /// preventing wasted Claude calls on already-processed content.
    private static let lastExtractionDateKey = "MADealExtractor.lastExtractionDate"

    /// The timestamp of the last successful extraction.
    /// Returns `.distantPast` if no extraction has ever run.
    private nonisolated var lastExtractionDate: Date {
        UserDefaults.standard.object(forKey: Self.lastExtractionDateKey) as? Date ?? .distantPast
    }

    /// Records the current time as the last extraction timestamp.
    private nonisolated func recordExtractionTimestamp() {
        UserDefaults.standard.set(Date.now, forKey: Self.lastExtractionDateKey)
    }

    // MARK: - M&A Keywords

    /// Keywords used for the fallback scan of general content items.
    /// Matches the expanded keyword set in `ContentPipeline.classifyContentType()`.
    private static let maKeywords: [String] = [
        "acqui", "merger", "buyout", "takeover", "m&a",
        "spinoff", "spin-off", "divestiture", "divest",
        "consolidat", "joint venture"
    ]

    /// Keywords that only match when paired with a monetary indicator.
    private static let monetaryPairedKeywords: [String] = [
        "buy", "deal", "bid", "purchase", "stake"
    ]

    /// Monetary indicators that qualify paired keywords.
    private static let monetaryIndicators: [String] = [
        "billion", "million"
    ]

    // MARK: - Logger

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "ma-extractor")

    // MARK: - Initialization

    private init() {}

    // MARK: - Public API

    /// Extracts M&A deals from content items.
    ///
    /// Uses a two-tier strategy:
    /// 1. **Primary:** Processes items pre-classified as `.ma_activity`
    /// 2. **Fallback:** If primary yields fewer than `fallbackThreshold`
    ///    items, performs a keyword scan of recent general content to
    ///    find M&A signals the pipeline classifier missed
    ///
    /// Claude handles false positives gracefully — articles that mention
    /// M&A but don't describe a specific deal return `null` in the response.
    ///
    /// The caller is responsible for providing data from SwiftData and
    /// persisting the returned deals. This separation keeps SwiftData
    /// operations on `@MainActor` and AI operations on the actor.
    ///
    /// - Parameters:
    /// - Parameters:
    ///   - maSnapshots: Article snapshots from items pre-classified as `.ma_activity`.
    ///   - fallbackSnapshots: Additional article snapshots for keyword scanning.
    ///   - existingDealPairs: Set of "acquirer|target" strings for deduplication.
    /// - Returns: Array of `MADeal` instances to be inserted by the caller.
    func extractDeals(
        maSnapshots: [ArticleSnapshot],
        fallbackSnapshots: [ArticleSnapshot],
        existingDealPairs: Set<String>
    ) async throws -> [MADeal] {
        // Combine primary and fallback items
        var allSnapshots = maSnapshots
        log.info("MADealExtractor: found \(maSnapshots.count) pre-classified .ma_activity items")

        // Fallback: if insufficient pre-classified items, scan fallback
        // items for M&A signals the keyword classifier missed
        if allSnapshots.count < fallbackThreshold {
            let existingTitles = Set(allSnapshots.map(\.title))
            let candidates = fallbackSnapshots
                .filter { !existingTitles.contains($0.title) }
                .filter { Self.containsMAKeywords(title: $0.title, excerpt: $0.rawExcerpt) }
                .prefix(maxItemsPerCycle - allSnapshots.count)
            if !candidates.isEmpty {
                log.info("MADealExtractor: fallback scan found \(candidates.count) candidates from general content")
                allSnapshots.append(contentsOf: candidates)
            }
        }

        guard !allSnapshots.isEmpty else {
            log.info("MADealExtractor: no new M&A content items to process")
            recordExtractionTimestamp()
            return []
        }

        log.info("MADealExtractor: processing \(allSnapshots.count) total M&A content items")

        // Process in batches
        var allDeals: [MADeal] = []
        for batch in allSnapshots.chunked(into: batchSize) {
            let deals = try await processBatch(
                batch,
                existingPairs: existingDealPairs
            )
            allDeals.append(contentsOf: deals)
        }

        // Record extraction timestamp for next run
        recordExtractionTimestamp()

        log.info("MADealExtractor: produced \(allDeals.count) new MADeal records")
        return allDeals
    }

    // MARK: - Private Helpers

    // Fetch methods removed — caller now provides pre-fetched data
    // to maintain clean actor/MainActor separation.

    /// Checks whether the given title and excerpt contain M&A-relevant keywords.
    ///
    /// Uses the same expanded keyword set as `ContentPipeline.classifyContentType()`
    /// but applies it as a secondary filter on already-stored content.
    private static func containsMAKeywords(title: String, excerpt: String) -> Bool {
        let text = "\(title) \(excerpt)".lowercased()

        // Direct keyword match
        for keyword in maKeywords {
            if text.contains(keyword) { return true }
        }

        // Monetary-paired keyword match
        let hasMonetary = monetaryIndicators.contains { text.contains($0) }
        if hasMonetary {
            for keyword in monetaryPairedKeywords {
                if text.contains(keyword) { return true }
            }
        }

        return false
    }

    private func processBatch(
        _ snapshots: [ArticleSnapshot],
        existingPairs: Set<String>
    ) async throws -> [MADeal] {
        // Build the prompt from snapshots
        let prompt = MADealExtractionPrompt.build(from: snapshots)

        // Send to Claude via the standard complete() path
        let response = try await ClaudeService.shared.complete(prompt: prompt)

        // Parse JSON using ClaudeService.parseJSON() — handles markdown fence stripping
        let results: [MADealExtractionPrompt.ExtractionResult]
        do {
            results = try ClaudeService.parseJSON(
                response.text,
                as: [MADealExtractionPrompt.ExtractionResult].self
            )
        } catch {
            log.warning("MADealExtractor: failed to parse Claude response: \(error.localizedDescription)")
            return []
        }

        // Create MADeal records for valid, non-duplicate results
        var deals: [MADeal] = []
        for result in results {
            guard let deal = result.deal else { continue }

            let pair = "\(deal.acquirerName)|\(deal.targetName)"
            guard !existingPairs.contains(pair) else {
                log.debug("MADealExtractor: skipping duplicate deal \(pair)")
                continue
            }

            let status: DealStatus = switch deal.status {
            case "approved": .approved
            case "completed": .completed
            case "blocked": .blocked
            default: .pending
            }

            let announcedDate = snapshots[safe: result.index]?.publishedAt ?? Date.now

            let maDeal = MADeal(
                acquirerName: deal.acquirerName,
                targetName: deal.targetName,
                dealValueBillions: deal.dealValueBillions,
                status: status,
                announcedDate: announcedDate,
                industrySector: deal.industrySector,
                aiAnalysis: deal.aiAnalysis,
                relevanceScore: deal.relevanceScore
            )

            deals.append(maDeal)
        }

        return deals
    }
}

// MARK: - Array Chunking Extension

private extension Array {
    nonisolated func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map {
            Array(self[$0..<Swift.min($0 + size, count)])
        }
    }
}

// MARK: - Safe Array Subscript

private extension Array {
    nonisolated subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
