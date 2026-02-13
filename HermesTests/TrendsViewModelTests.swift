//
//  TrendsViewModelTests.swift
//  HermesTests
//
//  Created for Phase D: Cross-cutting — ViewModel test coverage.
//

import Testing
import Foundation
import SwiftData
@testable import Hermes

// MARK: - Trends ViewModel Tests

@MainActor
struct TrendsViewModelTests {

    // MARK: - Initialization

    @Test("TrendsViewModel initializes in loading state")
    func initialState() {
        let vm = TrendsViewModel()
        #expect(vm.isLoading == true)
        #expect(vm.isRefreshing == false)
        #expect(vm.selectedCategory == .all)
        #expect(vm.trendItems.isEmpty)
        #expect(vm.expandedItemID == nil)
        #expect(vm.isEnrichmentLoading == false)
        #expect(vm.errorMessage == nil)
    }

    // MARK: - Category Mapping

    @Test("categoryForItem maps research content correctly")
    func categoryMapsResearch() {
        let vm = TrendsViewModel()
        let item = ContentItem(
            title: "Research Paper",
            sourceURL: URL(string: "https://example.com")!,
            sourceName: "arXiv",
            publishedAt: .now,
            contentType: .research,
            rawExcerpt: "Abstract"
        )
        let category = vm.trendCategory(for: item)
        #expect(category == .research)
    }

    @Test("categoryForItem maps tech content to aiProducts")
    func categoryMapsTech() {
        let vm = TrendsViewModel()
        let item = ContentItem(
            title: "New AI Chip Launch",
            sourceURL: URL(string: "https://example.com")!,
            sourceName: "TechCrunch",
            publishedAt: .now,
            contentType: .tech,
            rawExcerpt: "Tech industry coverage"
        )
        let category = vm.trendCategory(for: item)
        #expect(category == .aiProducts)
    }

    @Test("categoryForItem maps analysis content correctly")
    func categoryMapsAnalysis() {
        let vm = TrendsViewModel()
        let item = ContentItem(
            title: "Market Analysis",
            sourceURL: URL(string: "https://example.com")!,
            sourceName: "Source",
            publishedAt: .now,
            contentType: .analysis,
            rawExcerpt: "Deep dive"
        )
        let category = vm.trendCategory(for: item)
        #expect(category == .aiProducts)
    }

    // MARK: - Trend Category

    @Test("TrendCategory has expected cases")
    func trendCategoryCases() {
        #expect(TrendCategory.allCases.count == 6)
    }

    @Test("Each TrendCategory has a display name")
    func categoryDisplayNames() {
        for cat in TrendCategory.allCases {
            #expect(!cat.displayName.isEmpty)
        }
    }

    @Test("Each TrendCategory has a color name")
    func categoryColors() {
        for cat in TrendCategory.allCases {
            #expect(!cat.tintColor.isEmpty)
        }
    }

    // MARK: - ArXiv Detection

    @Test("isArXivContent detects arxiv URLs")
    func arxivDetection() {
        let vm = TrendsViewModel()
        let arxivItem = ContentItem(
            title: "Paper",
            sourceURL: URL(string: "https://arxiv.org/abs/2401.12345")!,
            sourceName: "arXiv",
            publishedAt: .now,
            contentType: .research,
            rawExcerpt: "Abstract"
        )
        #expect(vm.isArXivContent(arxivItem) == true)
    }

    @Test("isArXivContent rejects non-arxiv URLs")
    func nonArxivDetection() {
        let vm = TrendsViewModel()
        let item = ContentItem(
            title: "News",
            sourceURL: URL(string: "https://reuters.com/article/123")!,
            sourceName: "Reuters",
            publishedAt: .now,
            contentType: .news,
            rawExcerpt: "Content"
        )
        #expect(vm.isArXivContent(item) == false)
    }

    // MARK: - Toggle Expand

    @Test("toggleExpand collapses when already expanded")
    func toggleExpandCollapse() throws {
        let vm = TrendsViewModel()
        let context = try TestContainer.createContext()
        let item = ContentItem(
            title: "Trend",
            sourceURL: URL(string: "https://example.com")!,
            sourceName: "Source",
            publishedAt: .now,
            contentType: .news,
            rawExcerpt: "Excerpt"
        )
        context.insert(item)
        try context.save()

        vm.toggleExpand(item: item, modelContext: context)
        #expect(vm.expandedItemID == item.id)

        vm.toggleExpand(item: item, modelContext: context)
        #expect(vm.expandedItemID == nil)
    }
}
