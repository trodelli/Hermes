//
//  ContentEnricher.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import SwiftData
import os.log

// MARK: - Content Enricher

/// On-demand AI enrichment engine using Claude for executive-grade
/// content analysis.
///
/// Generates structured `EnrichmentData` (summary, insights,
/// takeaways, actions, learn-more terms) for a `ContentItem`
/// via the existing `ClaudeService` and `PromptManager`.
///
/// **Features:**
/// - Depth-responsive enrichment (brief/standard/deep)
/// - Enrichment caching via SwiftData relationship
/// - Concurrent enrichment queue with bounded parallelism
/// - JSON response parsing with graceful fallback
///
/// ```
/// ┌────────────────────────────────────────────────────┐
/// │                CONTENT ENRICHER                     │
/// │                                                    │
/// │  check cache ──→ build prompt ──→ call Claude      │
/// │                                  ──→ parse JSON    │
/// │                                  ──→ attach to     │
/// │                                      ContentItem   │
/// └────────────────────────────────────────────────────┘
/// ```
///
/// - SeeAlso: `EnrichmentData` for the output model
/// - SeeAlso: `PromptManager` for prompt construction
/// - SeeAlso: `ClaudeService` for AI API interaction
@MainActor
final class ContentEnricher {

    // MARK: - Shared Instance

    static let shared = ContentEnricher()

    // MARK: - Dependencies

    private let aiService: any AIServiceProtocol
    private let promptManager: PromptManager
    private let depthAdjuster = DepthAdjuster()

    // MARK: - Queue Management

    /// Currently running enrichment task count.
    private var activeEnrichments = 0

    /// Maximum concurrent enrichments.
    private let maxConcurrent = AppConstants.Pipeline.maxEnrichmentQueueSize

    // MARK: - Initialization

    private init() {
        self.aiService = ClaudeService.shared
        self.promptManager = PromptManager.shared
    }

    // MARK: - Public API

    /// Enriches a content item with AI-generated analysis.
    ///
    /// Checks the enrichment cache first — if enrichment exists
    /// at the requested depth or deeper AND is less than 24 hours old,
    /// returns the cached version. Otherwise, generates new enrichment via Claude.
    ///
    /// - Parameters:
    ///   - item: The content item to enrich.
    ///   - persona: The user's persona for context injection.
    ///   - depth: The desired enrichment depth.
    ///   - modelContext: The SwiftData context for persistence.
    /// - Returns: The generated or cached `EnrichmentData`.
    /// - Throws: `HermesError.enrichmentFailed` on generation failure.

    /// Content types that support AI enrichment.
    ///
    /// Podcast and video content are excluded from V1 enrichment
    /// because their primary content is audio/visual, not textual.
    /// AI analysis requires extractable text to produce meaningful
    /// summaries, insights, and takeaways.
    private static let enrichableContentTypes: Set<ContentType> = [
        .news, .analysis, .research, .tech, .regulatory, .earnings, .maActivity, .commentary
    ]

