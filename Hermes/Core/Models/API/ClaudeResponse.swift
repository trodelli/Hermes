//
//  ClaudeResponse.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 09/02/2026 — Fixed Decodable conformance to work with both:
//  1. NetworkClient's .convertFromSnakeCase key decoding strategy
//  2. Swift 6 strict concurrency (explicit nonisolated init(from:))
//
//  The key insight: When using .convertFromSnakeCase, the decoder FIRST converts
//  JSON keys (e.g., "stop_reason") to camelCase ("stopReason"), THEN matches
//  against CodingKeys. So CodingKeys must use camelCase values, NOT snake_case.
//
//  Purpose: Claude API request/response DTOs with isolation-safe Codable.
//

import Foundation

// MARK: - Claude Request

/// Request body sent to the Claude Messages API.
///
/// Conforms to the Anthropic Messages API specification:
/// `POST https://api.anthropic.com/v1/messages`
///
/// Note: This type uses explicit CodingKeys for ENCODING because we need
/// to produce snake_case keys for the API. The encoder does NOT use
/// .convertToSnakeCase, so we must specify the mappings explicitly.
///
/// - SeeAlso: `ClaudeService` for request construction
struct ClaudeRequest: Sendable {

    // MARK: CodingKeys

    enum CodingKeys: String, CodingKey {
        case model
        case maxTokens = "max_tokens"
        case system
        case messages
        case stream
        case temperature
    }

    /// The model to use (e.g., "claude-sonnet-4-20250514").
    let model: String

    /// Maximum number of tokens to generate.
    let maxTokens: Int

    /// Optional system prompt for instructing Claude's behavior.
    let system: String?

    /// Conversation messages (typically a single user message).
    let messages: [ClaudeMessage]

    /// Whether to stream the response via SSE.
    let stream: Bool

    /// Optional temperature (0.0–1.0). Lower = more deterministic.
    let temperature: Double?

    // MARK: Initialization

    nonisolated init(
        model: String = "claude-sonnet-4-20250514",
        maxTokens: Int = 4096,
        system: String? = nil,
        messages: [ClaudeMessage],
        stream: Bool = false,
        temperature: Double? = nil
    ) {
        self.model = model
        self.maxTokens = maxTokens
        self.system = system
        self.messages = messages
        self.stream = stream
        self.temperature = temperature
    }
}

// MARK: - ClaudeRequest Encodable

extension ClaudeRequest: Encodable {
    nonisolated func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(model, forKey: .model)
        try container.encode(maxTokens, forKey: .maxTokens)
        try container.encodeIfPresent(system, forKey: .system)
        try container.encode(messages, forKey: .messages)
        try container.encode(stream, forKey: .stream)
        try container.encodeIfPresent(temperature, forKey: .temperature)
    }
}

// MARK: - Claude Message

/// A single message in the Claude conversation.
struct ClaudeMessage: Sendable {
    let role: ClaudeRole
    let content: String

    enum ClaudeRole: String, Codable, Sendable {
        case user
        case assistant
    }

    private enum CodingKeys: String, CodingKey {
        case role, content
    }

    nonisolated init(role: ClaudeRole, content: String) {
        self.role = role
        self.content = content
    }
}

extension ClaudeMessage: Encodable {
    nonisolated func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(role, forKey: .role)
        try container.encode(content, forKey: .content)
    }
}

extension ClaudeMessage: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        role = try container.decode(ClaudeRole.self, forKey: .role)
        content = try container.decode(String.self, forKey: .content)
    }
}

// MARK: - Claude Response (Non-Streaming)

/// Top-level response from the Claude Messages API.
///
/// Returned for non-streaming requests. Contains the generated
/// content blocks, token usage, and stop reason.
///
/// IMPORTANT: NetworkClient uses `.convertFromSnakeCase` key decoding strategy.
/// This converts JSON keys BEFORE matching CodingKeys:
///   - "stop_reason" in JSON becomes "stopReason" for CodingKeys matching
///   - Therefore CodingKeys must use camelCase (stopReason), NOT snake_case
struct ClaudeResponse: Sendable {

    /// Unique message ID (e.g., "msg_01XFDUDYJgAACzvnptvVoYEL").
    let id: String

    /// Always "message".
    let type: String

    /// Always "assistant" for responses.
    let role: String

    /// Array of content blocks (typically one text block).
    let content: [ClaudeContentBlock]

    /// The model that generated the response.
    let model: String

    /// Why the model stopped generating.
    let stopReason: StopReason?

    /// Token usage for this request/response pair.
    let usage: ClaudeUsage

    // CodingKeys use camelCase because .convertFromSnakeCase already
    // converts "stop_reason" to "stopReason" before matching
    private enum CodingKeys: String, CodingKey {
        case id, type, role, content, model, stopReason, usage
    }
}

extension ClaudeResponse: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        type = try container.decode(String.self, forKey: .type)
        role = try container.decode(String.self, forKey: .role)
        content = try container.decode([ClaudeContentBlock].self, forKey: .content)
        model = try container.decode(String.self, forKey: .model)
        stopReason = try container.decodeIfPresent(StopReason.self, forKey: .stopReason)
        usage = try container.decode(ClaudeUsage.self, forKey: .usage)
    }
}

// MARK: - Content Block

/// A single content block in a Claude response.
struct ClaudeContentBlock: Sendable {

    /// Block type — currently always "text".
    let type: String

    /// The generated text content.
    let text: String

    private enum CodingKeys: String, CodingKey {
        case type, text
    }
}

