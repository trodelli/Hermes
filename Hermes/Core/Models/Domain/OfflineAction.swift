//
//  OfflineAction.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//  Updated on 12/02/2026 — Added schema-level defaults for migration
//  safety. @unchecked Sendable retained: required for cross-actor
//  usage in OfflineActionQueue.allActions() and ActionSyncProcessor.
//

import Foundation
import SwiftData

// MARK: - Offline Action

/// A queued user action captured while the device is offline.
///
/// Offline actions are persisted to SwiftData immediately when created,
/// ensuring they survive app restarts. On reconnection, the `SyncManager`
/// processes actions in priority order through the `ActionSyncProcessor`.
///
/// Each action carries a deterministic ID for deduplication, a JSON payload
/// with action-specific data, and retry/priority metadata for processing.
///
/// Usage:
/// ```swift
/// let action = OfflineAction(
///     actionType: .saveArticle,
///     payload: try OfflineActionSerializer.contentItemPayload(id: itemId),
///     priority: .high
/// )
/// await OfflineActionQueue.shared.enqueue(action)
/// ```
///
/// - SeeAlso: `OfflineActionQueue` for queue management
/// - SeeAlso: `ActionSyncProcessor` for processing logic
/// - SeeAlso: `ActionType` for supported action types
@Model
final class OfflineAction: @unchecked Sendable {

    // MARK: Identity

    /// Deterministic ID for deduplication.
    @Attribute(.unique) var id: UUID = UUID()

    // MARK: Action Definition

    /// Raw value of the `ActionType` enum.
    var actionTypeRaw: String = "saveArticle"

    /// JSON-encoded payload with action-specific parameters.
    var payload: Data = Data()

    // MARK: Metadata

    /// When the action was queued.
    var createdAt: Date = Date.now

    /// Number of retry attempts so far.
    var retryCount: Int = 0

    /// Priority raw value (0=high, 1=normal, 2=low).
    var priorityRaw: Int = 1

    /// Current processing status raw value.
    var statusRaw: String = "pending"

    // MARK: Initialization

    init(
        id: UUID = UUID(),
        actionType: ActionType,
        payload: Data,
        priority: ActionPriority = .normal
    ) {
        self.id = id
        self.actionTypeRaw = actionType.rawValue
        self.payload = payload
        self.createdAt = .now
        self.retryCount = 0
        self.priorityRaw = priority.rawValue
        self.statusRaw = ActionStatus.pending.rawValue
    }
}

// MARK: - Computed Properties

extension OfflineAction {

    /// Typed action type from raw storage.
    nonisolated var actionType: ActionType {
        ActionType(rawValue: actionTypeRaw) ?? .saveArticle
    }

    /// Typed priority from raw storage.
    nonisolated var priority: ActionPriority {
        ActionPriority(rawValue: priorityRaw) ?? .normal
    }

    /// Typed status from raw storage.
    nonisolated var status: ActionStatus {
        ActionStatus(rawValue: statusRaw) ?? .pending
    }

    /// Whether this action has exceeded the maximum retry limit.
    nonisolated var isExhausted: Bool {
        retryCount >= AppConstants.OfflineQueue.maxRetryAttempts
    }

    /// Whether this action is stale (older than threshold).
    nonisolated var isStale: Bool {
        let threshold = TimeInterval(AppConstants.OfflineQueue.staleActionThresholdHours * 3600)
        return Date.now.timeIntervalSince(createdAt) > threshold
    }
}