    @discardableResult
    func enrich(
        item: ContentItem,
        persona: UserPersona?,
        depth: DepthLevel = .standard,
        modelContext: ModelContext
    ) async throws -> EnrichmentData {
        // Gate: skip non-textual content types (e.g., podcasts)
        guard Self.enrichableContentTypes.contains(item.contentType) else {
            os.Logger.content.info("Enrichment skipped for non-textual content: \(item.title) (type: \(item.contentTypeRaw))")
            throw HermesError.enrichmentFailed(
                reason: "AI analysis is not available for \(item.contentType.displayName) content."
            )
        }

        // Check cache — return existing enrichment if depth is sufficient and fresh
        if let cached = item.enrichment {
            if depthSufficient(cached: cached.depthLevel, requested: depth) {
                // Validate cache TTL (24 hours)
                let cacheAge = Date.now.timeIntervalSince(cached.generatedAt)
                let cacheTTL = TimeInterval(AppConstants.Cache.enrichmentRetentionDays * 86400)

                if cacheAge < cacheTTL {
                    os.Logger.content.debug("Enrichment cache hit for: \(item.title) (age: \(Int(cacheAge))s)")
                    return cached
                } else {
                    os.Logger.content.debug("Enrichment cache expired for: \(item.title) (age: \(Int(cacheAge))s)")
                }
            }
            os.Logger.content.debug("Enrichment cache insufficient (had \(cached.depthLevelRaw), need \(depth.rawValue))")
        }

        // Queue gate — prevent too many concurrent enrichments
        guard activeEnrichments < maxConcurrent else {
            os.Logger.content.warning("Enrichment queue full (\(self.activeEnrichments)/\(self.maxConcurrent))")
            throw HermesError.enrichmentFailed(reason: "Enrichment queue is full. Try again shortly.")
        }

        activeEnrichments += 1
        defer { activeEnrichments -= 1 }

        os.Logger.content.info("Enriching: \(item.title) at depth=\(depth.rawValue)")

        // Compute depth-adjusted parameters
        let depthParams = depthAdjuster.parameters(for: depth)

        // Build persona context
        let personaContext: PersonaContext?
        if let persona {
            personaContext = PersonaContext.from(persona)
        } else {
            personaContext = nil
        }

        // Build prompt with depth-specific instructions
        let contentText = item.rawContent ?? item.rawExcerpt
        let prompt = promptManager.buildPrompt(
            template: .summary(
                title: item.title,
                content: contentText,
                sourceName: item.sourceName,
                contentType: item.contentType
            ),
            persona: personaContext,
            depth: depth.toContentDepth(),
            depthInstruction: depthParams.depthInstruction
        )

        // Call AI with retry (exponential backoff, up to 3 retries).
        // Runs inside a detached Task to shield from SwiftUI view-lifecycle
        // cancellation (HTTP -999 / CancellationError). A 90-second timeout
        // prevents indefinite hangs if the API never responds.
        let aiServiceRef = aiService
        let enrichPrompt = prompt
        let itemTitle = item.title

        let apiTask = Task.detached(priority: .userInitiated) { () -> AIResponse in
            var successResponse: AIResponse?
            let maxRetries = 3
            let baseDelay: TimeInterval = 1.0

            var lastError: Error?
            for attempt in 0...maxRetries {
                do {
                    if attempt > 0 {
                        let delay = baseDelay * pow(2.0, Double(attempt - 1))
                        os.Logger.ai.info("Enrichment retry #\(attempt) for '\(itemTitle)' after \(delay)s delay")
                        try await Task.sleep(for: .seconds(delay))
                    }
                    successResponse = try await aiServiceRef.complete(prompt: enrichPrompt)
                    lastError = nil
                    break
                } catch {
                    lastError = error
                    os.Logger.ai.error(
                        "Enrichment API call failed (attempt \(attempt + 1)/\(maxRetries + 1)): \(error.localizedDescription)"
                    )
                }
            }

            if let response = successResponse {
                return response
            }
            throw lastError ?? HermesError.enrichmentFailed(
                reason: "Exhausted \(maxRetries) retries for '\(itemTitle)'"
            )
        }

        // Race against a 90-second timeout
        let response: AIResponse
        do {
            response = try await withThrowingTaskGroup(of: AIResponse.self) { group in
                group.addTask {
                    try await apiTask.value
                }
                group.addTask {
                    try await Task.sleep(for: .seconds(90))
                    throw HermesError.enrichmentFailed(
                        reason: "Enrichment timed out after 90 seconds for '\(itemTitle)'"
                    )
                }
                // First to complete wins; cancel the other
                let result = try await group.next()!
                group.cancelAll()
                return result
            }
        } catch {
            apiTask.cancel()
            throw error
        }

        // Parse response
        let (enrichmentData, aiRegion) = parseEnrichmentResponse(
            text: response.text,
            depth: depth,
            model: response.model
        )

        // Attach to content item
        if let existing = item.enrichment {
            modelContext.delete(existing)
        }
        item.enrichment = enrichmentData
        enrichmentData.contentItem = item

        // AI-enhanced region classification — Claude's classification is more
        // accurate than keyword matching because it has full article context
        if let aiRegion,
           let classifiedRegion = ContentRegion(rawValue: aiRegion) {
            item.region = classifiedRegion
        }

        do {
            try modelContext.save()
            os.Logger.content.info("Enrichment saved for: \(item.title) (\(response.usage.totalTokens) tokens)")
        } catch {
            os.Logger.persistence.error("Enrichment save failed: \(error.localizedDescription)")
        }

        return enrichmentData
    }

    // MARK: - Response Parsing

    /// Parses Claude's JSON response into an `EnrichmentData` model.
    ///
    /// Handles both clean JSON and markdown-wrapped JSON (```json ... ```).
    /// Falls back to treating the entire response as a summary if
    /// JSON parsing fails.
    private func parseEnrichmentResponse(
        text: String,
        depth: DepthLevel,
        model: String
    ) -> (EnrichmentData, String?) {
        // Extract JSON from potential markdown code block
        let jsonText = extractJSON(from: text)

        // Attempt structured parse
        if let data = jsonText.data(using: .utf8),
           let parsed = try? JSONDecoder().decode(EnrichmentJSON.self, from: data) {
            return (EnrichmentData(
                summary: parsed.summary,
                keyInsight: parsed.keyInsight,
                keyTakeaways: parsed.keyTakeaways ?? [],
                suggestedActions: parsed.suggestedActions ?? [],
                relatedContentIDs: [],
                learnMoreTerms: (parsed.learnMoreTerms ?? []).map { term in
                    LearnMoreTerm(
                        term: term.term,
                        definition: term.definition ?? term.term,
                        context: term.context ?? ""
                    )
                },
                suggestedReading: (parsed.suggestedReading ?? []).map { link in
                    SuggestedReading(title: link.title, url: link.url)
                },
                claudeModelVersion: model,
                depthLevel: depth
            ), parsed.region)
        }

        // Second attempt: try lenient JSONSerialization (handles trailing commas,
        // single quotes, and other minor malformations that JSONDecoder rejects).
        if let data = jsonText.data(using: .utf8),
           let dict = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            let summary = dict["summary"] as? String
            let keyInsight = dict["keyInsight"] as? String
            let takeaways = dict["keyTakeaways"] as? [String] ?? []
            let actions = dict["suggestedActions"] as? [String] ?? []

            var terms: [LearnMoreTerm] = []
            if let termDicts = dict["learnMoreTerms"] as? [[String: String]] {
                terms = termDicts.compactMap { d in
                    guard let term = d["term"] else { return nil }
                    return LearnMoreTerm(
                        term: term,
                        definition: d["definition"] ?? term,
                        context: d["context"] ?? ""
                    )
                }
            }

            var readings: [SuggestedReading] = []
            if let readingDicts = dict["suggestedReading"] as? [[String: String]] {
                readings = readingDicts.compactMap { d in
                    guard let title = d["title"], let url = d["url"] else { return nil }
                    return SuggestedReading(title: title, url: url)
                }
            }

            os.Logger.content.info("Enrichment: JSONSerialization fallback succeeded")
            let parsedRegion = dict["region"] as? String
            return (EnrichmentData(
                summary: summary,
                keyInsight: keyInsight,
                keyTakeaways: takeaways,
                suggestedActions: actions,
                relatedContentIDs: [],
                learnMoreTerms: terms,
                suggestedReading: readings,
                claudeModelVersion: model,
                depthLevel: depth
            ), parsedRegion)
        }

