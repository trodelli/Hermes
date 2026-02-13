//
//  TestHelpers.swift
//  HermesTests
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 09/02/2026 — Unified context creation to eliminate
//  EXC_BREAKPOINT crashes from SwiftData mainContext conflicts.
//
//  Purpose: Provides in-memory SwiftData containers for unit tests.
//  All contexts are now background contexts to avoid threading
//  assertions when the test host app claims mainContext.
//

import Foundation
import SwiftData
@testable import Hermes

// MARK: - In-Memory SwiftData Container

/// Provides an in-memory `ModelContainer` for unit tests.
///
/// Uses `PersistenceController.modelTypes` as the single source of
/// truth for the schema, ensuring test and production schemas never
/// diverge (which causes the EXC_BREAKPOINT crash at `context.insert()`).
///
/// ## Why Background Contexts Only
///
/// The test target uses the Hermes app as its test host. When tests
/// run, `HermesApp` initializes `PersistenceController.shared`, which
/// claims `mainContext` on the main actor. If a test then creates a
/// second in-memory container and accesses *its* `mainContext`,
/// SwiftData's internal threading assertions fire, producing
/// `EXC_BREAKPOINT` (`___lldb_unnamed_symbol5123`) crashes.
///
/// The fix is simple: **never use `mainContext` in tests**. Instead,
/// every call returns `ModelContext(container)` — a standalone context
/// that does not conflict with the app's `mainContext`.
///
/// This is safe because:
/// - Each test gets a fresh in-memory container (no shared state)
/// - `ModelContext(container)` is not bound to any specific actor
/// - SwiftData operations (insert, fetch, save) work identically
@MainActor
enum TestContainer {

    /// Creates a fresh in-memory container for each test.
    ///
    /// Uses a UUID-based configuration name to avoid collisions
    /// with the app's `PersistenceController.shared` container
    /// that initializes when the test host launches.
    static func create() throws -> ModelContainer {
        let schema = Schema(PersistenceController.modelTypes)

        let config = ModelConfiguration(
            "HermesTest-\(UUID().uuidString)",
            schema: schema,
            isStoredInMemoryOnly: true,
            allowsSave: true,
            cloudKitDatabase: .none
        )

        return try ModelContainer(for: schema, configurations: [config])
    }

    /// Creates a model context from a fresh in-memory container.
    ///
    /// Returns a standalone `ModelContext` (not `mainContext`) to
    /// avoid SwiftData threading assertion crashes when the test
    /// host app has already initialized its own `mainContext`.
    ///
    /// This is the standard method for all test context creation.
    static func createContext() throws -> ModelContext {
        let container = try create()
        return ModelContext(container)
    }

    /// Creates a standalone model context — identical to `createContext()`.
    ///
    /// This alias exists for readability in tests that explicitly pass
    /// the context across actor boundaries (e.g., to `CacheManager`).
    /// Functionally identical to `createContext()`.
    static func createBackgroundContext() throws -> ModelContext {
        try createContext()
    }
}
