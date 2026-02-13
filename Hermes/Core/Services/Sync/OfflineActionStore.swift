//
//  OfflineActionStore.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import Foundation
import SwiftData
import os.log

// MARK: - Offline Action Store

/// Persistence layer for offline action queue operations.
///
/// Wraps SwiftData fetch/save/delete operations for `OfflineAction`
/// models. All operations use a dedicated background `ModelContext`
/// to avoid blocking the main thread.
///
/// This type is used internally by `OfflineActionQueue` and should
/// not be called directly from view or service layers.
///
/// - SeeAlso: `OfflineActionQueue` for the public queue interface
/// - SeeAlso: `OfflineAction` for the persisted model
actor OfflineActionStore {

    // MARK: Shared Instance

    @MainActor static let shared = OfflineActionStore(container: PersistenceController.shared.requireContainer)

    // MARK: Private

    private let container: ModelContainer

    // MARK: Initialization

    /// Testing initializer with injectable container.
    init(container: ModelContainer) {
        self.container = container
    }

    // MARK: - CRUD Operations

    /// Persists a new offline action.
    ///
    /// - Parameter action: The action to save.
    /// - Throws: SwiftData persistence errors.
    @discardableResult
    func save(_ action: OfflineAction) throws -> Bool {
        let context = ModelContext(container)
        context.insert(action)
        try context.save()
        Logger.sync.debug("Persisted offline action: \(action.actionTypeRaw) [\(action.id)]")
        return true
    }

    /// Fetches pending actions sorted by priority (ascending) then creation date.
    ///
    /// - Parameter limit: Maximum number of actions to return.
    /// - Returns: Array of pending actions in processing order.
    func fetchPending(limit: Int = 50) throws -> [OfflineAction] {
        let context = ModelContext(container)
        let pendingStatus = ActionStatus.pending.rawValue

        var descriptor = FetchDescriptor<OfflineAction>(
            predicate: #Predicate { $0.statusRaw == pendingStatus },
            sortBy: [
                SortDescriptor(\.priorityRaw, order: .forward),
                SortDescriptor(\.createdAt, order: .forward)
            ]
        )
        descriptor.fetchLimit = limit

        return try context.fetch(descriptor)
    }

    /// Fetches all actions regardless of status.
    ///
    /// - Returns: All queued actions in priority order.
    func fetchAll() throws -> [OfflineAction] {
        let context = ModelContext(container)

        let descriptor = FetchDescriptor<OfflineAction>(
            sortBy: [
                SortDescriptor(\.priorityRaw, order: .forward),
                SortDescriptor(\.createdAt, order: .forward)
            ]
        )

        return try context.fetch(descriptor)
    }

    /// Deletes a specific action by ID.
    ///
    /// - Parameter id: The action's UUID.
    func delete(id: UUID) throws {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<OfflineAction>(
            predicate: #Predicate { $0.id == id }
        )

        if let action = try context.fetch(descriptor).first {
            context.delete(action)
            try context.save()
            Logger.sync.debug("Deleted offline action: \(id)")
        }
    }

    /// Removes all actions from the queue.
    func deleteAll() throws {
        let context = ModelContext(container)
        try context.delete(model: OfflineAction.self)
        try context.save()
        Logger.sync.info("Cleared all offline actions")
    }

    /// Returns the total number of queued actions.
    func count() throws -> Int {
        let context = ModelContext(container)
        return try context.fetchCount(FetchDescriptor<OfflineAction>())
    }

    /// Returns the number of pending actions.
    func pendingCount() throws -> Int {
        let context = ModelContext(container)
        let pendingStatus = ActionStatus.pending.rawValue
        let descriptor = FetchDescriptor<OfflineAction>(
            predicate: #Predicate { $0.statusRaw == pendingStatus }
        )
        return try context.fetchCount(descriptor)
    }

    /// Updates an action's status.
    ///
    /// - Parameters:
    ///   - id: The action's UUID.
    ///   - status: The new status.
    func updateStatus(id: UUID, status: ActionStatus) throws {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<OfflineAction>(
            predicate: #Predicate { $0.id == id }
        )

        if let action = try context.fetch(descriptor).first {
            action.statusRaw = status.rawValue
            try context.save()
        }
    }

    /// Increments the retry count for an action.
    ///
    /// - Parameter id: The action's UUID.
    /// - Returns: The new retry count.
    @discardableResult
    func incrementRetry(id: UUID) throws -> Int {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<OfflineAction>(
            predicate: #Predicate { $0.id == id }
        )

        if let action = try context.fetch(descriptor).first {
            action.retryCount += 1
            action.statusRaw = action.isExhausted
                ? ActionStatus.failed.rawValue
                : ActionStatus.pending.rawValue
            try context.save()
            return action.retryCount
        }
        return 0
    }

    /// Checks whether an action with the given ID already exists.
    ///
    /// - Parameter id: The action's UUID to check.
    /// - Returns: `true` if a duplicate exists.
    func exists(id: UUID) throws -> Bool {
        let context = ModelContext(container)
        let descriptor = FetchDescriptor<OfflineAction>(
            predicate: #Predicate { $0.id == id }
        )
        return try context.fetchCount(descriptor) > 0
    }
}
