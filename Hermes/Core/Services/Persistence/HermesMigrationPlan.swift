//
//  HermesMigrationPlan.swift
//  Hermes
//
//  Created on 12/02/2026 — Phase 1: Data Persistence & Migration Safety.
//
//  Declares the ordered sequence of schema versions and the migration
//  stages between them. SwiftData uses this plan to transform the
//  on-disk store from any previous version to the current version
//  without data loss.
//
//  To add a migration:
//    1. Create a new VersionedSchema (e.g., HermesSchemaV2)
//    2. Append it to the `schemas` array below
//    3. Add a MigrationStage describing the transformation
//    4. Use .lightweight for additive changes with defaults,
//       or .custom for complex transformations
//

import SwiftData

// MARK: - Hermes Migration Plan

/// Orchestrates schema migration across Hermes application updates.
///
/// Currently contains only V1 (the baseline). No migration stages
/// are needed until a V2 schema is introduced. Adding a new model
/// property with a schema-level default requires only a lightweight
/// migration stage.
///
/// Example — adding V2:
/// ```swift
/// static var schemas: [any VersionedSchema.Type] = [
///     HermesSchemaV1.self,
///     HermesSchemaV2.self
/// ]
///
/// static var stages: [MigrationStage] = [
///     .lightweight(fromVersion: HermesSchemaV1.self,
///                  toVersion: HermesSchemaV2.self)
/// ]
/// ```
///
/// - SeeAlso: ``HermesSchemaV1`` for the baseline schema
/// - SeeAlso: ``PersistenceController`` for container configuration
enum HermesMigrationPlan: SchemaMigrationPlan {

    static let schemas: [any VersionedSchema.Type] = [
        HermesSchemaV1.self
    ]

    static let stages: [MigrationStage] = []
}
