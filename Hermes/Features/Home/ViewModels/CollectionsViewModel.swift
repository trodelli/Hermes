//
//  CollectionsViewModel.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import Observation
import SwiftData
import os.log

// MARK: - Collections View Model

/// Manages CRUD operations for the Collections system.
///
/// Provides methods to create, read, update, and delete
/// collections, and to add/remove content items from them.
/// Ensures default collections exist on first launch.
///
/// - SeeAlso: `ContentCollection` for the SwiftData model
/// - SeeAlso: `CollectionsListView` for the presentation layer
/// - SeeAlso: `SaveToCollectionSheet` for save-from-anywhere
@Observable
@MainActor
final class CollectionsViewModel {

    // MARK: - State

    /// All user collections, sorted alphabetically.
    private(set) var collections: [ContentCollection] = []

    /// Whether a data operation is in progress.
    var isLoading = false

    /// Error message for display when data operations fail.
    var errorMessage: String?

    // MARK: - Load

    /// Fetches all collections from the model context.
    ///
    /// Creates default collections if none exist (first launch).
    func loadCollections(modelContext: ModelContext) {
        isLoading = true
        defer { isLoading = false }

        do {
            let descriptor = FetchDescriptor<ContentCollection>(
                sortBy: [
                    SortDescriptor(\ContentCollection.name, order: .forward)
                ]
            )
            collections = try modelContext.fetch(descriptor)

            // Create defaults on first launch
            if collections.isEmpty {
                createDefaults(modelContext: modelContext)
                collections = try modelContext.fetch(descriptor)
            }

            errorMessage = nil
        } catch {
            Logger.persistence.error(
                "Collections: failed to load: \(error.localizedDescription)"
            )
            if let hermesError = error as? HermesError {
                errorMessage = UserFacingError.from(hermesError).suggestion
            } else {
                errorMessage = "Unable to load collections. Please try again."
            }
        }
    }

    // MARK: - Create

    /// Creates a new custom collection.
    ///
    /// - Parameters:
    ///   - name: Display name for the collection.
    ///   - modelContext: The SwiftData model context.
    func createCollection(
        name: String,
        modelContext: ModelContext
    ) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let collection = ContentCollection(name: trimmed)
        modelContext.insert(collection)
        saveContext(modelContext)

        collections.append(collection)
        HermesDesign.Haptic.success()

        Logger.persistence.info("Collections: created '\(trimmed)'")
    }

    // MARK: - Delete

    /// Deletes a non-default collection.
    ///
    /// Default collections (Saved Items, Board Prep, Research)
    /// cannot be deleted — this method is a no-op for them.
    ///
    /// - Parameters:
    ///   - collection: The collection to delete.
    ///   - modelContext: The SwiftData model context.
    func deleteCollection(
        _ collection: ContentCollection,
        modelContext: ModelContext
    ) {
        guard !collection.isDefault else {
            Logger.persistence.info("Collections: cannot delete default collection '\(collection.name)'")
            return
        }

        modelContext.delete(collection)
        saveContext(modelContext)

        collections.removeAll { $0.id == collection.id }
        HermesDesign.Haptic.light()

        Logger.persistence.info("Collections: deleted '\(collection.name)'")
    }

    // MARK: - Rename

    /// Renames a collection.
    ///
    /// - Parameters:
    ///   - collection: The collection to rename.
    ///   - newName: The new display name.
    ///   - modelContext: The SwiftData model context.
    func renameCollection(
        _ collection: ContentCollection,
        to newName: String,
        modelContext: ModelContext
    ) {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        collection.name = trimmed
        saveContext(modelContext)

        Logger.persistence.info("Collections: renamed to '\(trimmed)'")
    }

    // MARK: - Item Management

    /// Adds a content item to a collection.
    ///
    /// - Parameters:
    ///   - item: The content item to add.
    ///   - collection: The target collection.
    ///   - modelContext: The SwiftData model context.
    func addItem(
        _ item: ContentItem,
        to collection: ContentCollection,
        modelContext: ModelContext
    ) {
        guard !collection.items.contains(where: { $0.id == item.id }) else { return }

        collection.items.append(item)
        item.isSaved = true
        saveContext(modelContext)

        HermesDesign.Haptic.success()

        Logger.persistence.info(
            "Collections: added '\(item.title)' to '\(collection.name)'"
        )
    }

    /// Removes a content item from a collection.
    ///
    /// - Parameters:
    ///   - item: The content item to remove.
    ///   - collection: The collection to remove from.
    ///   - modelContext: The SwiftData model context.
    func removeItem(
        _ item: ContentItem,
        from collection: ContentCollection,
        modelContext: ModelContext
    ) {
        collection.items.removeAll { $0.id == item.id }

        // Only unset isSaved if item isn't in any other collection
        let stillSaved = collections.contains { c in
            c.id != collection.id && c.items.contains { $0.id == item.id }
        }
        if !stillSaved {
            item.isSaved = false
        }

        saveContext(modelContext)

        Logger.persistence.info(
            "Collections: removed '\(item.title)' from '\(collection.name)'"
        )
    }

    /// Checks whether a content item belongs to a given collection.
    func itemIsInCollection(
        _ item: ContentItem,
        collection: ContentCollection
    ) -> Bool {
        collection.items.contains { $0.id == item.id }
    }

    /// Toggles a content item's membership in a collection.
    func toggleItem(
        _ item: ContentItem,
        in collection: ContentCollection,
        modelContext: ModelContext
    ) {
        if itemIsInCollection(item, collection: collection) {
            removeItem(item, from: collection, modelContext: modelContext)
        } else {
            addItem(item, to: collection, modelContext: modelContext)
        }
    }

    // MARK: - Private

    /// Creates the three default collections on first launch.
    private func createDefaults(modelContext: ModelContext) {
        let defaults = [
            ContentCollection.savedItems(),
            ContentCollection.boardPrep(),
            ContentCollection.research()
        ]

        for collection in defaults {
            modelContext.insert(collection)
        }

        saveContext(modelContext)
        Logger.persistence.info("Collections: created default collections")
    }

    /// Saves the model context, logging any failure.
    private func saveContext(_ modelContext: ModelContext) {
        do {
            try modelContext.save()
        } catch {
            Logger.persistence.error(
                "Collections: save failed: \(error.localizedDescription)"
            )
        }
    }
}
