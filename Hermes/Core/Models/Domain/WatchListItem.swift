//
//  WatchListItem.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 12/02/2026 — Added schema-level defaults for migration safety.
//

import Foundation
import SwiftData

// MARK: - Watch List Item

/// A symbol on the user's watch list.
///
/// Populated initially from `IndustryPreset.watchListCompanies`
/// during onboarding, then editable by the user in the
/// Markets view. Watch list items drive which `MarketData`
/// entities are actively refreshed.
///
/// - SeeAlso: `IndustryPreset.CompanyReference` for preset data
/// - SeeAlso: `MarketData` for real-time price data
@Model
final class WatchListItem {

    // MARK: Identity

    @Attribute(.unique) var id: UUID = UUID()
    var symbol: String = ""
    var name: String = ""

    // MARK: Metadata

    /// When the item was added to the watch list.
    var addedAt: Date = Date.now
    /// Display order in the watch list (lower = higher).
    var displayOrder: Int = 0
    /// Sector ID linking back to the taxonomy (if preset-derived).
    var sectorId: String?
    /// Brief note on why this symbol is relevant.
    var relevanceNote: String?

    // MARK: Initialization

    init(
        symbol: String,
        name: String,
        displayOrder: Int = 0,
        sectorId: String? = nil,
        relevanceNote: String? = nil
    ) {
        self.id = UUID()
        self.symbol = symbol
        self.name = name
        self.addedAt = .now
        self.displayOrder = displayOrder
        self.sectorId = sectorId
        self.relevanceNote = relevanceNote
    }

    /// Creates a watch list item from an industry preset company.
    convenience init(from companyRef: IndustryPreset.CompanyReference, sectorId: String, order: Int) {
        self.init(
            symbol: companyRef.symbol,
            name: companyRef.name,
            displayOrder: order,
            sectorId: sectorId,
            relevanceNote: companyRef.relevanceNote
        )
    }
}
