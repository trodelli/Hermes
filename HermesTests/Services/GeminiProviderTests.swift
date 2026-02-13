//
//  GeminiProviderTests.swift
//  HermesTests
//
//  Created for Phase 21: Multi-Provider AI Foundation.
//

import XCTest
@testable import Hermes

@MainActor
final class GeminiProviderTests: XCTestCase {

    // MARK: - Identity

    func testProviderIdentity() {
        let provider = GeminiProvider()
        XCTAssertEqual(provider.id, .gemini)
        XCTAssertEqual(provider.displayName, "Gemini (Google)")
    }

    // MARK: - Response Decoding

    func testGeminiResponseDecoding() throws {
        let json = """
        {
            "candidates": [{
                "content": {
                    "parts": [{"text": "Hello! How can I help you today?"}],
                    "role": "model"
                },
                "finishReason": "STOP",
                "index": 0
            }],
            "usageMetadata": {
                "promptTokenCount": 10,
                "candidatesTokenCount": 8,
                "totalTokenCount": 18
            }
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(GeminiResponse.self, from: json)

        XCTAssertEqual(response.candidates?.count, 1)
        XCTAssertEqual(response.candidates?.first?.content?.parts?.first?.text, "Hello! How can I help you today?")
        XCTAssertEqual(response.candidates?.first?.finishReason, "STOP")
        XCTAssertEqual(response.usageMetadata?.promptTokenCount, 10)
        XCTAssertEqual(response.usageMetadata?.candidatesTokenCount, 8)
        XCTAssertEqual(response.usageMetadata?.totalTokenCount, 18)
    }

    func testGeminiResponseDecodingWithoutUsage() throws {
        let json = """
        {
            "candidates": [{
                "content": {
                    "parts": [{"text": "Test"}],
                    "role": "model"
                },
                "finishReason": "STOP"
            }]
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(GeminiResponse.self, from: json)

        XCTAssertNil(response.usageMetadata)
        XCTAssertEqual(response.candidates?.first?.content?.parts?.first?.text, "Test")
    }

    func testGeminiResponseDecodingEmptyCandidates() throws {
        let json = """
        {
            "candidates": []
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(GeminiResponse.self, from: json)

        XCTAssertEqual(response.candidates?.count, 0)
    }

    // MARK: - Stream Chunk Parsing

    func testParseStreamChunksSingleObject() {
        let jsonString = """
        {"candidates":[{"content":{"parts":[{"text":"Hello"}],"role":"model"},"index":0}]}
        """

        let chunks = GeminiProvider.parseStreamChunks(jsonString)

        XCTAssertEqual(chunks.count, 1)
        XCTAssertEqual(chunks.first?.candidates?.first?.content?.parts?.first?.text, "Hello")
    }

    func testParseStreamChunksWithArrayBrackets() {
        let jsonString = """
        [{"candidates":[{"content":{"parts":[{"text":"Hi"}],"role":"model"},"index":0}]}
        """

        let chunks = GeminiProvider.parseStreamChunks(jsonString)

        XCTAssertEqual(chunks.count, 1)
        XCTAssertEqual(chunks.first?.candidates?.first?.content?.parts?.first?.text, "Hi")
    }

    func testParseStreamChunksHandlesEmptyInput() {
        let chunks = GeminiProvider.parseStreamChunks("")
        XCTAssertTrue(chunks.isEmpty)
    }

    func testParseStreamChunksHandlesMalformedJSON() {
        let chunks = GeminiProvider.parseStreamChunks("{invalid}")
        XCTAssertTrue(chunks.isEmpty)
    }

    // MARK: - AIProviderID Mapping

    func testGeminiProviderIDProperties() {
        let id = AIProviderID.gemini

        XCTAssertEqual(id.displayName, "Gemini")
        XCTAssertEqual(id.defaultModel, "gemini-2.0-flash")
        XCTAssertEqual(id.keychainIdentifier, .gemini)
        XCTAssertFalse(id.subtitle.isEmpty)
        XCTAssertFalse(id.iconName.isEmpty)
    }

    // MARK: - Content Decoding

    func testGeminiContentDecodingMultipleParts() throws {
        let json = """
        {
            "parts": [
                {"text": "First part."},
                {"text": " Second part."}
            ],
            "role": "model"
        }
        """.data(using: .utf8)!

        let content = try JSONDecoder().decode(GeminiContent.self, from: json)

        XCTAssertEqual(content.parts?.count, 2)
        XCTAssertEqual(content.parts?[0].text, "First part.")
        XCTAssertEqual(content.parts?[1].text, " Second part.")
        XCTAssertEqual(content.role, "model")
    }

    // MARK: - Usage Metadata

    func testGeminiUsageMetadataDecoding() throws {
        let json = """
        {
            "promptTokenCount": 42,
            "candidatesTokenCount": 128,
            "totalTokenCount": 170
        }
        """.data(using: .utf8)!

        let usage = try JSONDecoder().decode(GeminiUsageMetadata.self, from: json)

        XCTAssertEqual(usage.promptTokenCount, 42)
        XCTAssertEqual(usage.candidatesTokenCount, 128)
        XCTAssertEqual(usage.totalTokenCount, 170)
    }

    // MARK: - Provider Cost Record

    func testProviderCostRecordTracking() {
        var record = ProviderCostRecord(providerID: .gemini)

        XCTAssertEqual(record.requestCount, 0)
        XCTAssertEqual(record.estimatedCostUSD, 0.0)

        record.record(usage: TokenUsage(inputTokens: 1000, outputTokens: 500))

        XCTAssertEqual(record.requestCount, 1)
        XCTAssertEqual(record.totalInputTokens, 1000)
        XCTAssertEqual(record.totalOutputTokens, 500)
        XCTAssertGreaterThan(record.estimatedCostUSD, 0.0)
    }

    func testProviderCostRecordAccumulates() {
        var record = ProviderCostRecord(providerID: .openAI)

        record.record(usage: TokenUsage(inputTokens: 100, outputTokens: 50))
        record.record(usage: TokenUsage(inputTokens: 200, outputTokens: 100))

        XCTAssertEqual(record.requestCount, 2)
        XCTAssertEqual(record.totalInputTokens, 300)
        XCTAssertEqual(record.totalOutputTokens, 150)
    }
}
