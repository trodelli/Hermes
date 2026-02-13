//
//  IntelligenceLoopViewModel.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import Observation
import os.log

// MARK: - Explainer Entry

/// A single level in the intelligence loop exploration stack.
///
/// Each entry captures the term that was tapped, the AI-generated
/// explanation, and the nesting level (0 = first tap, max 2).
struct ExplainerEntry: Identifiable, Sendable {
    let id = UUID()
    let term: LearnMoreTerm
    let result: ExplainerResult
    let level: Int
}

// MARK: - Intelligence Loop View Model

/// Orchestrates the "Learn More" intelligence loop — the signature
/// Hermes interaction for exploring terms in enriched content.
///
/// When a user taps a highlighted term, this view model:
/// 1. Fires the "Hermes tap" haptic
/// 2. Calls the AI service for a contextual explanation
/// 3. Displays the result in an `IntelligenceLoopCard`
/// 4. Allows nested exploration of related terms (up to 3 levels)
///
/// The exploration state is managed as a stack, enabling back
/// navigation through previously explored terms.
///
/// - SeeAlso: `IntelligenceLoopCard` for the presentation view
/// - SeeAlso: `ExplainerPrompt` for the AI prompt template
/// - SeeAlso: UI/UX Design Document §16.2 — Hermes Tap
@Observable
@MainActor
final class IntelligenceLoopViewModel {

    // MARK: - Constants

    /// Maximum nesting depth for the intelligence loop.
    private static let maxDepth = 3

    // MARK: - State

    /// Stack of explainer entries — each level of exploration.
    /// `internal(set)` so `@testable import` can inject state in tests.
    var explainerStack: [ExplainerEntry] = []

    /// Whether an AI request is currently in progress.
    var isLoading = false

    /// Error message if the last request failed.
    var errorMessage: String?

    // MARK: - Task Lifecycle

    /// In-flight exploration task.
    ///
    /// Cancelled when a new exploration starts or the loop is dismissed,
    /// preventing orphaned Claude API calls from consuming tokens.
    private var explorationTask: Task<Void, Never>?

    // MARK: - Computed

    /// Whether the intelligence loop is currently active.
    var isActive: Bool {
        !explainerStack.isEmpty
    }

    /// The current nesting level (0-indexed).
    var currentLevel: Int {
        explainerStack.count
    }

    /// The topmost explainer entry being displayed.
    var currentEntry: ExplainerEntry? {
        explainerStack.last
    }

    /// Whether the user can explore another level deeper.
    var canGoDeeper: Bool {
        currentLevel < Self.maxDepth
    }

    // MARK: - Actions

    /// Explores a term by generating an AI explanation.
    ///
    /// Fires the Hermes Tap haptic, calls the Claude API via
    /// `PromptManager` and `ClaudeService`, and pushes the
    /// result onto the exploration stack.
    ///
    /// - Parameters:
    ///   - term: The term to explain.
    ///   - articleContext: The surrounding article text for context.
    func exploreTerm(
        _ term: LearnMoreTerm,
        articleContext: String
    ) async {
        guard canGoDeeper else { return }

        // Cancel any previous exploration in flight
        explorationTask?.cancel()

        HermesDesign.Haptic.hermesTap()
        isLoading = true
        errorMessage = nil

        let task = Task<Void, Never> { @MainActor [weak self] in
            guard let self else { return }

            do {
                let prompt = PromptManager.shared.buildPrompt(
                    template: .explainer(
                        term: term.term,
                        articleContext: articleContext,
                        termContext: term.context
                    )
                )

                let response = try await ClaudeService.shared.complete(prompt: prompt)

                // Bail out if the user dismissed while we were waiting
                guard !Task.isCancelled else {
                    Logger.ai.info("Intelligence loop: exploration of '\(term.term)' cancelled")
                    return
                }

                // Parse JSON from response
                let result = try self.parseExplainerResult(from: response.text)

                let entry = ExplainerEntry(
                    term: term,
                    result: result,
                    level: self.currentLevel
                )
                self.explainerStack.append(entry)

                Logger.ai.info(
                    "Intelligence loop: explored '\(term.term)' at level \(self.currentLevel)"
                )
            } catch {
                guard !Task.isCancelled else { return }
                Logger.ai.error(
                    "Intelligence loop: failed to explain '\(term.term)': \(error.localizedDescription)"
                )
                self.errorMessage = "Couldn't generate explanation. Tap to try again."
                HermesDesign.Haptic.error()
            }

            self.isLoading = false
        }

        explorationTask = task
        await task.value
        explorationTask = nil
    }

    /// Explores a related term from the current explainer (nested loop).
    ///
    /// Creates a synthetic `LearnMoreTerm` from the related term string
    /// and uses the current explainer's context for article context.
    ///
    /// - Parameter relatedTerm: The term name from the `relatedTerms` array.
    func exploreRelatedTerm(_ relatedTerm: String) async {
        guard let current = currentEntry else { return }

        let syntheticTerm = LearnMoreTerm(
            term: relatedTerm,
            definition: "",
            context: current.result.explanation
        )

        await exploreTerm(
            syntheticTerm,
            articleContext: current.result.explanation
        )
    }

    /// Navigates back one level in the exploration stack.
    func goBack() {
        guard !explainerStack.isEmpty else { return }
        explainerStack.removeLast()
        HermesDesign.Haptic.light()
    }

    /// Dismisses the entire intelligence loop.
    func dismiss() {
        explorationTask?.cancel()
        explorationTask = nil
        explainerStack.removeAll()
        errorMessage = nil
        isLoading = false
    }

    // MARK: - Parsing

    /// Parses an `ExplainerResult` from the AI response text.
    ///
    /// The response may contain markdown code fences around the JSON,
    /// which are stripped before parsing.
    private func parseExplainerResult(from text: String) throws -> ExplainerResult {
        let jsonText = extractJSON(from: text)

        guard let data = jsonText.data(using: .utf8) else {
            throw HermesError.explainerFailed(reason: "Failed to convert explainer response to data")
        }

        return try JSONDecoder().decode(ExplainerResult.self, from: data)
    }

    /// Extracts JSON content from a response that may be wrapped in
    /// Markdown code fences (e.g., ```json ... ``` or ``` ... ```).
    ///
    /// Falls back to the raw trimmed text if no fences are detected.
    private func extractJSON(from text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)

        // Match ```json or ``` (with optional language tag), capture content between fences
        if let regex = try? NSRegularExpression(pattern: "```(?:json|JSON)?\\s*\n([\\s\\S]*?)\n\\s*```", options: []),
           let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
           let contentRange = Range(match.range(at: 1), in: trimmed) {
            return String(trimmed[contentRange]).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        return trimmed
    }
}
