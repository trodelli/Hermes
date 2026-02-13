//
//  MockDataProviderTests.swift
//  HermesTests
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Mock Data Provider Tests

/// Tests for MockDataProvider factory methods.
/// Validates that mock data is generated with correct counts and structure.
/// Note: Deep property validation on @Model instances (ContentItem, MarketData,
/// MADeal) requires a SwiftData integration context.
@MainActor
struct MockDataProviderTests {

    // MARK: - Content Items

    @Test("contentItems returns expected default count")
    func contentItemsDefaultCount() {
        let items = MockDataProvider.contentItems()
        #expect(items.count == 15)
    }

    @Test("contentItems with custom count")
    func contentItemsCustomCount() {
        let items = MockDataProvider.contentItems(count: 5)
        #expect(items.count == 5)
    }

    @Test("contentItems count of 0 returns empty")
    func contentItemsZeroCount() {
        let items = MockDataProvider.contentItems(count: 0)
        #expect(items.isEmpty)
    }

    // MARK: - Market Data

    @Test("marketData returns non-empty array")
    func marketDataNotEmpty() {
        let data = MockDataProvider.marketData()
        #expect(!data.isEmpty)
    }

    // MARK: - M&A Deals

    @Test("maDeals returns non-empty array")
    func maDealsNotEmpty() {
        let deals = MockDataProvider.maDeals()
        #expect(!deals.isEmpty)
    }

    // MARK: - Trend Items

    @Test("trendItems returns 12 items")
    func trendItemsCount() {
        let items = MockDataProvider.trendItems()
        #expect(items.count == 12)
    }
}