        // Final fallback: use entire response as summary (partial result).
        // Extract the summary field if the raw text looks like JSON.
        os.Logger.content.warning(
            "Enrichment JSON parse failed. Raw response prefix: \(String(text.prefix(200)))"
        )
        let fallbackSummary: String
        if let braceStart = text.firstIndex(of: "{"),
           let summaryRange = text.range(of: "\"summary\"\\s*:\\s*\"", options: .regularExpression, range: braceStart..<text.endIndex) {
            // Try to extract just the summary value from malformed JSON
            let afterQuote = summaryRange.upperBound
            if let endQuote = text[afterQuote...].firstIndex(of: "\"") {
                fallbackSummary = String(text[afterQuote..<endQuote])
            } else {
                fallbackSummary = text
            }
        } else {
            fallbackSummary = text
        }

        return (EnrichmentData(
            summary: fallbackSummary,
            keyInsight: nil,
            claudeModelVersion: model,
            depthLevel: depth,
            isPartialResult: true
        ), nil)
    }

    /// Extracts JSON content from a potentially markdown-wrapped response.
    ///
    /// Handles responses like:
    /// ```json
    /// { "summary": "..." }
    /// ```
    private func extractJSON(from text: String) -> String {
        // Try to find JSON code block
        if let startRange = text.range(of: "```json"),
           let endRange = text.range(of: "```", range: startRange.upperBound..<text.endIndex) {
            return String(text[startRange.upperBound..<endRange.lowerBound])
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // Try generic code block
        if let startRange = text.range(of: "```"),
           let endRange = text.range(of: "```", range: startRange.upperBound..<text.endIndex) {
            return String(text[startRange.upperBound..<endRange.lowerBound])
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }

        // Try to find raw JSON object
        if let firstBrace = text.firstIndex(of: "{"),
           let lastBrace = text.lastIndex(of: "}") {
            return String(text[firstBrace...lastBrace])
        }

        return text
    }

    // MARK: - Depth Comparison

    /// Checks if cached enrichment depth is sufficient for the request.
    ///
    /// Depth ordering: brief < standard < deep
    /// A "standard" cache satisfies a "brief" request but not a "deep" one.
    private func depthSufficient(cached: DepthLevel, requested: DepthLevel) -> Bool {
        let order: [DepthLevel: Int] = [.brief: 0, .standard: 1, .deep: 2]
        return (order[cached] ?? 0) >= (order[requested] ?? 0)
    }
}

// MARK: - Enrichment JSON (Internal DTO)

/// Internal Decodable structure matching the JSON output from `SummaryPrompt`.
///
/// Used for parsing Claude's structured response. All fields are
/// optional to handle partial or malformed responses gracefully.
private struct EnrichmentJSON: Decodable {
    let summary: String?
    let keyInsight: String?
    let keyTakeaways: [String]?
    let suggestedActions: [String]?
    let learnMoreTerms: [LearnMoreTermJSON]?
    let suggestedReading: [SuggestedReadingJSON]?
    let region: String?
}

/// A single learn-more term from the JSON response.
private struct LearnMoreTermJSON: Decodable {
    let term: String
    let definition: String?
    let context: String?
}

/// A single suggested reading link from the JSON response.
private struct SuggestedReadingJSON: Decodable {
    let title: String
    let url: String
}
// MARK: - DepthLevel Extension

extension DepthLevel {
    /// Converts `DepthLevel` to `ContentDepth` for use with `PromptManager`.
    func toContentDepth() -> ContentDepth {
        switch self {
        case .brief: return .brief
        case .standard: return .standard
        case .deep: return .deep
        }
    }
}

