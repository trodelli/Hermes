//
//  KeychainService.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation
import Security
import os.log

// MARK: - Keychain Service

/// Actor-isolated service for secure credential storage using the iOS Keychain.
///
/// All sensitive credentials (API keys) are stored in the Keychain with
/// `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` protection level.
/// This ensures credentials are:
/// - Encrypted at rest
/// - Only accessible when the device is unlocked
/// - Not included in device backups
/// - Not transferred to other devices
///
/// Usage:
/// ```swift
/// let keychain = KeychainService.shared
///
/// // Store an API key
/// try await keychain.storeAPIKey("sk-ant-...", for: .claude)
///
/// // Retrieve an API key
/// let key = try await keychain.retrieveAPIKey(for: .claude)
///
/// // Delete an API key
/// try await keychain.deleteAPIKey(for: .claude)
/// ```
///
/// - SeeAlso: Technical Architecture Document §12.1
actor KeychainService {

    // MARK: - Singleton

    static let shared = KeychainService()
    private init() {}

    // MARK: - API Key Identifiers

    /// Identifiers for API keys stored in the Keychain.
    enum APIKeyIdentifier: String, Sendable {
        case claude = "hermes.claude-api-key"
        case newsAPI = "hermes.newsapi-api-key"
        case alphaVantage = "hermes.alphavantage-api-key"
        case finnhub = "hermes.finnhub-api-key"
        case perigon = "hermes.perigon-api-key"
        case polygon = "hermes.polygon-api-key"
        case youtube = "hermes.youtube-api-key"
        case openAI = "hermes.openai-api-key"
        case gemini = "hermes.gemini-api-key"
        case mistral = "hermes.mistral-api-key"
    }

    // MARK: - High-Level API Key Operations

    /// Stores an API key securely in the Keychain.
    ///
    /// If a key with the same identifier already exists, it will be updated.
    ///
    /// - Parameters:
    ///   - key: The API key string to store.
    ///   - identifier: The API key identifier.
    /// - Throws: `HermesError` if the operation fails.
    func storeAPIKey(_ key: String, for identifier: APIKeyIdentifier) throws {
        guard let data = key.data(using: .utf8) else {
            throw HermesError.persistenceFailed(underlying: "Could not encode API key.")
        }
        try store(key: identifier.rawValue, data: data)
        Logger.security.info("API key stored for \(identifier.rawValue)")
    }

    /// Retrieves an API key from the Keychain.
    ///
    /// - Parameter identifier: The API key identifier.
    /// - Returns: The stored API key string, or `nil` if not found.
    /// - Throws: `HermesError` if the retrieval operation fails (other than not found).
    func retrieveAPIKey(for identifier: APIKeyIdentifier) throws -> String? {
        guard let data = try retrieve(key: identifier.rawValue) else {
            return nil
        }
        guard let key = String(data: data, encoding: .utf8) else {
            throw HermesError.persistenceFailed(underlying: "Could not decode API key.")
        }
        return key
    }

    /// Deletes an API key from the Keychain.
    ///
    /// - Parameter identifier: The API key identifier.
    /// - Throws: `HermesError` if the deletion fails.
    func deleteAPIKey(for identifier: APIKeyIdentifier) throws {
        try delete(key: identifier.rawValue)
        Logger.security.info("API key deleted for \(identifier.rawValue)")
    }

    /// Checks whether an API key exists in the Keychain.
    ///
    /// - Parameter identifier: The API key identifier.
    /// - Returns: `true` if a key exists for the given identifier.
    func hasAPIKey(for identifier: APIKeyIdentifier) async -> Bool {
        (try? retrieve(key: identifier.rawValue)) != nil
    }

    // MARK: - Low-Level Keychain Operations

    /// Stores data in the Keychain.
    ///
    /// - Parameters:
    ///   - key: The key identifier for the Keychain item.
    ///   - data: The data to store.
    private func store(key: String, data: Data) throws {
        // Delete any existing item first
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConstants.Keychain.serviceName,
            kSecAttrAccount as String: key
        ]
        let deleteStatus = SecItemDelete(deleteQuery as CFDictionary)
        if deleteStatus != errSecSuccess && deleteStatus != errSecItemNotFound {
            Logger.security.warning("Keychain delete before store returned: \(deleteStatus)")
        }

        // Add the new item
        let addQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConstants.Keychain.serviceName,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemAdd(addQuery as CFDictionary, nil)

        guard status == errSecSuccess else {
            Logger.security.error("Keychain store failed with status: \(status)")
            throw HermesError.persistenceFailed(
                underlying: "Keychain store failed with status: \(status)"
            )
        }
    }

    /// Retrieves data from the Keychain.
    ///
    /// - Parameter key: The key identifier for the Keychain item.
    /// - Returns: The stored data, or `nil` if not found.
    private func retrieve(key: String) throws -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConstants.Keychain.serviceName,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        switch status {
        case errSecSuccess:
            return result as? Data
        case errSecItemNotFound:
            return nil
        default:
            Logger.security.error("Keychain retrieve failed with status: \(status)")
            throw HermesError.persistenceFailed(
                underlying: "Keychain retrieve failed with status: \(status)"
            )
        }
    }

    /// Deletes data from the Keychain.
    ///
    /// - Parameter key: The key identifier for the Keychain item.
    private func delete(key: String) throws {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConstants.Keychain.serviceName,
            kSecAttrAccount as String: key
        ]

        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess || status == errSecItemNotFound else {
            Logger.security.error("Keychain delete failed with status: \(status)")
            throw HermesError.persistenceFailed(
                underlying: "Keychain delete failed with status: \(status)"
            )
        }
    }
}
