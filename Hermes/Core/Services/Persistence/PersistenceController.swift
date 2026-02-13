//
//  PersistenceController.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 12/02/2026 — Integrated HermesMigrationPlan for safe
//  versioned schema evolution. All ModelContainer initializations now
//  pass the migration plan to prevent store-destroying failures.
//  Updated on 13/02/2026 — Added async initialize() to move heavy
//  I/O off the main thread during app startup.
//

import Foundation
import SwiftData
import os.log

// MARK: - Persistence Controller

/// SwiftData container configuration and lifecycle management.
///
/// Configures the `ModelContainer` with all entity types,
/// migration plans, and store options. Provides separate
/// configurations for production and SwiftUI previews.
///
/// The container is initialized asynchronously via `initialize()`
/// to avoid blocking the main thread with SQLite I/O and migrations.
/// `HermesApp` calls `initialize()` in a `.task` modifier and shows
/// a loading state until `isReady == true`.
///
/// Usage in `HermesApp.swift`:
/// ```swift
/// .task {
///     await PersistenceController.shared.initialize()
/// }
/// // Then:
/// if let container = PersistenceController.shared.container {
///     RootView().modelContainer(container)
/// }
/// ```
///
/// Usage in SwiftUI previews:
/// ```swift
/// #Preview {
///     ContentDetailView(item: .preview)
///         .modelContainer(PersistenceController.preview().container!)
/// }
/// ```
///
/// - SeeAlso: Technical Architecture Document §5, §9
@Observable @MainActor
final class PersistenceController {

    // MARK: Shared Instance

    static let shared = PersistenceController()

    // MARK: Properties

    /// The configured SwiftData model container.
    /// `nil` until `initialize()` completes.
    private(set) var container: ModelContainer?

    /// Whether initialization is complete.
    var isReady: Bool { container != nil }

    // MARK: Entity Types

    /// All SwiftData model types registered in the container.
    ///
    /// When adding new `@Model` types, register them here.
    /// Order matters for migration — append new types at the end.
    ///
    /// This array is `internal` (not `private`) so that `TestContainer`
    /// can reference the same list, preventing schema mismatch crashes.
    static let modelTypes: [any PersistentModel.Type] = [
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

    // MARK: Schema

    private static let schema = Schema(modelTypes)

    // MARK: Initialization

    private init() {}

    /// Initializes the `ModelContainer` asynchronously.
    ///
    /// Performs I/O-bound work (SQLite file access, schema migration)
    /// on a background thread to avoid blocking the main thread at launch.
    /// Call this once from `HermesApp.body` via a `.task` modifier.
    func initialize() async {
        guard container == nil else { return }

        let schema = Self.schema

        // Perform heavy container creation on a background thread
        let result: ModelContainer? = await Task.detached(priority: .userInitiated) {
            let configuration = ModelConfiguration(
                "Hermes",
                schema: schema,
                isStoredInMemoryOnly: false,
                allowsSave: true
            )

            do {
                let container = try ModelContainer(
                    for: schema,
                    migrationPlan: HermesMigrationPlan.self,
                    configurations: [configuration]
                )
                return container
            } catch {
                Logger.persistence.error("Initial container creation failed: \(error.localizedDescription). Attempting recovery by deleting store.")

                // Attempt recovery: delete the incompatible store and recreate
                await Self.deleteStoreFiles()

                do {
                    let container = try ModelContainer(
                        for: schema,
                        migrationPlan: HermesMigrationPlan.self,
                        configurations: [configuration]
                    )
                    return container
                } catch {
                    Logger.persistence.critical("Failed to create model container even after store reset: \(error.localizedDescription)")
                    return nil
                }
            }
        }.value

        if let result {
            container = result
            Logger.persistence.info("Persistence container initialized with \(Self.modelTypes.count) entity types")
        } else {
            // Terminal failure — present an error state rather than crashing
            Logger.persistence.critical("PersistenceController: container initialization failed fatally")
        }
    }

    /// Deletes the persistent store files to allow recovery from migration failures.
    ///
    /// This removes the SQLite database and its write-ahead log / shared-memory files
    /// from the app group container. Data will be regenerated on next launch.
    private static func deleteStoreFiles() {
        guard let groupURL = FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.theway.ink.Hermes"
        ) else {
            Logger.persistence.error("Could not locate app group container for store deletion")
            // Fallback: try the default Application Support directory
            deleteStoreFilesFromApplicationSupport()
            return
        }

        let storeURL = groupURL
            .appendingPathComponent("Library", isDirectory: true)
            .appendingPathComponent("Application Support", isDirectory: true)
            .appendingPathComponent("Hermes.store")

        deleteFiles(at: storeURL)
    }

    /// Fallback deletion from the default Application Support directory.
    private static func deleteStoreFilesFromApplicationSupport() {
        guard let appSupportURL = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else { return }

        let storeURL = appSupportURL.appendingPathComponent("Hermes.store")
        deleteFiles(at: storeURL)
    }

    /// Removes the SQLite store file and its associated WAL/SHM files.
    private static func deleteFiles(at storeURL: URL) {
        let fm = FileManager.default
        let extensions = ["", "-wal", "-shm"]

        for ext in extensions {
            let url = ext.isEmpty ? storeURL : URL(fileURLWithPath: storeURL.path + ext)
            if fm.fileExists(atPath: url.path) {
                do {
                    try fm.removeItem(at: url)
                    Logger.persistence.info("Deleted store file: \(url.lastPathComponent)")
                } catch {
                    Logger.persistence.error("Failed to delete \(url.lastPathComponent): \(error.localizedDescription)")
                }
            }
        }
    }

    // MARK: Initialization — Preview

    /// Creates a preview persistence controller with in-memory storage.
    ///
    /// Data created in preview containers is ephemeral and
    /// discarded when the preview closes.
    static func preview() -> PersistenceController {
        PersistenceController(inMemory: true)
    }

    /// Private initializer for in-memory (preview) containers.
    private init(inMemory: Bool) {
        let configuration = ModelConfiguration(
            "HermesPreview",
            schema: Self.schema,
            isStoredInMemoryOnly: true,
            allowsSave: true
        )

        do {
            container = try ModelContainer(
                for: Self.schema,
                migrationPlan: HermesMigrationPlan.self,
                configurations: [configuration]
            )
        } catch {
            fatalError("Failed to create preview ModelContainer: \(error)")
        }
    }

    // MARK: Convenience

    /// Returns the main model context for the container, if initialized.
    var mainContext: ModelContext? {
        container?.mainContext
    }

    /// Returns the container, force-unwrapping with a descriptive failure.
    ///
    /// Use this only in service-layer code that is guaranteed to run
    /// after `initialize()` has completed (e.g., `OfflineActionStore`,
    /// `ActionSyncProcessor`). For UI code, prefer the optional `container`.
    var requireContainer: ModelContainer {
        guard let container else {
            preconditionFailure("PersistenceController.requireContainer accessed before initialize() completed")
        }
        return container
    }
}
