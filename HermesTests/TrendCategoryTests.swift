//
//  TrendCategoryTests.swift
//  HermesTests
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Trend Category Tests

@MainActor
struct TrendCategoryTests {

    // MARK: - Category Basics

    @Test("TrendCategory has 6 cases")
    func categoryCaseCount() {
        #expect(TrendCategory.allCases.count == 6)
    }

    @Test("All categories have non-empty displayName")
    func categoryDisplayNames() {
        for category in TrendCategory.allCases {
            #expect(!category.displayName.isEmpty, "\(category) should have a displayName")
        }
    }

    @Test("All categories have an SF Symbol icon")
    func categoryIcons() {
        for category in TrendCategory.allCases {
            #expect(!category.icon.isEmpty, "\(category) should have an icon")
        }
    }

    @Test("All categories have a tint color")
    func categoryTintColors() {
        for category in TrendCategory.allCases {
            #expect(!category.tintColor.isEmpty, "\(category) should have a tintColor")
        }
    }


    // MARK: - Content Depth Enum

    @Test("ContentDepth has 3 cases")
    func contentDepthCaseCount() {
        #expect(ContentDepth.allCases.count == 3)
    }

    @Test("ContentDepth word ranges increase with depth")
    func contentDepthRanges() {
        #expect(ContentDepth.brief.summaryWordRange.upperBound <
               ContentDepth.standard.summaryWordRange.lowerBound)
        #expect(ContentDepth.standard.summaryWordRange.upperBound <=
               ContentDepth.deep.summaryWordRange.lowerBound)
    }

    @Test("ContentDepth displayNames are set")
    func contentDepthDisplayNames() {
        #expect(ContentDepth.brief.displayName == "Brief")
        #expect(ContentDepth.standard.displayName == "Standard")
        #expect(ContentDepth.deep.displayName == "Deep")
    }

    // MARK: - Notification Tier

    @Test("NotificationTier has 4 cases")
    func notificationTierCaseCount() {
        #expect(NotificationTier.allCases.count == 4)
    }

    @Test("NotificationTier displayNames are set")
    func notificationTierDisplayNames() {
        for tier in NotificationTier.allCases {
            #expect(!tier.displayName.isEmpty, "\(tier) should have a displayName")
        }
    }
}
