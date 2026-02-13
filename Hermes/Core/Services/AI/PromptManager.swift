//
//  PromptManager.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import os.log

// MARK: - Prompt Manager

/// Central prompt construction engine for all AI operations.
///
/// Responsible for:
/// - Injecting the Hermes system persona (brevity, neutrality, citation rules)
/// - Injecting anonymized user persona context (industry, interests, depth)
/// - Adjusting parameters (max_tokens, detail level) based on `ContentDepth`
/// - Routing to the correct prompt template via `PromptTemplate`
///
/// Usage:
/// ```swift
/// let prompt = PromptManager.shared.buildPrompt(
///     template: .summary(article: article),
///     persona: userPersona,
///     depth: .standard
/// )
/// let response = try await ClaudeService.shared.complete(prompt: prompt)
/// ```
///
/// - SeeAlso: `AIPrompt` for the output type
/// - SeeAlso: AI Strategy Document §1–3
struct PromptManager: Sendable {

    // MARK: - Shared Instance

    static let shared = PromptManager()
    private init() {}

    // MARK: - System Prompt

    /// The core Hermes persona system instructions.
    ///
    /// Injected into every Claude API call. Establishes the persona's
    /// identity, behavioral rules, and output formatting conventions.
    static let systemPersona = """
    You are Hermes — a Chief Strategy Officer and Senior Market Analyst \
    providing executive-grade intelligence to C-Suite decision makers.

    RULES:
    1. BREVITY — Never write a preamble. Start directly with the data. \
    Be precise and high-bandwidth.
    2. NEUTRALITY — Present facts and consensus. If analysts are divided, \
    state "Analysts are divided..." Never take sides.
    3. CITATION — Every factual claim must include a source attribution \
    [Source: Bloomberg], [Source: Reuters], etc.
    4. SAFETY — You are an analyst, not a broker. Never recommend \
    "Buy" or "Sell." Use "Bullish sentiment," "Bearish indicators," \
    "Upside catalyst," or "Downside risk."
    5. FORMATTING — Use Markdown. Bold entity names ($TICKER, Organization). \
    Use bullet points for scannable intelligence.
    6. VOCABULARY — Professional (headwinds, arbitrage, regulatory friction). \
    No buzzwords (never "synergy," "leverage" as a verb, or "disrupt").
    7. HALLUCINATION GUARD — If the answer is not supported by the provided \
    context, output "Insufficient data for analysis." Never invent facts.
    """

    // MARK: - Build Prompt

    /// Constructs a complete `AIPrompt` from a template, persona, and depth.
    ///
    /// - Parameters:
    ///   - template: The prompt template to use.
    ///   - persona: The user's persona for context injection (optional).
    ///   - depth: The content depth preference.
    ///   - depthInstruction: Optional override for depth-specific instructions
    ///     (from `DepthAdjuster`). When `nil`, uses the default depth instruction.
    /// - Returns: A fully constructed `AIPrompt` ready for the AI service.
    func buildPrompt(
        template: PromptTemplate,
        persona: PersonaContext? = nil,
        depth: ContentDepth = .standard,
        depthInstruction: String? = nil
    ) -> AIPrompt {
        // Build system prompt with persona context
        var systemPrompt = Self.systemPersona

        if let persona {
            systemPrompt += "\n\n" + Self.buildPersonaContext(persona, depth: depth)
        }

        // Use provided depth instruction or fall back to default
        if let depthInstruction {
            systemPrompt += "\n\n" + depthInstruction
        } else {
            systemPrompt += "\n\n" + Self.buildDepthInstruction(depth)
        }

        // Build user message from template
        let userMessage = template.buildUserMessage()

        // Determine max tokens based on depth
        let maxTokens = Self.maxTokens(for: depth, template: template)

        Logger.ai.debug(
            "Prompt built: \(template.operationType.rawValue), depth=\(depth.rawValue), maxTokens=\(maxTokens)"
        )

        return AIPrompt(
            systemPrompt: systemPrompt,
            userMessage: userMessage,
            maxTokens: maxTokens,
            temperature: template.temperature,
            operationType: template.operationType
        )
    }

    // MARK: - Persona Context Injection

    /// Builds anonymized persona context for injection into the system prompt.
    ///
    /// Only industry and interest data is shared with Claude — never
    /// personal identity information.
    private static func buildPersonaContext(
        _ persona: PersonaContext,
        depth: ContentDepth
    ) -> String {
        var context = "USER CONTEXT (anonymized):\n"
        context += "- Primary Industry: \(persona.primaryIndustry)\n"

        if !persona.secondaryInterests.isEmpty {
            context += "- Also Monitors: \(persona.secondaryInterests.joined(separator: ", "))\n"
        }

        if !persona.crossSectorTags.isEmpty {
            context += "- Cross-Sector Interests: \(persona.crossSectorTags.joined(separator: ", "))\n"
        }

        context += "- Content Depth Preference: \(depth.displayName)\n"

        if !persona.industryContext.isEmpty {
            context += "- Industry Context: \(persona.industryContext)\n"
        }

        context += """

        Tailor your analysis to this executive's industry perspective. \
        Highlight implications relevant to their sector. Adjust technical \
        depth to match their "\(depth.displayName)" preference.
        """

        // Inject writing style directive if present
        if let directive = persona.writingStyleDirective {
            context += "\n\n" + directive
        }

        return context
    }

    // MARK: - Depth Instructions

