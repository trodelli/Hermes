//
//  TaxonomyService.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation
import os.log

// MARK: - Taxonomy Service

/// Actor-isolated service that loads and caches the industry taxonomy.
///
/// The taxonomy is loaded from the bundled `IndustryTaxonomy.json`
/// resource on first access and cached in memory for the lifetime
/// of the app. Future versions may support server-side taxonomy
/// updates with version comparison.
actor TaxonomyService {

    // MARK: Shared Instance

    static let shared = TaxonomyService()

    // MARK: Private Logger (embedded to avoid cross-isolation access)

    private nonisolated let log = Logger(subsystem: "theway.ink.Hermes", category: "onboarding")

    // MARK: Private State

    private var cachedTaxonomy: IndustryTaxonomy?

    // MARK: Initialization

    private init() {}

    // MARK: Public API

    /// Loads and returns the industry taxonomy.
    ///
    /// The taxonomy is loaded from the app bundle on first call
    /// and cached in memory for subsequent access.
    func loadTaxonomy() throws -> IndustryTaxonomy {
        if let cached = cachedTaxonomy {
            return cached
        }

        guard let url = Bundle.main.url(forResource: "IndustryTaxonomy", withExtension: "json") else {
            log.error("Failed to locate IndustryTaxonomy.json in bundle")
            throw HermesError.feedParseError(feedID: "IndustryTaxonomy.json")
        }

        do {
            let data = try Data(contentsOf: url)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            let taxonomy = try decoder.decode(IndustryTaxonomy.self, from: data)
            cachedTaxonomy = taxonomy
            log.info("Loaded taxonomy v\(taxonomy.version) with \(taxonomy.sectors.count) sectors")
            return taxonomy
        } catch {
            log.error("Failed to decode IndustryTaxonomy.json: \(error.localizedDescription)")
            throw HermesError.feedParseError(feedID: "IndustryTaxonomy.json: \(error.localizedDescription)")
        }
    }

    /// Returns all sectors from the loaded taxonomy.
    func sectors() throws -> [IndustryTaxonomy.Sector] {
        try loadTaxonomy().sectors
    }

    /// Returns a specific sector by ID.
    func sector(id: String) throws -> IndustryTaxonomy.Sector? {
        try loadTaxonomy().sectors.first { $0.id == id }
    }

    /// Returns all cross-sector tags.
    func crossSectorTags() throws -> [IndustryTaxonomy.CrossSectorTag] {
        try loadTaxonomy().crossSectorTags
    }

    /// Returns sub-sectors for a given sector ID.
    func subSectors(for sectorId: String) throws -> [IndustryTaxonomy.SubSector] {
        guard let sector = try sector(id: sectorId) else { return [] }
        return sector.subSectors
    }

    /// Returns the preset configuration for a given sector ID.
    func preset(for sectorId: String) throws -> IndustryPreset? {
        try sector(id: sectorId)?.preset
    }

    /// Clears the cached taxonomy, forcing a reload on next access.
    func invalidateCache() {
        cachedTaxonomy = nil
        log.debug("Taxonomy cache invalidated")
    }
}
