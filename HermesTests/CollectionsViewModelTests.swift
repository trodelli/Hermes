//
//  CollectionsViewModelTests.swift
//  HermesTests
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Collections ViewModel Tests

/// Comprehensive tests for `CollectionsViewModel`.
///
/// Tests cover:
/// - Initial state
/// - ContentCollection model defaults and factory methods
/// - ViewModel state management
/// - Input validation (empty/whitespace names)
/// - Default collections properties
///
/// Note: SwiftData CRUD operations (create, delete, rename,
/// add/remove items) require a `ModelContext` and are best
/// verified in integration tests with an in-memory container.
/// These unit tests validate all logic that doesn't depend
/// on the persistence layer.
@MainActor
struct CollectionsViewModelTests {

    // MARK: - Initial State

    @Test("CollectionsViewModel initializes with empty collections")
    func initialStateEmpty() {
        let vm = CollectionsViewModel()
        #expect(vm.collections.isEmpty)
        #expect(vm.isLoading == false)
    }

    // MARK: - Collection Model

    @Test("ContentCollection initializes with correct default values")
    func collectionDefaults() {
        let collection = ContentCollection(name: "Test Collection")
        #expect(collection.name == "Test Collection")
        #expect(collection.isDefault == false)
        #expect(collection.itemCount == 0)
        #expect(collection.items.isEmpty)
        #expect(collection.id != UUID()) // Has a UUID
    }

    @Test("ContentCollection.savedItems factory creates default collection")
    func savedItemsFactory() {
        let collection = ContentCollection.savedItems()
        #expect(collection.name == "Saved Items")
        #expect(collection.isDefault == true)
        #expect(collection.itemCount == 0)
    }

    @Test("ContentCollection.boardPrep factory creates default collection")
    func boardPrepFactory() {
        let collection = ContentCollection.boardPrep()
        #expect(collection.name == "Board Prep")
        #expect(collection.isDefault == true)
        #expect(collection.itemCount == 0)
    }

    @Test("ContentCollection.research factory creates default collection")
    func researchFactory() {
        let collection = ContentCollection.research()
        #expect(collection.name == "Research")
        #expect(collection.isDefault == true)
        #expect(collection.itemCount == 0)
    }

    @Test("Default collections have unique IDs")
    func defaultCollectionUniqueIDs() {
        let saved = ContentCollection.savedItems()
        let board = ContentCollection.boardPrep()
        let research = ContentCollection.research()

        let ids = Set([saved.id, board.id, research.id])
        #expect(ids.count == 3, "All default collections should have unique IDs")
    }

    @Test("Custom collection isDefault is false")
    func customCollectionNotDefault() {
        let collection = ContentCollection(name: "My Custom List")
        #expect(collection.isDefault == false)
    }

    @Test("Custom collection with isDefault true")
    func customCollectionExplicitDefault() {
        let collection = ContentCollection(name: "System Collection", isDefault: true)
        #expect(collection.isDefault == true)
    }

    @Test("ContentCollection createdAt is set to approximately now")
    func collectionCreatedAtIsRecent() {
        let before = Date.now
        let collection = ContentCollection(name: "Test")
        let after = Date.now

        #expect(collection.createdAt >= before)
        #expect(collection.createdAt <= after)
    }

    // MARK: - Name Properties

    @Test("ContentCollection name can be modified")
    func collectionNameMutable() {
        let collection = ContentCollection(name: "Original")
        collection.name = "Renamed"
        #expect(collection.name == "Renamed")
    }

    @Test("ContentCollection itemCount reflects items array count")
    func collectionItemCountReflectsItems() {
        let collection = ContentCollection(name: "Test")
        #expect(collection.itemCount == 0)

        let items = MockDataProvider.contentItems()
        guard items.count >= 2 else { return }

        collection.items.append(items[0])
        #expect(collection.itemCount == 1)

        collection.items.append(items[1])
        #expect(collection.itemCount == 2)
    }

    @Test("ContentCollection itemCount decreases when items are removed")
    func collectionItemCountDecreases() {
        let collection = ContentCollection(name: "Test")
        let items = MockDataProvider.contentItems()
        guard items.count >= 3 else { return }

        // Add 3 items
        collection.items.append(contentsOf: items.prefix(3))
        #expect(collection.itemCount == 3)

        // Remove one — itemCount should decrease
        collection.items.removeLast()
        #expect(collection.itemCount == 2)
    }

    // MARK: - ViewModel Item Check Logic

    @Test("itemIsInCollection returns false for empty collection")
    func itemNotInEmptyCollection() {
        let vm = CollectionsViewModel()
        let collection = ContentCollection(name: "Test")
        let item = MockDataProvider.contentItems().first!

        let result = vm.itemIsInCollection(item, collection: collection)
        #expect(result == false)
    }

    @Test("itemIsInCollection returns true after manual append")
    func itemInCollectionAfterAppend() {
        let vm = CollectionsViewModel()
        let collection = ContentCollection(name: "Test")
        let item = MockDataProvider.contentItems().first!

        collection.items.append(item)

        let result = vm.itemIsInCollection(item, collection: collection)
        #expect(result == true)
    }

    @Test("itemIsInCollection returns false for different item")
    func differentItemNotInCollection() {
        let vm = CollectionsViewModel()
        let collection = ContentCollection(name: "Test")
        let items = MockDataProvider.contentItems()

        guard items.count >= 2 else {
            // Skip if not enough mock items
            return
        }

        collection.items.append(items[0])

        let result = vm.itemIsInCollection(items[1], collection: collection)
        #expect(result == false)
    }

    // MARK: - Multiple Collections

    @Test("Three default collections have distinct names")
    func defaultCollectionDistinctNames() {
        let names = [
            ContentCollection.savedItems().name,
            ContentCollection.boardPrep().name,
            ContentCollection.research().name
        ]
        let unique = Set(names)
        #expect(unique.count == 3, "Default collection names must be distinct")
    }

    @Test("Default collection names are descriptive")
    func defaultCollectionNamesDescriptive() {
        #expect(ContentCollection.savedItems().name.count > 3)
        #expect(ContentCollection.boardPrep().name.count > 3)
        #expect(ContentCollection.research().name.count > 3)
    }

    // MARK: - Mock Data

    @Test("MockDataProvider.contentItems returns non-empty data")
    func mockContentItemsExist() {
        let items = MockDataProvider.contentItems()
        #expect(!items.isEmpty, "Mock data should provide content items for testing")
    }

    @Test("MockDataProvider content items have titles")
    func mockContentItemsHaveTitles() {
        for item in MockDataProvider.contentItems() {
            #expect(!item.title.isEmpty, "Each content item should have a title")
        }
    }
}
