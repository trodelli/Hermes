//
//  CurationPrompt.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 — Removed relevanceScore and qualityScore
//  from CurationResult and prompt template. These fields were removed
//  from ContentItem; curation now returns a category classification
//  and reasoning to support pipeline decisions without redundant scoring.
//

import Foundation

// MARK: - Curation Prompt

/// Content curation and classification prompt template.
///
/// Batch-classifies a set of articles for editorial relevance
/// to the user's persona. Returns a JSON array of per-article
/// classifications that inform content pipeline decisions.
///
/// Uses low temperature (0.1) for classification consistency
/// across batches and sessions.
///
/// - SeeAlso: `ContentRanker` for ranking logic
enum CurationPrompt {

    // MARK: - Build

    /// Constructs the user message for batch content classification.
    ///
    /// - Parameter articles: The articles to classify.
    /// - Returns: The formatted user message string.
    static func build(articles: [CurationArticle]) -> String {
        var message = """
        Classify the following articles for executive relevance. Consider:
        - Strategic importance to the user's industry
        - Timeliness and actionability
        - Source credibility
        - Information density (signal-to-noise ratio)

        ARTICLES TO CLASSIFY:

        """

        for (index, article) in articles.enumerated() {
            message += """
            [\(index + 1)] ID: \(article.id)
            Title: \(article.title)
            Source: \(article.sourceName)
            Type: \(article.contentType)
            Excerpt: \(article.excerpt)

            ---

            """
        }

        message += """

        Return a JSON array with one entry per article:

        ```json
        [
          {
            "id": "article-id",
            "category": "important",
            "reasoning": "Brief explanation of the classification."
          }
        ]
        ```

        CLASSIFICATION GUIDELINES:
        - category: One of the following relevance tiers:
          - "critical": Directly impacts the user's sector — must read
          - "important": Significant industry implications
          - "relevant": Useful context or trend indicator
          - "peripheral": Tangentially related, low priority
          - "noise": Not relevant to the user
        - reasoning: One sentence justifying the classification.

        REQUIREMENTS:
        - Return EXACTLY \(articles.count) entries, one per article.
        - Keep reasoning under 20 words.
        - Be consistent — similar articles should get similar classifications.
        """

        return message
    }
}

// MARK: - Curation Result

/// Parsed curation result for a single article.
///
/// Decoded from the Claude JSON response. Provides an editorial
/// classification tier and brief reasoning for pipeline decisions.
struct CurationResult: Decodable, Sendable {
    let id: String
    let category: String
    let reasoning: String
}
