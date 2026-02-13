//
//  ExplainerPrompt.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation

// MARK: - Explainer Prompt

/// "Learn More" loop prompt template.
///
/// Generates a contextual explanation of a term encountered
/// within an article, tailored to the user's industry perspective.
///
/// The explanation is:
/// - Grounded in the specific article context (not generic)
/// - Pitched at an executive level (no condescension)
/// - Connected to the user's industry where possible
///
/// Maps to the `EnrichmentData.learnMoreTerms` interaction.
///
/// - SeeAlso: `EnrichmentData.LearnMoreTerm` for the term structure
enum ExplainerPrompt {

    // MARK: - Build

    /// Constructs the user message for term explanation.
    ///
    /// - Parameters:
    ///   - term: The term to explain.
    ///   - articleContext: The surrounding text where the term appeared.
    ///   - termContext: The brief definition from the enrichment data (if available).
    /// - Returns: The formatted user message string.
    static func build(
        term: String,
        articleContext: String,
        termContext: String
    ) -> String {
        var message = """
        Explain the following term for a C-Suite executive audience.

        TERM: \(term)
        """

        if !termContext.isEmpty {
            message += """

            INITIAL CONTEXT: \(termContext)
            """
        }

        message += """

        ARTICLE CONTEXT:
        \(articleContext)

        ---

        Produce your explanation in the following JSON structure:

        ```json
        {
          "term": "\(term)",
          "explanation": "A clear, executive-level explanation of the term with practical examples.",
          "relevance": "Why this matters in the context of the article and its implications.",
          "industryImplication": "How this concept affects strategic decision-making across the industry.",
          "relatedTerms": ["Related Term 1", "Related Term 2", "Related Term 3"]
        }
        ```

        REQUIREMENTS:
        - explanation: 3-4 sentences. Define the term clearly without condescension. Include at least one concrete example or context.
        - relevance: 2-3 sentences connecting the term to the article's main point with specific implications.
        - industryImplication: 2-3 sentences on strategic impact and decision-making relevance. Skip if not applicable.
        - relatedTerms: 3-4 terms the executive might also want to understand for full context.
        - Do NOT repeat the original article text. Synthesize and explain with original insights.
        - Focus on how this term enables better strategic decision-making.
        """

        return message
    }
}

// MARK: - Explainer Result

/// Parsed explanation result for a "Learn More" term.
struct ExplainerResult: Decodable, Sendable {
    let term: String
    let explanation: String
    let relevance: String
    let industryImplication: String?
    let relatedTerms: [String]
}
