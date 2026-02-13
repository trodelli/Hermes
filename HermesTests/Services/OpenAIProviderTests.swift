//
//  OpenAIProviderTests.swift
//  HermesTests
//
//  Created for Phase 21: Multi-Provider AI Foundation.
//

import XCTest
@testable import Hermes

@MainActor
final class OpenAIProviderTests: XCTestCase {

    // MARK: - Identity

    func testProviderIdentity() {
        let provider = OpenAIProvider()
        XCTAssertEqual(provider.id, .openAI)
        XCTAssertEqual(provider.displayName, "OpenAI")
    }

    // MARK: - SSE Parsing

    func testParseSSELinesWithTextDelta() {
        let sseData = """
        data: {"id":"chatcmpl-abc","choices":[{"index":0,"delta":{"content":"Hello"},"finish_reason":null}]}
        """

        let chunks = OpenAIProvider.parseSSELines(sseData)

        XCTAssertEqual(chunks.count, 1)
        XCTAssertEqual(chunks.first?.choices?.first?.delta?.content, "Hello")
        XCTAssertNil(chunks.first?.choices?.first?.finishReason)
    }

    func testParseSSELinesWithFinishReason() {
        let sseData = """
        data: {"id":"chatcmpl-abc","choices":[{"index":0,"delta":{},"finish_reason":"stop"}]}
        """

        let chunks = OpenAIProvider.parseSSELines(sseData)

        XCTAssertEqual(chunks.count, 1)
        XCTAssertEqual(chunks.first?.choices?.first?.finishReason, "stop")
    }

    func testParseSSELinesSkipsDone() {
        let sseData = """
        data: {"id":"chatcmpl-abc","choices":[{"index":0,"delta":{"content":"Hi"},"finish_reason":null}]}
        data: [DONE]
        """

        let chunks = OpenAIProvider.parseSSELines(sseData)

        XCTAssertEqual(chunks.count, 1)
    }

    func testParseSSELinesWithMultipleChunks() {
        let sseData = """
        data: {"id":"chatcmpl-abc","choices":[{"index":0,"delta":{"content":"Hello"},"finish_reason":null}]}
        data: {"id":"chatcmpl-abc","choices":[{"index":0,"delta":{"content":" world"},"finish_reason":null}]}
        """

        let chunks = OpenAIProvider.parseSSELines(sseData)

        XCTAssertEqual(chunks.count, 2)
        XCTAssertEqual(chunks[0].choices?.first?.delta?.content, "Hello")
        XCTAssertEqual(chunks[1].choices?.first?.delta?.content, " world")
    }

    func testParseSSELinesIgnoresNonDataLines() {
        let sseData = """
        event: message
        id: msg-123
        data: {"id":"chatcmpl-abc","choices":[{"index":0,"delta":{"content":"Test"},"finish_reason":null}]}
        : comment line
        """

        let chunks = OpenAIProvider.parseSSELines(sseData)

        XCTAssertEqual(chunks.count, 1)
    }

    func testParseSSELinesHandlesMalformedJSON() {
        let sseData = """
        data: {invalid json here}
        data: {"id":"chatcmpl-abc","choices":[{"index":0,"delta":{"content":"OK"},"finish_reason":null}]}
        """

        let chunks = OpenAIProvider.parseSSELines(sseData)

        // Should skip malformed line and parse the valid one
        XCTAssertEqual(chunks.count, 1)
        XCTAssertEqual(chunks.first?.choices?.first?.delta?.content, "OK")
    }

    // MARK: - Response Decoding

    func testOpenAIResponseDecoding() throws {
        let json = """
        {
            "id": "chatcmpl-abc123",
            "object": "chat.completion",
            "model": "gpt-4o-2024-08-06",
            "choices": [{
                "index": 0,
                "message": {
                    "role": "assistant",
                    "content": "Hello! How can I help you today?"
                },
                "finish_reason": "stop"
            }],
            "usage": {
                "prompt_tokens": 10,
                "completion_tokens": 8,
                "total_tokens": 18
            }
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(OpenAIResponse.self, from: json)

        XCTAssertEqual(response.id, "chatcmpl-abc123")
        XCTAssertEqual(response.model, "gpt-4o-2024-08-06")
        XCTAssertEqual(response.choices.count, 1)
        XCTAssertEqual(response.choices.first?.message.content, "Hello! How can I help you today?")
        XCTAssertEqual(response.choices.first?.finishReason, "stop")
        XCTAssertEqual(response.usage?.promptTokens, 10)
        XCTAssertEqual(response.usage?.completionTokens, 8)
        XCTAssertEqual(response.usage?.totalTokens, 18)
    }

    func testOpenAIResponseDecodingWithoutUsage() throws {
        let json = """
        {
            "id": "chatcmpl-abc123",
            "object": "chat.completion",
            "model": "gpt-4o",
            "choices": [{
                "index": 0,
                "message": {
                    "role": "assistant",
                    "content": "Test"
                },
                "finish_reason": "stop"
            }]
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(OpenAIResponse.self, from: json)

        XCTAssertNil(response.usage)
    }

    // MARK: - AIProviderID Mapping

    func testOpenAIProviderIDProperties() {
        let id = AIProviderID.openAI

        XCTAssertEqual(id.displayName, "OpenAI")
        XCTAssertEqual(id.defaultModel, "gpt-4o")
        XCTAssertEqual(id.keychainIdentifier, .openAI)
        XCTAssertFalse(id.subtitle.isEmpty)
        XCTAssertFalse(id.iconName.isEmpty)
    }

    // MARK: - Stream Chunk Decoding

    func testStreamChunkDecoding() throws {
        let json = """
        {
            "id": "chatcmpl-abc",
            "choices": [{
                "index": 0,
                "delta": {
                    "content": "Hello"
                },
                "finish_reason": null
            }]
        }
        """.data(using: .utf8)!

        let chunk = try JSONDecoder().decode(OpenAIStreamChunk.self, from: json)

        XCTAssertEqual(chunk.id, "chatcmpl-abc")
        XCTAssertEqual(chunk.choices?.first?.delta?.content, "Hello")
        XCTAssertNil(chunk.choices?.first?.finishReason)
    }
}
