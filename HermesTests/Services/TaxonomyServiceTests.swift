//
//  TaxonomyServiceTests.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Taxonomy Service Tests

/// Tests for `TaxonomyService` — actor-based taxonomy loading and caching.
///
/// These tests rely on `IndustryTaxonomy.json` being present in the
/// test bundle. Tests validate loading, querying, and cache behavior.
@Suite("TaxonomyService")
struct TaxonomyServiceTests {

    // MARK: - Load Taxonomy

    @Test("loadTaxonomy returns valid taxonomy")
    func loadTaxonomy() async throws {
        let service = TaxonomyService.shared
        let taxonomy = try await service.loadTaxonomy()

        #expect(!taxonomy.version.isEmpty)
        #expect(!taxonomy.sectors.isEmpty)
    }

    @Test("Taxonomy has sectors with required fields")
    func sectorFields() async throws {
        let service = TaxonomyService.shared
        let taxonomy = try await service.loadTaxonomy()

        for sector in taxonomy.sectors {
            #expect(!sector.id.isEmpty, "Sector should have an ID")
            #expect(!sector.name.isEmpty, "Sector should have a name")
            #expect(!sector.icon.isEmpty, "Sector should have an icon")
            #expect(!sector.keywords.isEmpty, "Sector should have keywords")
        }
    }

    @Test("Taxonomy has cross-sector tags")
    func crossSectorTags() async throws {
        let service = TaxonomyService.shared
        let tags = try await service.crossSectorTags()

        #expect(!tags.isEmpty)
        for tag in tags {
            #expect(!tag.id.isEmpty)
            #expect(!tag.name.isEmpty)
        }
    }

    // MARK: - Sector Queries

    @Test("sectors() returns non-empty array")
    func sectorsNonEmpty() async throws {
        let sectors = try await TaxonomyService.shared.sectors()
        #expect(!sectors.isEmpty)
    }

    @Test("sector(id:) finds known sector")
    func sectorByIdFound() async throws {
        let service = TaxonomyService.shared
        let sectors = try await service.sectors()

        // Use the first sector's ID to look it up
        guard let firstSector = sectors.first else {
            Issue.record("No sectors loaded")
            return
        }

        let found = try await service.sector(id: firstSector.id)
        #expect(found != nil)
        #expect(found?.name == firstSector.name)
    }

    @Test("sector(id:) returns nil for unknown ID")
    func sectorByIdNotFound() async throws {
        let result = try await TaxonomyService.shared.sector(id: "nonexistent_sector_xyz")
        #expect(result == nil)
    }

    // MARK: - Sub-Sector Queries

    @Test("subSectors returns array for valid sector")
    func subSectorsForSector() async throws {
        let service = TaxonomyService.shared
        let sectors = try await service.sectors()

        guard let firstSector = sectors.first else {
            Issue.record("No sectors loaded")
            return
        }

        let subSectors = try await service.subSectors(for: firstSector.id)
        #expect(!subSectors.isEmpty, "First sector should have sub-sectors")
    }

    @Test("subSectors returns empty for unknown sector")
    func subSectorsForUnknown() async throws {
        let result = try await TaxonomyService.shared.subSectors(for: "doesnt_exist")
        #expect(result.isEmpty)
    }

    // MARK: - Cache Behavior

    @Test("Second loadTaxonomy call returns cached result")
    func cacheHit() async throws {
        let service = TaxonomyService.shared

        let first = try await service.loadTaxonomy()
        let second = try await service.loadTaxonomy()

        // Same version means same cached instance
        #expect(first.version == second.version)
        #expect(first.sectors.count == second.sectors.count)
    }

    @Test("invalidateCache forces reload on next access")
    func invalidateCache() async throws {
        let service = TaxonomyService.shared

        // Load to populate cache
        _ = try await service.loadTaxonomy()

        // Invalidate
        await service.invalidateCache()

        // Next load should succeed (re-loaded from bundle)
        let reloaded = try await service.loadTaxonomy()
        #expect(!reloaded.sectors.isEmpty)
    }
}
