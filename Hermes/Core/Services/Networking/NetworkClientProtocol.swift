//
//  NetworkClientProtocol.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation

// MARK: - HTTP Method

/// HTTP request methods used by the networking layer.
enum HTTPMethod: String, Sendable {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}

// MARK: - Network Client Protocol

/// Protocol defining the networking contract for Hermes.
///
/// All HTTP communication flows through this interface,
/// enabling dependency injection and mocking for tests.
/// The concrete implementation (`NetworkClient`) handles
/// retry logic, rate limiting, and error mapping.
///
/// - SeeAlso: `NetworkClient` for the production implementation
/// - SeeAlso: Technical Architecture Document §6.1
protocol NetworkClientProtocol: Sendable {

    /// Performs a request and decodes the response into the specified type.
    ///
    /// - Parameter endpoint: The endpoint configuration.
    /// - Returns: The decoded response.
    /// - Throws: `HermesError` on network or decoding failure.
    func request<T: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> T

    /// Performs a request and returns the raw response data.
    ///
    /// Use for responses that need custom parsing (e.g., XML from arXiv).
    ///
    /// - Parameter endpoint: The endpoint configuration.
    /// - Returns: The raw response data.
    /// - Throws: `HermesError` on network failure.
    func requestData(_ endpoint: Endpoint) async throws -> Data

    /// Opens a streaming connection and returns chunks as they arrive.
    ///
    /// Used for Claude API streaming responses.
    ///
    /// - Parameter endpoint: The endpoint configuration.
    /// - Returns: An async stream of data chunks.
    func stream(_ endpoint: Endpoint) -> AsyncThrowingStream<Data, Error>
}
