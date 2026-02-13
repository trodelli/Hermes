//
//  ActionType.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import Foundation

// MARK: - Action Type

/// Defines all action types that can be queued while offline.
///
/// Each case represents a discrete user action that requires
/// persistence or network access. When the device is offline,
/// these actions are serialized into `OfflineAction` models
/// and replayed upon reconnection.
///
/// - SeeAlso: `OfflineAction` for the queued action model
/// - SeeAlso: `ActionExecutor` for action dispatch
enum ActionType: String, Codable, CaseIterable, Sendable {
    case saveArticle
    case unsaveArticle
    case markRead
    case share
    case updatePreferences
    case deleteItem
    case addToCollection
    case removeFromCollection

    /// Human-readable label for queue status UI.
    var displayName: String {
        switch self {
        case .saveArticle: "Save Article"
        case .unsaveArticle: "Unsave Article"
        case .markRead: "Mark as Read"
        case .share: "Share"
        case .updatePreferences: "Update Preferences"
        case .deleteItem: "Delete Item"
        case .addToCollection: "Add to Collection"
        case .removeFromCollection: "Remove from Collection"
        }
    }

    /// SF Symbol name for this action type.
    var icon: String {
        switch self {
        case .saveArticle: "bookmark.fill"
        case .unsaveArticle: "bookmark.slash"
        case .markRead: "eye.fill"
        case .share: "square.and.arrow.up"
        case .updatePreferences: "gearshape"
        case .deleteItem: "trash"
        case .addToCollection: "folder.badge.plus"
        case .removeFromCollection: "folder.badge.minus"
        }
    }
}

// MARK: - Action Priority

/// Processing priority for offline actions.
///
/// Higher-priority actions are processed first during
/// sync-on-reconnect. Priority affects queue ordering
/// and eviction when the queue reaches capacity.
enum ActionPriority: Int, Codable, Comparable, Sendable {
    case high = 0
    case normal = 1
    case low = 2

    nonisolated static func < (lhs: ActionPriority, rhs: ActionPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var displayName: String {
        switch self {
        case .high: "High"
        case .normal: "Normal"
        case .low: "Low"
        }
    }
}

// MARK: - Action Status

/// Processing status of a queued offline action.
enum ActionStatus: String, Codable, Sendable {
    /// Waiting to be processed.
    case pending
    /// Currently being processed.
    case processing
    /// Failed after maximum retries.
    case failed
    /// Stale — awaiting user confirmation.
    case stale
}
