//
//  HermesSchemaV1.swift
//  Hermes
//
//  Created on 12/02/2026 — Phase 1: Data Persistence & Migration Safety.
//
//  Freezes the current schema as V1.0.0, the baseline for all future
//  versioned migrations. Every @Model type is registered here so that
//  SwiftData can detect schema changes between versions and apply
//  explicit migration stages instead of failing and deleting the store.
//
//  When adding new model types or changing stored properties in a future
//  release, create HermesSchemaV2 (or later) and add a corresponding
//  MigrationStage in HermesMigrationPlan.
//

import SwiftData

// MARK: - Hermes Schema V1

/// The initial versioned schema baseline for the Hermes data model.
///
/// Captures all 14 `@Model` types at their current definitions.
/// Future schema changes require a new `VersionedSchema` and an
/// explicit `MigrationStage` in ``HermesMigrationPlan``.
///
/// - SeeAlso: ``HermesMigrationPlan`` for migration orchestration
/// - SeeAlso: ``PersistenceController`` for container configuration
enum HermesSchemaV1: VersionedSchema {

    static let versionIdentifier = Schema.Version(1, 0, 0)

    static let models: [any PersistentModel.Type] = [
        ContentItem.self,
        EnrichmentData.self,
        MarketData.self,
        MADeal.self,
        WatchListItem.self,
        ContentCollection.self,
        InteractionSignal.self,
        TopicAffinity.self,
        UserPersona.self,
        Report.self,
        Affinity.self,
        TimePatternData.self,
        DepthPatternData.self,
        OfflineAction.self
    ]
}