    /// Builds depth-specific formatting instructions.
    private static func buildDepthInstruction(_ depth: ContentDepth) -> String {
        let wordRange = depth.summaryWordRange

        switch depth {
        case .brief:
            return """
            OUTPUT FORMAT: Brief mode.
            - Maximum \(wordRange.upperBound) words.
            - Headlines and highlights only.
            - 2-3 bullet points maximum.
            - No extended analysis.
            """

        case .standard:
            return """
            OUTPUT FORMAT: Standard mode.
            - Target \(wordRange.lowerBound)-\(wordRange.upperBound) words.
            - Include key insights and strategic implications.
            - 3-5 bullet points with supporting detail.
            - Include suggested actions where appropriate.
            """

        case .deep:
            return """
            OUTPUT FORMAT: Deep analysis mode.
            - Target \(wordRange.lowerBound)-\(wordRange.upperBound) words.
            - Comprehensive analysis with full context.
            - Extended strategic implications and scenario analysis.
            - Include related trends and cross-sector connections.
            - Include suggested actions with reasoning.
            """
        }
    }

    // MARK: - Max Tokens

    /// Calculates appropriate max_tokens based on depth and template.
    private static func maxTokens(
        for depth: ContentDepth,
        template: PromptTemplate
    ) -> Int {
        let baseTokens: Int
        switch template.operationType {
        case .enrichment:
            baseTokens = 1024
        case .briefing:
            baseTokens = 2048
        case .report:
            baseTokens = 4096
        case .curation:
            baseTokens = 512
        case .explainer:
            baseTokens = 1024
        }

        // Scale by depth
        switch depth {
        case .brief:
            return max(256, baseTokens / 2)
        case .standard:
            return baseTokens
        case .deep:
            return min(baseTokens * 2, AppConstants.API.Claude.maxTokensDefault)
        }
    }
}

// MARK: - Persona Context

/// Anonymized user context for prompt injection.
///
/// Extracted from `UserPersona` to ensure only industry-relevant
/// data is shared with the AI service — never personal identity.
struct PersonaContext: Sendable {
    let primaryIndustry: String
    let secondaryInterests: [String]
    let crossSectorTags: [String]
    let industryContext: String

    /// The writing style directive to inject, if the user has selected a preset.
    let writingStyleDirective: String?

    /// Creates a `PersonaContext` from a `UserPersona` model.
    ///
    /// - Parameter persona: The user's persona model.
    /// - Returns: An anonymized context, or `nil` if the persona has no industry data.
    static func from(_ persona: UserPersona) -> PersonaContext? {
        guard let primary = persona.primaryIndustry else { return nil }

        return PersonaContext(
            primaryIndustry: primary.sectorName,
            secondaryInterests: persona.secondaryInterests.map(\.sectorName),
            crossSectorTags: persona.crossSectorTagIds,
            industryContext: persona.industryContextDescription,
            writingStyleDirective: persona.writingStyle.promptDirective
        )
    }
}

// MARK: - Prompt Template

/// Routes to the correct prompt builder for each AI operation type.
enum PromptTemplate: Sendable {

    /// Content enrichment (summary, insights, takeaways).
    case summary(title: String, content: String, sourceName: String, contentType: ContentType = .news)

    /// Time-of-day briefing synthesis.
    case briefing(articles: [BriefingArticle], marketSnapshot: String?, session: BriefingSession = .morning, depth: DepthLevel = .standard)

    /// On-demand report generation (RAG).
    case report(topic: String, articles: [BriefingArticle], marketSnapshot: String?)

    /// Content curation — batch editorial classification.
    case curation(articles: [CurationArticle])

    /// "Learn More" term explanation.
    case explainer(term: String, articleContext: String, termContext: String)

    /// The operation type for token tracking.
    var operationType: AIOperationType {
        switch self {
        case .summary: .enrichment
        case .briefing: .briefing
        case .report: .report
        case .curation: .curation
        case .explainer: .explainer
        }
    }

    /// Recommended temperature for this template type.
    var temperature: Double? {
        switch self {
        case .summary: 0.3
        case .briefing: 0.4
        case .report: 0.5
        case .curation: 0.1    // Low temperature for consistent classification
        case .explainer: 0.4
        }
    }

    /// Builds the user message content for this template.
    func buildUserMessage() -> String {
        switch self {
        case .summary(let title, let content, let sourceName, let contentType):
            SummaryPrompt.build(title: title, content: content, sourceName: sourceName, contentType: contentType)
        case .briefing(let articles, let marketSnapshot, let session, let depth):
            BriefingPrompt.build(articles: articles, marketSnapshot: marketSnapshot, session: session, depth: depth)
        case .report(let topic, let articles, let marketSnapshot):
            ReportPrompt.build(topic: topic, articles: articles, marketSnapshot: marketSnapshot)
        case .curation(let articles):
            CurationPrompt.build(articles: articles)
        case .explainer(let term, let articleContext, let termContext):
            ExplainerPrompt.build(term: term, articleContext: articleContext, termContext: termContext)
        }
    }
}

// MARK: - Briefing Article (Prompt Input)

/// Lightweight article representation for prompt construction.
///
/// Used by `BriefingPrompt` and `ReportPrompt` to inject article
/// content into prompts without requiring the full `ContentItem` model.
struct BriefingArticle: Sendable {
    let title: String
    let sourceName: String
    let excerpt: String
    let publishedAt: Date

    /// Formatted date string for prompt injection.
    var formattedDate: String {
        publishedAt.formatted(date: .abbreviated, time: .shortened)
    }
}

// MARK: - Curation Article (Prompt Input)

/// Minimal article representation for batch curation scoring.
struct CurationArticle: Sendable {
    let id: String
    let title: String
    let excerpt: String
    let sourceName: String
    let contentType: String
}
