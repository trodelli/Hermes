//
//  ClaudeProvider.swift
//  Hermes
//
//  Created for Phase 21: Multi-Provider AI Foundation.
//
//  Thin wrapper around the existing `ClaudeService` actor,
//  conforming it to the `AIProvider` protocol without modifying
//  any `ClaudeService` internals. All calls delegate directly
//  to `ClaudeService.shared`.
//
//  - SeeAlso: `ClaudeService` for the underlying implementation
//  - SeeAlso: `AIProvider` for the abstract interface

import Foundation
import os.log

// MARK: - Claude Provider

/// Wraps `ClaudeService` as an `AIProvider` for the provider registry.
///
/// This is a zero-overhead adapter — it delegates every call to the
/// existing, battle-tested `ClaudeService` actor. No behavior changes,
/// no additional processing, no risk to existing AI features.
actor ClaudeProvider: AIProvider {

    // MARK: - Identity

    nonisolated let id: AIProviderID = .claude
    nonisolated let displayName: String = "Claude (Anthropic)"

    // MARK: - Dependencies

    private let service: ClaudeService
    private let keychainService: KeychainService

    // MARK: - Initialization

    init(
        service: ClaudeService = .shared,
        keychainService: KeychainService = .shared
    ) {
        self.service = service
        self.keychainService = keychainService
    }

    // MARK: - Configuration Check

    var isConfigured: Bool {
        get async {
            await keychainService.hasAPIKey(for: .claude)
        }
    }

    // MARK: - AIProvider

    func complete(prompt: AIPrompt) async throws -> AIResponse {
        try await service.complete(prompt: prompt)
    }

    func stream(prompt: AIPrompt) async -> AsyncThrowingStream<StreamChunk, Error> {
        await service.stream(prompt: prompt)
    }
}
