//
//  NewsViewModelTests.swift
//  HermesTests
//
//  Created for Phase D: Cross-cutting — ViewModel test coverage.
//

import Testing
import Foundation
import SwiftData
@testable import Hermes

// MARK: - News ViewModel Tests

@MainActor
struct NewsViewModelTests {

    // MARK: - Initialization

    @Test("NewsViewModel initializes in loading state")
    func initialState() {
        let vm = NewsViewModel()
        #expect(vm.isLoading == true)
        #expect(vm.isRefreshing == false)
        #expect(vm.selectedCategory == .news)
        #expect(vm.groupedContent.isEmpty)
        #expect(vm.expandedItemID == nil)
        #expect(vm.searchText.isEmpty)
        #expect(vm.isEnrichmentLoading == false)
        #expect(vm.selectedRegion == nil)
        #expect(vm.errorMessage == nil)
    }

    // MARK: - Computed Properties

    @Test("hasContent returns false when no items")
    func hasContentEmpty() {
        let vm = NewsViewModel()
        #expect(vm.hasContent == false)
    }

    @Test("totalItemCount sums across date groups")
    func totalItemCount() {
        let vm = NewsViewModel()
        #expect(vm.totalItemCount == 0)
    }

    // MARK: - Category Selection

    @Test("NewsCategory has expected cases")
    func newsCategoryCases() {
        let categories = NewsCategory.allCases
        #expect(categories.count >= 3)
    }

    @Test("Each NewsCategory has a display name")
    func categoryDisplayNames() {
        for category in NewsCategory.allCases {
            #expect(!category.displayName.isEmpty)
        }
    }

    @Test("Each NewsCategory has associated content types")
    func categoryContentTypes() {
        for category in NewsCategory.allCases {
            #expect(!category.contentTypes.isEmpty)
        }
    }

    // MARK: - Toggle Expand

    @Test("toggleExpand with unknown ID sets expandedItemID")
    func toggleExpandSetsID() throws {
        let vm = NewsViewModel()
        let context = try TestContainer.createContext()
        let item = ContentItem(
            title: "Test",
            sourceURL: URL(string: "https://example.com")!,
            sourceName: "Test Source",
            publishedAt: .now,
            contentType: .news,
            rawExcerpt: "Excerpt"
        )
        context.insert(item)
        try context.save()

        vm.toggleExpand(item: item, modelContext: context)
        #expect(vm.expandedItemID == item.id)
    }

    @Test("toggleExpand twice collapses the item")
    func toggleExpandCollapses() throws {
        let vm = NewsViewModel()
        let context = try TestContainer.createContext()
        let item = ContentItem(
            title: "Test",
            sourceURL: URL(string: "https://example.com")!,
            sourceName: "Test Source",
            publishedAt: .now,
            contentType: .news,
            rawExcerpt: "Excerpt"
        )
        context.insert(item)
        try context.save()

        vm.toggleExpand(item: item, modelContext: context)
        vm.toggleExpand(item: item, modelContext: context)
        #expect(vm.expandedItemID == nil)
    }
}
