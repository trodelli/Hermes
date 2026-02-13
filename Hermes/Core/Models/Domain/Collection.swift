//
//  Collection.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 12/02/2026 — Renamed from Collection to ContentCollection
//  to avoid shadowing Swift.Collection protocol, which causes SwiftData
//  schema generation to crash at runtime (ModelContainer fatalError).
//  Updated on 12/02/2026 — Added schema-level defaults for migration safety.
//  Updated on 13/02/2026 — Replaced stored itemCount with computed property
//  to eliminate denormalization drift risk (Phase 4, item 4.1).
//

import Foundation
import SwiftData

// MARK: - Content Collection

/// A named group of saved content items.
///
/// Hermes provides three default collections created during
/// onboarding: "Saved Items", "Board Prep", and "Research".
/// Users can create custom collections to organise content
/// around themes, meetings, or ongoing projects.
///
/// Named `ContentCollection` rather than `Collection` to avoid
/// shadowing Swift's `Collection` protocol, which causes SwiftData
/// schema generation failures at runtime.
///
/// - SeeAlso: Technical Architecture Document §5.1
/// - SeeAlso: `ContentItem` for the inverse relationship
@Model
final class ContentCollection {

    // MARK: Identity

    @Attribute(.unique) var id: UUID = UUID()
    var name: String = ""
    var createdAt: Date = Date.now

    // MARK: Metadata

    /// Whether this is a system-default collection.
    /// Default collections cannot be deleted.
    var isDefault: Bool = false
    /// Item count derived from the `items` relationship.
    ///
    /// Computed rather than stored to eliminate denormalization risk —
    /// any mutation to `items` is automatically reflected here.
    var itemCount: Int { items.count }

    // MARK: Relationships

    /// Content items in this collection (many-to-many).
    @Relationship(deleteRule: .nullify)
    var items: [ContentItem]

    // MARK: Initialization

    init(
        name: String,
        isDefault: Bool = false
    ) {
        self.id = UUID()
        self.name = name
        self.createdAt = .now
        self.isDefault = isDefault
        self.items = []
    }
}

// MARK: - Default Collections

extension ContentCollection {

    /// The default "Saved Items" collection.
    static func savedItems() -> ContentCollection {
        ContentCollection(name: "Saved Items", isDefault: true)
    }

    /// The default "Board Prep" collection.
    static func boardPrep() -> ContentCollection {
        ContentCollection(name: "Board Prep", isDefault: true)
    }

    /// The default "Research" collection.
    static func research() -> ContentCollection {
        ContentCollection(name: "Research", isDefault: true)
    }
}
