//
//  SummaryPrompt.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation

// MARK: - Summary Prompt

/// "Smart Expand" prompt template for content enrichment.
///
/// Generates executive-grade summaries, key insights, takeaways,
/// and suggested actions from article content. Output structure maps
/// directly to the `EnrichmentData` model.
///
/// The output depth adapts to the user's `ContentDepth` preference:
/// - **Brief:** 3-bullet event summary + 1 implication
/// - **Standard:** Full enrichment with insights, takeaways, actions
/// - **Deep:** Extended analysis with cross-sector implications
///
/// - SeeAlso: `EnrichmentData` for the target data model
/// - SeeAlso: AI Strategy Document §2 "News Smart Expand"
enum SummaryPrompt {

    // MARK: - Build

    /// Constructs the user message for content enrichment.
    ///
    /// - Parameters:
    ///   - title: The article title.
    ///   - content: The article body text (or excerpt if full text unavailable).
    ///   - sourceName: The source publication name.
    /// - Returns: The formatted user message string.
    static func build(
        title: String,
        content: String,
        sourceName: String,
        contentType: ContentType = .news
    ) -> String {
        let currentDate = Date.now.formatted(date: .complete, time: .omitted)

        let scholarlyInstruction: String
        if contentType == .research || contentType == .commentary {
            scholarlyInstruction = """

            SCHOLARLY CONTENT NOTE:
            This is a scholarly or expert commentary piece. For "suggestedActions", provide concrete
            executive actions inspired by this research. Explain how the findings or arguments affect
            business strategy, investment decisions, or industry direction. Use language an
            executive would understand, avoiding academic jargon. Connect theoretical insights to
            practical implications.
            """
        } else {
            scholarlyInstruction = ""
        }

        return """
        Current Date: \(currentDate)

        Analyze the following article and produce a structured executive intelligence summary.

        ARTICLE:
        Title: \(title)
        Source: \(sourceName)

        \(content)

        ---

        Produce your analysis in the following JSON structure:

        ```json
        {
          "summary": "Executive summary — the core intelligence in 3-5 sentences. Include one quantitative data point if available.",
          "keyInsight": "2-3 sentences explaining the strategic implication and who is affected.",
          "keyTakeaways": [
            "Specific, actionable intelligence point with data.",
            "Second key point explaining strategic implication.",
            "Third point connecting to broader industry trend."
          ],
          "suggestedActions": [
            "What the executive should consider doing and why.",
            "Second recommended action with expected outcome."
          ],
          "learnMoreTerms": [
            {
              "term": "Key Term",
              "definition": "Brief explanation relevant to the article context."
            }
          ],
          "suggestedReading": [
            {
              "title": "Related article or resource title",
              "url": "https://example.com/related-article"
            }
          ],
          "region": "Americas"
        }
        ```

        REQUIREMENTS:
        - summary: 3-5 sentences. Include one quantitative data point if available. Factual, no preamble.
        - keyInsight: 2-3 sentences explaining the strategic implication and who is affected.
        - keyTakeaways: 4-6 bullet points, each substantive with specific data.
        - suggestedActions: 2-4 concrete executive actions.
        - learnMoreTerms: 2-4 industry terms that may need explanation.
        - suggestedReading: 1-3 related articles, papers, or resources for further reading. Use real, verifiable URLs only. If unsure, use an empty array.
        - region: Classify the geographic focus of the article. Must be exactly one of: "Americas", "Europe", "Middle East", "Africa", "Asia Pacific", or "Global" (if the article has no specific geographic focus).
        - All claims must reference the source article.
        - If insufficient data exists for any field, use an empty array.
        - Write in plain prose. Do not use markdown symbols (**, ##, ```) in your JSON values. Do NOT prefix array items with labels like "Takeaway 1:" or "Action 1:" — each item should begin directly with the substantive content.
        - Do NOT include source citations in brackets like [Source: TechCrunch]. The source is already displayed in the UI.
        \(scholarlyInstruction)
        """
    }
}
