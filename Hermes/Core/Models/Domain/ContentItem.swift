//
//  ContentItem.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 12/02/2026 — Added .tech content type to separate
//  tech industry content from genuine scholarly research publications.
//  Research (.research) is now reserved for academic sources (arXiv, etc.).
//  Updated on 12/02/2026 — Added schema-level defaults to all non-optional
//  stored properties for migration-safe schema evolution.
//

import Foundation
import SwiftData

// MARK: - Content Type

/// The editorial category of a content item.
///
/// Used for filtering, display, and AI prompt context.
/// Maps to the content pipeline's source classification.
enum ContentType: String, Codable, CaseIterable, Sendable {
    case news
    case analysis
    case research
    case tech
    case regulatory
    case earnings
    case maActivity = "ma_activity"
    case commentary
    case podcast

    var displayName: String {
        switch self {
        case .news: "News"
        case .analysis: "Analysis"
        case .research: "Research"
        case .tech: "Tech"
        case .regulatory: "Regulatory"
        case .earnings: "Earnings"
        case .maActivity: "M&A"
        case .commentary: "Commentary"
        case .podcast: "Podcast"
        }
    }

    /// SF Symbol name for this content type.
    var icon: String {
        switch self {
        case .news: "newspaper"
        case .analysis: "chart.bar.xaxis"
        case .research: "doc.text.magnifyingglass"
        case .tech: "desktopcomputer"
        case .regulatory: "building.columns"
        case .earnings: "dollarsign.circle"
        case .maActivity: "arrow.triangle.merge"
        case .commentary: "quote.bubble"
        case .podcast: "headphones"
        }
    }
}

// MARK: - Source Tier

/// Source credibility tier, from premium (1) to social (4).
///
/// Drives source attribution display, AI confidence weighting,
/// and content ranking. Derived from the Content Strategy document.
enum SourceTier: Int, Codable, CaseIterable, Sendable {
    case premium = 1     // FT, WSJ, Reuters, Bloomberg
    case established = 2 // TechCrunch, Ars Technica, industry journals
    case emerging = 3    // Substacks, quality newsletters, arXiv
    case social = 4      // Reddit, Hacker News, X/Twitter

    var displayName: String {
        switch self {
        case .premium: "Premium"
        case .established: "Established"
        case .emerging: "Emerging"
        case .social: "Social"
        }
    }
}

// MARK: - Content Item

/// The primary content model — every news article, analysis,
/// research paper, and market event flows through this type.
///
/// ContentItem is the normalized output of the content pipeline.
/// Regardless of original source (NewsAPI, arXiv, RSS, Finnhub),
/// all content is transformed into this unified model before
/// storage, ranking, and enrichment.
///
/// - SeeAlso: Technical Architecture Document §5.1
/// - SeeAlso: `EnrichmentData` for AI-generated enrichment
/// - SeeAlso: `ContentCollection` for saved content organization
@Model
final class ContentItem {

    // MARK: Identity

    @Attribute(.unique) var id: UUID = UUID()
    var title: String = ""
    var sourceURL: URL = URL(string: "about:blank")!
    var sourceName: String = ""

    // MARK: Source Attribution

    /// Source credibility tier (1=premium, 4=social).
    var sourceTierRaw: Int = 2
    /// Computed credibility score (0–100) from source analysis.
    var sourceCredibilityScore: Int = 50
    var author: String?

    // MARK: Timestamps

    var publishedAt: Date = Date.distantPast
    var ingestedAt: Date = Date.now
    var cacheTimestamp: Date?

    // MARK: Content

    /// Content type raw value for SwiftData storage.
    var contentTypeRaw: String = "news"
    /// Geographic region classification (stored as raw string).
    var regionRaw: String?
    /// First 500 characters of the content for preview display.
    var rawExcerpt: String = ""
    /// Full content body when available.
    var rawContent: String?
    /// Thumbnail or hero image URL.
    var imageURL: URL?

    // MARK: User State

    var isRead: Bool = false
    var isSaved: Bool = false

    // MARK: Relationships

    /// AI-generated enrichment (summary, insights, takeaways).
    /// Cascade-deleted when the content item is removed.
    @Relationship(deleteRule: .cascade)
    var enrichment: EnrichmentData?

    /// Collections this item belongs to.
    @Relationship(inverse: \ContentCollection.items)
    var collections: [ContentCollection]

    // MARK: Initialization

    init(
        id: UUID = UUID(),
        title: String,
        sourceURL: URL,
        sourceName: String,
        sourceTier: SourceTier = .established,
        sourceCredibilityScore: Int = 50,
        author: String? = nil,
        publishedAt: Date,
        contentType: ContentType = .news,
        rawExcerpt: String,
        rawContent: String? = nil,
        imageURL: URL? = nil
    ) {
        self.id = id
        self.title = title
        self.sourceURL = sourceURL
        self.sourceName = sourceName
        self.sourceTierRaw = sourceTier.rawValue
        self.sourceCredibilityScore = sourceCredibilityScore
        self.author = author
        self.publishedAt = publishedAt
        self.ingestedAt = .now
        self.cacheTimestamp = nil
        self.contentTypeRaw = contentType.rawValue
        self.regionRaw = nil
        self.rawExcerpt = rawExcerpt
        self.rawContent = rawContent
        self.imageURL = imageURL
        self.isRead = false
        self.isSaved = false
        self.enrichment = nil
        self.collections = []
    }
}

// MARK: - Computed Properties

extension ContentItem {

    /// Typed content type from raw storage.
    nonisolated var contentType: ContentType {
        ContentType(rawValue: contentTypeRaw) ?? .news
    }

    /// Typed source tier from raw storage.
    nonisolated var sourceTier: SourceTier {
        SourceTier(rawValue: sourceTierRaw) ?? .established
    }

    /// Typed content region.
    var region: ContentRegion {
        get { ContentRegion(rawValue: regionRaw ?? "") ?? .global }
        set { regionRaw = newValue.rawValue }
    }

    /// Whether AI enrichment has been generated for this item.
    var isEnriched: Bool {
        enrichment != nil
    }

    /// Shared formatter — allocated once, reused across all ContentItem instances.
    nonisolated(unsafe) private static let relativeDateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter
    }()

    /// Age of the content item for display ("2h ago", "3d ago").
    nonisolated var ageDescription: String {
        Self.relativeDateFormatter.localizedString(for: publishedAt, relativeTo: .now)
    }
}
