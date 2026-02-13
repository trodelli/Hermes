//
//  OfflineActionSerializer.swift
//  Hermes
//
//  Created for Phase 18: Offline & Network Resilience
//

import Foundation
import os.log

// MARK: - Offline Action Serializer

/// JSON encode/decode helper for offline action payloads.
///
/// Provides type-safe factory methods for creating action payloads
/// and extracting values from serialized data. Uses `JSONSerialization`
/// for flexible `[String: Any]` payloads that can carry arbitrary
/// action parameters.
///
/// Usage:
/// ```swift
/// let payload = try OfflineActionSerializer.contentItemPayload(id: itemId)
/// let action = OfflineAction(actionType: .saveArticle, payload: payload)
/// ```
///
/// - SeeAlso: `OfflineAction` for the queued action model
enum OfflineActionSerializer {

    // MARK: - Encoding

    /// Encodes a dictionary payload to JSON data.
    ///
    /// - Parameter payload: Key-value pairs to serialize.
    /// - Returns: JSON-encoded data.
    /// - Throws: Serialization error if payload is not valid JSON.
    static func encode(_ payload: [String: Any]) throws -> Data {
        try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
    }

    // MARK: - Decoding

    /// Decodes JSON data to a string dictionary.
    ///
    /// - Parameter data: JSON-encoded payload.
    /// - Returns: Decoded key-value pairs (string values only).
    static func decode(_ data: Data) -> [String: String] {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            Logger.sync.error("Failed to decode offline action payload")
            return [:]
        }

        var result: [String: String] = [:]
        for (key, value) in json {
            result[key] = "\(value)"
        }
        return result
    }

    /// Decodes JSON data to a raw dictionary.
    ///
    /// - Parameter data: JSON-encoded payload.
    /// - Returns: Decoded dictionary, or empty if decoding fails.
    static func decodeRaw(_ data: Data) -> [String: Any] {
        (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    // MARK: - Payload Factories

    /// Creates a payload for content item actions (save, unsave, markRead, delete).
    ///
    /// - Parameter id: The content item's UUID.
    /// - Returns: JSON-encoded payload.
    static func contentItemPayload(id: UUID) throws -> Data {
        try encode(["contentItemId": id.uuidString])
    }

    /// Creates a payload for collection actions (add/remove).
    ///
    /// - Parameters:
    ///   - itemId: The content item's UUID.
    ///   - collectionId: The collection's UUID.
    /// - Returns: JSON-encoded payload.
    static func collectionPayload(itemId: UUID, collectionId: UUID) throws -> Data {
        try encode([
            "contentItemId": itemId.uuidString,
            "collectionId": collectionId.uuidString
        ])
    }

    /// Creates a payload for preference updates.
    ///
    /// - Parameters:
    ///   - key: The preference key.
    ///   - value: The new preference value.
    /// - Returns: JSON-encoded payload.
    static func preferencesPayload(key: String, value: String) throws -> Data {
        try encode([
            "preferenceKey": key,
            "preferenceValue": value
        ])
    }

    /// Creates a payload for share actions.
    ///
    /// - Parameters:
    ///   - itemId: The content item's UUID.
    ///   - destination: The share destination identifier.
    /// - Returns: JSON-encoded payload.
    static func sharePayload(itemId: UUID, destination: String) throws -> Data {
        try encode([
            "contentItemId": itemId.uuidString,
            "shareDestination": destination
        ])
    }

    // MARK: - Value Extraction

    /// Extracts a content item ID from a payload.
    ///
    /// - Parameter data: JSON-encoded payload.
    /// - Returns: The extracted UUID, or `nil` if not found.
    static func extractContentItemId(from data: Data) -> UUID? {
        let decoded = decode(data)
        guard let idString = decoded["contentItemId"] else { return nil }
        return UUID(uuidString: idString)
    }

    /// Extracts a collection ID from a payload.
    ///
    /// - Parameter data: JSON-encoded payload.
    /// - Returns: The extracted UUID, or `nil` if not found.
    static func extractCollectionId(from data: Data) -> UUID? {
        let decoded = decode(data)
        guard let idString = decoded["collectionId"] else { return nil }
        return UUID(uuidString: idString)
    }
}
