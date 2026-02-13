//
//  MockAIService.swift
//  HermesTests
//
//  Created for Phase 17: Testing Foundation.
//

import Foundation
@testable import Hermes

// MARK: - Mock AI Service

/// Mock implementation of `AIServiceProtocol` for unit tests.
///
/// Returns configurable text responses, tracks call counts,
/// and supports error injection.
final class MockAIService: AIServiceProtocol, @unchecked Sendable {

    // MARK: - Configuration

    /// The text to return from `complete`.
    var responseText: String = "{\"summary\": \"Mock summary\", \"key_insight\": \"Mock insight\"}"

    /// The model name to include in the response.
    var responseModel: String = "mock-model"

    /// The error to throw (overrides responseText).
    var errorToThrow: (any Error)?

    // MARK: - Call Tracking

    /// Number of times `complete` was called.
    private(set) var completeCallCount = 0

    /// The last prompt passed to `complete`.
    private(set) var lastPrompt: AIPrompt?

    // MARK: - Reset

    func reset() {
        responseText = "{\"summary\": \"Mock summary\", \"key_insight\": \"Mock insight\"}"
        responseModel = "mock-model"
        errorToThrow = nil
        completeCallCount = 0
        lastPrompt = nil
    }

    // MARK: - AIServiceProtocol

    func complete(prompt: AIPrompt) async throws -> AIResponse {
        completeCallCount += 1
        lastPrompt = prompt

        if let error = errorToThrow {
            throw error
        }

        return AIResponse(
            text: responseText,
            usage: TokenUsage(inputTokens: 100, outputTokens: 50),
            model: responseModel,
            stopReason: .endTurn
        )
    }

    func stream(prompt: AIPrompt) -> AsyncThrowingStream<StreamChunk, Error> {
        AsyncThrowingStream { continuation in
            continuation.yield(StreamChunk(
                text: responseText,
                usage: TokenUsage(inputTokens: 100, outputTokens: 50),
                isComplete: true
            ))
            continuation.finish()
        }
    }
}
