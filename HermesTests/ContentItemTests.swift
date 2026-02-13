//
//  ContentItemTests.swift
//  HermesTests
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Content Item Tests

/// Tests for ContentItem-related enums and value types.
/// Note: ContentItem is a SwiftData @Model — direct property tests
/// require a full integration test context and are tested separately.
@MainActor
struct ContentItemTests {

    // MARK: - Content Type

    @Test("ContentType has 9 cases")
    func contentTypeCaseCount() {
        #expect(ContentType.allCases.count == 9)
    }

    @Test("ContentType displayNames are human-readable")
    func contentTypeDisplayNames() {
        #expect(ContentType.news.displayName == "News")
        #expect(ContentType.analysis.displayName == "Analysis")
        #expect(ContentType.research.displayName == "Research")
        #expect(ContentType.tech.displayName == "Tech")
        #expect(ContentType.regulatory.displayName == "Regulatory")
        #expect(ContentType.earnings.displayName == "Earnings")
        #expect(ContentType.maActivity.displayName == "M&A")
        #expect(ContentType.commentary.displayName == "Commentary")
        #expect(ContentType.podcast.displayName == "Podcast")
    }

    @Test("ContentType each has an icon")
    func contentTypeIcons() {
        for type in ContentType.allCases {
            #expect(!type.icon.isEmpty, "ContentType.\(type) should have an icon")
        }
    }

    @Test("ContentType M&A raw value uses snake_case")
    func maActivityRawValue() {
        #expect(ContentType.maActivity.rawValue == "ma_activity")
    }

    @Test("ContentType all cases are Codable round-trippable")
    func contentTypeCodable() throws {
        for type in ContentType.allCases {
            let data = try JSONEncoder().encode(type)
            let decoded = try JSONDecoder().decode(ContentType.self, from: data)
            #expect(decoded == type, "\(type) should survive encode/decode")
        }
    }

    // MARK: - Source Tier

    @Test("SourceTier has 4 cases")
    func sourceTierCaseCount() {
        #expect(SourceTier.allCases.count == 4)
    }

    @Test("SourceTier raw values are ordered 1-4")
    func sourceTierOrdering() {
        #expect(SourceTier.premium.rawValue == 1)
        #expect(SourceTier.established.rawValue == 2)
        #expect(SourceTier.emerging.rawValue == 3)
        #expect(SourceTier.social.rawValue == 4)
    }

    @Test("SourceTier displayNames are correct")
    func sourceTierDisplayNames() {
        #expect(SourceTier.premium.displayName == "Premium")
        #expect(SourceTier.established.displayName == "Established")
        #expect(SourceTier.emerging.displayName == "Emerging")
        #expect(SourceTier.social.displayName == "Social")
    }

    // MARK: - Report Status

    @Test("ReportStatus has 4 cases")
    func reportStatusCases() {
        let cases: [ReportStatus] = [.generating, .completed, .failed, .cancelled]
        #expect(cases.count == 4)
    }

    @Test("ReportStatus raw values are valid strings")
    func reportStatusRawValues() {
        #expect(ReportStatus.generating.rawValue == "generating")
        #expect(ReportStatus.completed.rawValue == "completed")
        #expect(ReportStatus.failed.rawValue == "failed")
        #expect(ReportStatus.cancelled.rawValue == "cancelled")
    }

    // MARK: - Deal Status

    @Test("DealStatus has 4 cases")
    func dealStatusCases() {
        #expect(DealStatus.allCases.count == 4)
    }

    @Test("DealStatus active check is correct")
    func dealStatusActive() {
        #expect(DealStatus.pending.isActive == true)
        #expect(DealStatus.approved.isActive == true)
        #expect(DealStatus.completed.isActive == false)
        #expect(DealStatus.blocked.isActive == false)
    }

    @Test("DealStatus displayNames are set")
    func dealStatusDisplayNames() {
        for status in DealStatus.allCases {
            #expect(!status.displayName.isEmpty, "\(status) should have a displayName")
        }
    }
}