extension ClaudeContentBlock: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(String.self, forKey: .type)
        text = try container.decode(String.self, forKey: .text)
    }
}

// MARK: - Stop Reason

/// Why Claude stopped generating tokens.
enum StopReason: String, Sendable, Decodable {
    /// Natural end of response.
    case endTurn = "end_turn"
    /// Hit the max_tokens limit.
    case maxTokens = "max_tokens"
    /// Stopped at a stop sequence.
    case stopSequence = "stop_sequence"
    /// Tool use requested.
    case toolUse = "tool_use"
}

// MARK: - Token Usage

/// Token usage statistics for a Claude API call.
struct ClaudeUsage: Sendable {
    /// Number of tokens in the input (system + messages).
    let inputTokens: Int
    
    /// Number of tokens generated in the output.
    let outputTokens: Int

    /// Total tokens consumed (input + output).
    var totalTokens: Int {
        inputTokens + outputTokens
    }

    // CodingKeys use camelCase because .convertFromSnakeCase already
    // converts "input_tokens" to "inputTokens" before matching
    private enum CodingKeys: String, CodingKey {
        case inputTokens, outputTokens
    }
}

extension ClaudeUsage: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        inputTokens = try container.decode(Int.self, forKey: .inputTokens)
        outputTokens = try container.decode(Int.self, forKey: .outputTokens)
    }
}

// MARK: - Streaming Event Types

/// Server-Sent Event (SSE) types from the Claude streaming API.
///
/// Claude streams responses as a sequence of typed events:
/// 1. `message_start` — contains the initial `ClaudeResponse` skeleton
/// 2. `content_block_start` — signals start of a content block
/// 3. `content_block_delta` — incremental text chunks
/// 4. `content_block_stop` — signals end of a content block
/// 5. `message_delta` — final usage stats and stop reason
/// 6. `message_stop` — stream complete
enum ClaudeStreamEventType: String, Sendable, Decodable {
    case messageStart = "message_start"
    case contentBlockStart = "content_block_start"
    case contentBlockDelta = "content_block_delta"
    case contentBlockStop = "content_block_stop"
    case messageDelta = "message_delta"
    case messageStop = "message_stop"
    case ping
    case error
}

/// A streaming event from the Claude API.
struct ClaudeStreamEvent: Sendable {
    let type: ClaudeStreamEventType
    let message: ClaudeResponse?
    let delta: ClaudeStreamDelta?
    let usage: ClaudeUsage?
    let index: Int?

    private enum CodingKeys: String, CodingKey {
        case type, message, delta, usage, index
    }
}

extension ClaudeStreamEvent: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(ClaudeStreamEventType.self, forKey: .type)
        message = try container.decodeIfPresent(ClaudeResponse.self, forKey: .message)
        delta = try container.decodeIfPresent(ClaudeStreamDelta.self, forKey: .delta)
        usage = try container.decodeIfPresent(ClaudeUsage.self, forKey: .usage)
        index = try container.decodeIfPresent(Int.self, forKey: .index)
    }
}

/// Delta content within a streaming event.
struct ClaudeStreamDelta: Sendable {
    /// Incremental text chunk (for `content_block_delta`).
    let type: String?
    /// The text fragment.
    let text: String?
    /// Stop reason (for `message_delta`).
    let stopReason: StopReason?

    // CodingKeys use camelCase because .convertFromSnakeCase already
    // converts "stop_reason" to "stopReason" before matching
    private enum CodingKeys: String, CodingKey {
        case type, text, stopReason
    }
}

extension ClaudeStreamDelta: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decodeIfPresent(String.self, forKey: .type)
        text = try container.decodeIfPresent(String.self, forKey: .text)
        stopReason = try container.decodeIfPresent(StopReason.self, forKey: .stopReason)
    }
}

// MARK: - Claude API Error Response

/// Error response returned by the Claude API.
///
/// Example:
/// ```json
/// {
///   "type": "error",
///   "error": {
///     "type": "authentication_error",
///     "message": "invalid x-api-key"
///   }
/// }
/// ```
struct ClaudeErrorResponse: Sendable {
    let type: String
    let error: ClaudeErrorDetail

    private enum CodingKeys: String, CodingKey {
        case type, error
    }
}

extension ClaudeErrorResponse: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(String.self, forKey: .type)
        error = try container.decode(ClaudeErrorDetail.self, forKey: .error)
    }
}

/// Detail within a Claude error response.
struct ClaudeErrorDetail: Sendable {
    /// Error classification type.
    let type: ClaudeErrorType
    /// Human-readable error message.
    let message: String

    private enum CodingKeys: String, CodingKey {
        case type, message
    }
}

extension ClaudeErrorDetail: Decodable {
    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        type = try container.decode(ClaudeErrorType.self, forKey: .type)
        message = try container.decode(String.self, forKey: .message)
    }
}

/// Claude error classification types.
///
/// Maps directly to `HermesError` cases for consistent
/// error handling throughout the application.
enum ClaudeErrorType: String, Sendable, Decodable {
    /// Invalid or missing API key.
    case authenticationError = "authentication_error"
    /// Malformed request.
    case invalidRequestError = "invalid_request_error"
    /// Insufficient permissions.
    case permissionError = "permission_error"
    /// Resource not found.
    case notFoundError = "not_found_error"
    /// Rate limit exceeded.
    case rateLimitError = "rate_limit_error"
    /// Internal server error.
    case apiError = "api_error"
    /// Service temporarily overloaded.
    case overloadedError = "overloaded_error"
}
