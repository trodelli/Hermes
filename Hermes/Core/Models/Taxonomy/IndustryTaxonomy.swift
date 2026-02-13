//
//  IndustryTaxonomy.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation

// MARK: - Industry Taxonomy

/// The complete industry taxonomy structure, decoded from
/// the bundled `IndustryTaxonomy.json` resource.
///
/// This is the single source of truth for all sector definitions,
/// sub-sectors, cross-sector tags, and industry presets.
nonisolated struct IndustryTaxonomy: Codable, Sendable {
    let version: String
    let lastUpdated: Date
    let minimumAppVersion: String
    let sectors: [Sector]
    let crossSectorTags: [CrossSectorTag]
}

// MARK: - Sector

extension IndustryTaxonomy {

    /// A primary industry sector (e.g., "Technology & Software").
    nonisolated struct Sector: Codable, Identifiable, Sendable, Hashable {
        let id: String
        let name: String
        let icon: String               // SF Symbol name
        let description: String
        let keywords: [String]
        let subSectors: [SubSector]
        let preset: IndustryPreset
        let displayOrder: Int

        static func == (lhs: Sector, rhs: Sector) -> Bool {
            lhs.id == rhs.id
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(id)
        }
    }

    /// A sub-sector within a primary sector (e.g., "Digital Health" within Healthcare).
    nonisolated struct SubSector: Codable, Identifiable, Sendable, Hashable {
        let id: String
        let name: String
        let description: String
        let keywords: [String]
        let defaultWeight: Double
    }
}

// MARK: - Cross-Sector Tag

extension IndustryTaxonomy {

    /// A theme that spans multiple industries (e.g., "AI Ethics & Governance").
    nonisolated struct CrossSectorTag: Codable, Identifiable, Sendable, Hashable {
        let id: String
        let name: String
        let description: String
        let relevantSectors: [String]   // Sector IDs
        let keywords: [String]
    }
}

// MARK: - Industry Selection

/// Captures a user's selection within a specific industry sector,
/// including which sub-sectors they've chosen and their weights.
nonisolated struct IndustrySelection: Codable, Hashable, Sendable {
    let sectorId: String
    let sectorName: String
    var subSectors: [SubSectorSelection]
    var crossSectorTags: [String]

    /// A selected sub-sector with its relevance weight.
    nonisolated struct SubSectorSelection: Codable, Hashable, Sendable {
        let id: String
        let name: String
        var weight: Double              // 0.0–1.0, default 1.0
    }
}

// MARK: - Content Depth

/// Controls the depth of AI-generated content.
/// Mapped from onboarding selection and adjustable from Settings.
enum ContentDepth: String, Codable, CaseIterable, Sendable {
    case brief
    case standard
    case deep

    var displayName: String {
        switch self {
        case .brief: "Brief"
        case .standard: "Standard"
        case .deep: "Deep"
        }
    }

    var summaryWordRange: ClosedRange<Int> {
        switch self {
        case .brief: 50...100
        case .standard: 200...400
        case .deep: 400...800
        }
    }

    var descriptionText: String {
        switch self {
        case .brief:
            "Headlines and highlights. Scannable in under a minute."
        case .standard:
            "Full intelligence with insights and actions. The complete Hermes experience."
        case .deep:
            "Extended analysis with comprehensive context. For research and board preparation."
        }
    }
}

// MARK: - Notification Tier

/// Controls notification frequency and content.
enum NotificationTier: String, Codable, CaseIterable, Sendable {
    case minimal
    case standard
    case active
    case custom

    var displayName: String {
        switch self {
        case .minimal: "Minimal"
        case .standard: "Standard"
        case .active: "Active"
        case .custom: "Custom"
        }
    }
}
