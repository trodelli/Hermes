//
//  KeychainServiceTests.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Keychain Service Tests

/// Tests for `KeychainService` — actor-based secure credential storage.
///
/// These tests exercise the real iOS Keychain via Security framework.
/// Each test stores, retrieves, or deletes keys to validate the full round-trip.
@Suite("KeychainService")
struct KeychainServiceTests {

    // MARK: - Helpers

    /// A unique identifier scoped to this test run to avoid collisions.
    private let testKeyPrefix = "hermes.test.\(UUID().uuidString.prefix(8))"

    /// Cleans up a test key from the Keychain.
    private func cleanup(_ identifier: KeychainService.APIKeyIdentifier) async {
        try? await KeychainService.shared.deleteAPIKey(for: identifier)
    }

    // MARK: - Store & Retrieve

    @Test("Store and retrieve API key round-trip")
    func storeAndRetrieve() async throws {
        let keychain = KeychainService.shared
        let testKey = "sk-test-key-\(UUID().uuidString.prefix(8))"

        // Store
        try await keychain.storeAPIKey(testKey, for: .claude)

        // Retrieve
        let retrieved = try await keychain.retrieveAPIKey(for: .claude)
        #expect(retrieved == testKey)

        // Cleanup
        await cleanup(.claude)
    }

    @Test("Overwrite existing key updates the value")
    func overwriteKey() async throws {
        let keychain = KeychainService.shared
        let originalKey = "sk-original-\(UUID().uuidString.prefix(8))"
        let updatedKey = "sk-updated-\(UUID().uuidString.prefix(8))"

        // Store original
        try await keychain.storeAPIKey(originalKey, for: .newsAPI)

        // Overwrite
        try await keychain.storeAPIKey(updatedKey, for: .newsAPI)

        // Verify updated
        let retrieved = try await keychain.retrieveAPIKey(for: .newsAPI)
        #expect(retrieved == updatedKey)

        // Cleanup
        await cleanup(.newsAPI)
    }

    // MARK: - Retrieve Non-Existent

    @Test("Retrieve non-existent key returns nil")
    func retrieveNonExistent() async throws {
        let keychain = KeychainService.shared

        // Ensure key doesn't exist
        await cleanup(.finnhub)

        let result = try await keychain.retrieveAPIKey(for: .finnhub)
        #expect(result == nil)
    }

    // MARK: - Delete

    @Test("Delete removes stored key")
    func deleteKey() async throws {
        let keychain = KeychainService.shared
        let testKey = "sk-delete-test-\(UUID().uuidString.prefix(8))"

        // Store, then delete
        try await keychain.storeAPIKey(testKey, for: .alphaVantage)
        try await keychain.deleteAPIKey(for: .alphaVantage)

        // Verify deleted
        let result = try await keychain.retrieveAPIKey(for: .alphaVantage)
        #expect(result == nil)
    }

    @Test("Delete non-existent key does not throw")
    func deleteNonExistent() async throws {
        let keychain = KeychainService.shared

        // Ensure key doesn't exist first
        await cleanup(.finnhub)

        // Should not throw
        try await keychain.deleteAPIKey(for: .finnhub)
    }

    // MARK: - Has API Key

    @Test("hasAPIKey returns true when key exists")
    func hasAPIKeyTrue() async throws {
        let keychain = KeychainService.shared
        let testKey = "sk-has-test-\(UUID().uuidString.prefix(8))"

        try await keychain.storeAPIKey(testKey, for: .claude)
        let result = await keychain.hasAPIKey(for: .claude)
        #expect(result == true)

        await cleanup(.claude)
    }

    @Test("hasAPIKey returns false when key absent")
    func hasAPIKeyFalse() async throws {
        let keychain = KeychainService.shared

        await cleanup(.finnhub)
        let result = await keychain.hasAPIKey(for: .finnhub)
        #expect(result == false)
    }

    // MARK: - All Identifiers

    @Test("All APIKeyIdentifier cases have valid raw values")
    func identifierRawValues() {
        let expected: [KeychainService.APIKeyIdentifier: String] = [
            .claude: "hermes.claude-api-key",
            .newsAPI: "hermes.newsapi-api-key",
            .alphaVantage: "hermes.alphavantage-api-key",
            .finnhub: "hermes.finnhub-api-key"
        ]

        for (identifier, rawValue) in expected {
            #expect(identifier.rawValue == rawValue)
        }
    }
}
