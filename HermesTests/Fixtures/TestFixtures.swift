//
//  TestFixtures.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//  Updated on 12/02/2026 — Removed qualityScore and relevanceScore
//  parameters from makeContentItem() and makeContentBatch() to match
//  ContentItem model after confidence scoring removal.
//

import Foundation
import SwiftData
@testable import Hermes

// MARK: - Test Fixtures

/// Reusable factory methods for creating test data.
///
/// All factory methods produce deterministic, lightweight instances
/// suitable for unit tests running against in-memory SwiftData.
@MainActor
enum TestFixtures {

    // MARK: - Constants

    /// Deterministic UUID for tests that need a stable identifier.
    static let stableUUID = UUID(uuidString: "A1B2C3D4-E5F6-7890-ABCD-EF1234567890")!

    /// Reference date: 2026-02-01 12:00:00 UTC.
    static let referenceDate = Date(timeIntervalSince1970: 1_769_947_200)

    // MARK: - Content Item

    /// Creates a `ContentItem` with sensible defaults.
    ///
    /// Must be used with an in-memory `ModelContext` from `TestContainer`.
    static func makeContentItem(
        title: String = "Test Article",
        sourceName: String = "TestSource",
        sourceURL: URL = URL(string: "https://example.com/article")!,
        sourceTier: SourceTier = .established,
        publishedAt: Date = referenceDate,
        contentType: ContentType = .news,
        rawExcerpt: String = "This is a test excerpt for the article.",
        rawContent: String? = "Full content of the test article."
    ) -> ContentItem {
        ContentItem(
            title: title,
            sourceURL: sourceURL,
            sourceName: sourceName,
            sourceTier: sourceTier,
            publishedAt: publishedAt,
            contentType: contentType,
            rawExcerpt: rawExcerpt,
            rawContent: rawContent
        )
    }

    // MARK: - Enrichment Data

    /// Creates an `EnrichmentData` with sensible defaults.
    static func makeEnrichmentData(
        summary: String = "Test summary",
        keyInsight: String = "Test insight",
        depthLevel: DepthLevel = .standard
    ) -> EnrichmentData {
        EnrichmentData(
            summary: summary,
            keyInsight: keyInsight,
            keyTakeaways: ["Takeaway 1", "Takeaway 2"],
            suggestedActions: ["Action 1"],
            depthLevel: depthLevel
        )
    }

    // MARK: - User Persona

    /// Creates a `UserPersona` with a Technology sector selection.
    static func makePersona(
        sectorId: String = "technology",
        sectorName: String = "Technology & Software",
        preferredDepth: DepthLevel = .standard
    ) -> UserPersona {
        let selection = IndustrySelection(
            sectorId: sectorId,
            sectorName: sectorName,
            subSectors: [
                IndustrySelection.SubSectorSelection(
                    id: "ai_ml",
                    name: "AI & Machine Learning",
                    weight: 1.0
                )
            ],
            crossSectorTags: ["ai_ethics"]
        )
        return UserPersona(
            primaryIndustry: selection,
            preferredDepth: preferredDepth
        )
    }

    // MARK: - Market Data

    /// Creates a `MarketData` instance.
    static func makeMarketData(
        symbol: String = "AAPL",
        name: String = "Apple Inc.",
        price: Double = 195.50,
        isWatched: Bool = false
    ) -> MarketData {
        MarketData(
            symbol: symbol,
            name: name,
            dataType: .stock,
            currentPrice: price,
            previousClose: price - 2.0
        )
    }

    // MARK: - Batch Helpers

    /// Creates multiple content items with varied sources and tiers.
    static func makeContentBatch(count: Int = 5) -> [ContentItem] {
        let sources = ["Reuters", "TechCrunch", "ArXiv", "Financial Times", "Hacker News"]
        let tiers: [SourceTier] = [.premium, .established, .emerging, .premium, .social]

        return (0..<count).map { i in
            makeContentItem(
                title: "Article \(i + 1): \(sources[i % sources.count]) Story",
                sourceName: sources[i % sources.count],
                sourceURL: URL(string: "https://example.com/article/\(i)")!,
                sourceTier: tiers[i % tiers.count],
                publishedAt: referenceDate.addingTimeInterval(Double(-i) * 3600)
            )
        }
    }
}
