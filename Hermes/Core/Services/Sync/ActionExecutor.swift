//
//  ActionExecutor.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import Foundation
import SwiftData
import os.log

// MARK: - Action Executor

/// Dispatches offline actions to their corresponding service operations.
///
/// Routes each `OfflineAction` to the appropriate local or network
/// operation based on its `ActionType`. Most actions operate on
/// local SwiftData models (e.g., toggling `isSaved`), while
/// others may require network calls in future expansions.
///
/// - SeeAlso: `ActionSyncProcessor` for retry orchestration
/// - SeeAlso: `ActionType` for the supported action types
@MainActor
final class ActionExecutor {

    // MARK: Shared Instance

    static let shared = ActionExecutor()

    // MARK: Initialization

    private init() {}

    // MARK: - Execution

    /// Executes a single offline action.
    ///
    /// - Parameters:
    ///   - action: The offline action to execute.
    ///   - modelContext: The SwiftData context for persistence operations.
    /// - Returns: `true` if the action executed successfully.
    func execute(_ action: OfflineAction, modelContext: ModelContext) -> Bool {
        let actionType = action.actionType

        Logger.sync.debug("Executing action: \(actionType.rawValue) [\(action.id)]")

        switch actionType {
        case .saveArticle:
            return executeSaveArticle(payload: action.payload, modelContext: modelContext)

        case .unsaveArticle:
            return executeUnsaveArticle(payload: action.payload, modelContext: modelContext)

        case .markRead:
            return executeMarkRead(payload: action.payload, modelContext: modelContext)

        case .deleteItem:
            return executeDeleteItem(payload: action.payload, modelContext: modelContext)

        case .addToCollection:
            return executeAddToCollection(payload: action.payload, modelContext: modelContext)

        case .removeFromCollection:
            return executeRemoveFromCollection(payload: action.payload, modelContext: modelContext)

        case .share:
            // Share actions are fire-and-forget; mark as complete
            Logger.sync.debug("Share action replayed (no-op): \(action.id)")
            return true

        case .updatePreferences:
            // Preference updates are applied locally via UserDefaults
            return executeUpdatePreferences(payload: action.payload)
        }
    }

    // MARK: - Action Implementations

    private func executeSaveArticle(payload: Data, modelContext: ModelContext) -> Bool {
        guard let itemId = OfflineActionSerializer.extractContentItemId(from: payload) else {
            Logger.sync.error("Save article: missing content item ID in payload")
            return false
        }

        return updateContentItem(id: itemId, modelContext: modelContext) { item in
            item.isSaved = true
        }
    }

    private func executeUnsaveArticle(payload: Data, modelContext: ModelContext) -> Bool {
        guard let itemId = OfflineActionSerializer.extractContentItemId(from: payload) else {
            Logger.sync.error("Unsave article: missing content item ID in payload")
            return false
        }

        return updateContentItem(id: itemId, modelContext: modelContext) { item in
            item.isSaved = false
        }
    }

    private func executeMarkRead(payload: Data, modelContext: ModelContext) -> Bool {
        guard let itemId = OfflineActionSerializer.extractContentItemId(from: payload) else {
            Logger.sync.error("Mark read: missing content item ID in payload")
            return false
        }

        return updateContentItem(id: itemId, modelContext: modelContext) { item in
            item.isRead = true
        }
    }

    private func executeDeleteItem(payload: Data, modelContext: ModelContext) -> Bool {
        guard let itemId = OfflineActionSerializer.extractContentItemId(from: payload) else {
            Logger.sync.error("Delete item: missing content item ID in payload")
            return false
        }

        let descriptor = FetchDescriptor<ContentItem>(
            predicate: #Predicate { $0.id == itemId }
        )

        do {
            if let item = try modelContext.fetch(descriptor).first {
                modelContext.delete(item)
                try modelContext.save()
                Logger.sync.debug("Deleted content item: \(itemId)")
                return true
            } else {
                // Item already deleted — treat as success
                Logger.sync.debug("Delete item: item not found (already deleted): \(itemId)")
                return true
            }
        } catch {
            Logger.sync.error("Delete item failed: \(error.localizedDescription)")
            return false
        }
    }

    private func executeAddToCollection(payload: Data, modelContext: ModelContext) -> Bool {
        guard let itemId = OfflineActionSerializer.extractContentItemId(from: payload),
              let collectionId = OfflineActionSerializer.extractCollectionId(from: payload) else {
            Logger.sync.error("Add to collection: missing IDs in payload")
            return false
        }

        let itemDescriptor = FetchDescriptor<ContentItem>(
            predicate: #Predicate { $0.id == itemId }
        )
        let collectionDescriptor = FetchDescriptor<ContentCollection>(
            predicate: #Predicate { $0.id == collectionId }
        )

        do {
            guard let item = try modelContext.fetch(itemDescriptor).first,
                  let collection = try modelContext.fetch(collectionDescriptor).first else {
                Logger.sync.warning("Add to collection: item or collection not found")
                return true // Treat as success — entities may have been deleted
            }

            if !collection.items.contains(where: { $0.id == item.id }) {
                collection.items.append(item)
                try modelContext.save()
                Logger.sync.debug("Added item \(itemId) to collection \(collectionId)")
            }
            return true
        } catch {
            Logger.sync.error("Add to collection failed: \(error.localizedDescription)")
            return false
        }
    }

    private func executeRemoveFromCollection(payload: Data, modelContext: ModelContext) -> Bool {
        guard let itemId = OfflineActionSerializer.extractContentItemId(from: payload),
              let collectionId = OfflineActionSerializer.extractCollectionId(from: payload) else {
            Logger.sync.error("Remove from collection: missing IDs in payload")
            return false
        }

        let collectionDescriptor = FetchDescriptor<ContentCollection>(
            predicate: #Predicate { $0.id == collectionId }
        )

        do {
            guard let collection = try modelContext.fetch(collectionDescriptor).first else {
                Logger.sync.debug("Remove from collection: collection not found")
                return true
            }

            collection.items.removeAll { $0.id == itemId }
            try modelContext.save()
            Logger.sync.debug("Removed item \(itemId) from collection \(collectionId)")
            return true
        } catch {
            Logger.sync.error("Remove from collection failed: \(error.localizedDescription)")
            return false
        }
    }

    private func executeUpdatePreferences(payload: Data) -> Bool {
        let decoded = OfflineActionSerializer.decode(payload)
        guard let key = decoded["preferenceKey"],
              let value = decoded["preferenceValue"] else {
            Logger.sync.error("Update preferences: missing key/value")
            return false
        }

        UserDefaults.standard.set(value, forKey: key)
        Logger.sync.debug("Updated preference: \(key) = \(value)")
        return true
    }

    // MARK: - Helpers

    /// Fetches a content item by ID and applies a mutation.
    private func updateContentItem(
        id: UUID,
        modelContext: ModelContext,
        mutation: (ContentItem) -> Void
    ) -> Bool {
        let descriptor = FetchDescriptor<ContentItem>(
            predicate: #Predicate { $0.id == id }
        )

        do {
            guard let item = try modelContext.fetch(descriptor).first else {
                Logger.sync.warning("Content item not found: \(id)")
                return true // Treat as success — item may have been deleted
            }

            mutation(item)
            try modelContext.save()
            return true
        } catch {
            Logger.sync.error("Content item update failed: \(error.localizedDescription)")
            return false
        }
    }
}
