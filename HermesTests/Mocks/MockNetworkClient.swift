//
//  MockNetworkClient.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Foundation
@testable import Hermes

// MARK: - Mock Network Client

/// Mock implementation of `NetworkClientProtocol` for unit tests.
///
/// Supports configurable responses, error injection, and call tracking.
/// Thread-safe via actor isolation.
actor MockNetworkClient: NetworkClientProtocol {

    // MARK: - Configuration

    /// The data to return from `request<T>`. Set a closure that returns
    /// the desired `Decodable` value.
    var requestHandler: (@Sendable (Endpoint) async throws -> Any)?

    /// The raw data to return from `requestData`.
    var rawDataHandler: (@Sendable (Endpoint) async throws -> Data)?

    /// The error to throw on any request (overrides handlers).
    var errorToThrow: (any Error)?

    // MARK: - Call Tracking

    /// Number of times `request<T>` was called.
    private(set) var requestCallCount = 0

    /// Number of times `requestData` was called.
    private(set) var requestDataCallCount = 0

    /// The last endpoint passed to any request method.
    private(set) var lastEndpoint: Endpoint?

    // MARK: - Reset

    func reset() {
        requestHandler = nil
        rawDataHandler = nil
        errorToThrow = nil
        requestCallCount = 0
        requestDataCallCount = 0
        lastEndpoint = nil
    }

    // MARK: - NetworkClientProtocol

    nonisolated func request<T: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> T {
        try await withCheckedThrowingContinuation { continuation in
            Task {
                await self.trackRequest(endpoint: endpoint)
                if let error = await self.errorToThrow {
                    continuation.resume(throwing: error)
                    return
                }
                guard let handler = await self.requestHandler else {
                    continuation.resume(throwing: HermesError.networkUnavailable)
                    return
                }
                do {
                    let result = try await handler(endpoint)
                    guard let typed = result as? T else {
                        continuation.resume(throwing: HermesError.apiResponseMalformed(
                            service: "MockNetworkClient"
                        ))
                        return
                    }
                    continuation.resume(returning: typed)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    nonisolated func requestData(_ endpoint: Endpoint) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            Task {
                await self.trackRequestData(endpoint: endpoint)
                if let error = await self.errorToThrow {
                    continuation.resume(throwing: error)
                    return
                }
                guard let handler = await self.rawDataHandler else {
                    continuation.resume(returning: Data())
                    return
                }
                do {
                    let result = try await handler(endpoint)
                    continuation.resume(returning: result)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    nonisolated func stream(_ endpoint: Endpoint) -> AsyncThrowingStream<Data, Error> {
        AsyncThrowingStream { continuation in
            continuation.finish()
        }
    }

    // MARK: - Private

    private func trackRequest(endpoint: Endpoint) {
        requestCallCount += 1
        lastEndpoint = endpoint
    }

    private func trackRequestData(endpoint: Endpoint) {
        requestDataCallCount += 1
        lastEndpoint = endpoint
    }
}
