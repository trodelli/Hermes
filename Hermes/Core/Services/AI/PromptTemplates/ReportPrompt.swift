//
//  ReportPrompt.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation

// MARK: - Report Prompt

/// On-demand report generation prompt template (RAG pattern).
///
/// Combines a user-specified topic with sourced articles and
/// market context to produce a structured executive report.
/// Uses RAG (Retrieval-Augmented Generation) to ground the
/// report in real-time data rather than parametric knowledge.
///
/// Output format is structured Markdown with source attribution
/// for direct rendering in the Reports view.
///
/// - SeeAlso: AI Strategy Document §2 "Report Generator (RAG)"
enum ReportPrompt {

    // MARK: - Build

    /// Constructs the user message for report generation.
    ///
    /// - Parameters:
    ///   - topic: The user-specified report topic or query.
    ///   - articles: Sourced articles relevant to the topic.
    ///   - marketSnapshot: Optional formatted market indices snapshot.
    /// - Returns: The formatted user message string.
    static func build(
        topic: String,
        articles: [BriefingArticle],
        marketSnapshot: String?
    ) -> String {
        // Route to a focused prompt when source material is sparse
        guard articles.count >= 3 else {
            return buildLimitedSourcePrompt(
                topic: topic,
                articles: articles,
                marketSnapshot: marketSnapshot
            )
        }

        return buildFullPrompt(
            topic: topic,
            articles: articles,
            marketSnapshot: marketSnapshot
        )
    }

    // MARK: - Full Report (≥ 3 articles)

    /// Builds the comprehensive report prompt when sufficient source
    /// articles are available.
    private static func buildFullPrompt(
        topic: String,
        articles: [BriefingArticle],
        marketSnapshot: String?
    ) -> String {
        let currentDate = Date.now.formatted(date: .complete, time: .omitted)

        var message = """
        Current Date: \(currentDate)

        Generate a comprehensive executive intelligence report on the following topic.

        REPORT TOPIC: \(topic)

        """

        // Inject market context if available
        if let snapshot = marketSnapshot, !snapshot.isEmpty {
            message += """
            CURRENT MARKET CONTEXT:
            \(snapshot)

            ---

            """
        }

        // Inject sourced articles
        message += "SOURCE ARTICLES (\(articles.count) items):\n\n"

        for (index, article) in articles.enumerated() {
            message += """
            [\(index + 1)] \(article.title)
            Source: \(article.sourceName) | \(article.formattedDate)
            \(article.excerpt)

            ---

            """
        }

        // Output format
        message += """

        MARKDOWN OUTPUT INSTRUCTIONS:
        - Use markdown headers (##) for section titles
        - Format all source citations as markdown links: [Source Title](https://url)
        - This allows readers to tap links directly to visit sources in Safari

        Produce your report in structured Markdown with the following sections:

        # [Report Title]

        ## Executive Summary
        A concise 3-5 sentence overview. Start with the most critical finding.

        ## Key Findings
        3-5 numbered findings, each with:
        - A bold finding headline
        - Supporting evidence with source citations [Source: Name]
        - Strategic implication

        ## Market Correlation
        How this topic connects to current market movements. Reference \
        specific indices and sectors. If market data is unavailable, \
        analyze from public information.

        ## Strategic Implications
        - Industry impact assessment
        - Competitive landscape shifts
        - Regulatory and policy considerations

        ## Risk Assessment
        Potential downside scenarios and their likelihood.

        ## Forward-Looking Scenarios
        At least one prediction or scenario analysis showing potential evolution \
        of this topic over the next 6-12 months.

        ## Recommended Actions
        3-5 concrete, prioritized actions for an executive audience.

        ## Sources & Further Reading
        Minimum 3 references with descriptive annotations. Include provided \
        article URLs when available. For knowledge-based claims, cite \
        well-known publications. Format each reference as: [Source Title](URL)

        ---

        REQUIREMENTS:
        - When source articles are provided, ground your analysis primarily in those sources and cite them.
        - When source articles are limited, focus your analysis on what the sources DO cover. Acknowledge any gaps rather than speculating beyond the evidence.
        - Clearly distinguish between claims directly supported by provided sources and your analytical inferences. Mark inferences as such.
        - Every factual claim must reference its source article by index [1], [2], etc. Claims without source references should be clearly marked as analytical inferences.
        - Include quantitative data points where available (funding amounts, market sizes, growth rates).
        - Include at least one forward-looking prediction or scenario.
        - Include specific company or organization names relevant to the topic.
        - Use markdown headers (##) to structure sections clearly.
        - Cite sources using [Source: Publication Name] format.
        - Maintain analytical neutrality — present scenarios, not recommendations to buy/sell.
        - Target 1,200-2,000 words for comprehensive depth.
        """

        return message
    }

    // MARK: - Limited Source Report (< 3 articles)

    /// Builds a shorter, focused report prompt when fewer than 3
    /// source articles are available.
    ///
    /// Produces an honest, narrower analysis that acknowledges the
    /// limited evidence base instead of encouraging hallucination
    /// to fill gaps.
    private static func buildLimitedSourcePrompt(
        topic: String,
        articles: [BriefingArticle],
        marketSnapshot: String?
    ) -> String {
        let currentDate = Date.now.formatted(date: .complete, time: .omitted)

        var message = """
        Current Date: \(currentDate)

        Generate a focused executive intelligence brief on the following topic.
        Note: Source material is limited — produce a shorter, evidence-based analysis.

        REPORT TOPIC: \(topic)

        """

        // Inject market context if available
        if let snapshot = marketSnapshot, !snapshot.isEmpty {
            message += """
            CURRENT MARKET CONTEXT:
            \(snapshot)

            ---

            """
        }

        // Inject whatever articles we have
        if !articles.isEmpty {
            message += "SOURCE ARTICLES (\(articles.count) items):\n\n"

            for (index, article) in articles.enumerated() {
                message += """
                [\(index + 1)] \(article.title)
                Source: \(article.sourceName) | \(article.formattedDate)
                \(article.excerpt)

                ---

                """
            }
        }

        message += """

        MARKDOWN OUTPUT INSTRUCTIONS:
        - Use markdown headers (##) for section titles
        - Format all source citations as markdown links: [Source Title](https://url)

        Produce a focused brief in structured Markdown with these sections:

        # [Brief Title]

        ## Summary
        2-3 sentence overview based strictly on the available source material.

        ## Key Findings
        1-3 findings grounded in the provided sources. Each must cite its source by index [1], [2].

        ## What We Don't Know Yet
        Acknowledge the limited source base. Identify specific gaps — what additional \
        information or sources would strengthen this analysis.

        ## Recommended Next Steps
        1-2 concrete actions, including gathering additional intelligence on this topic.

        ## Sources
        List all provided sources with annotations.

        ---

        REQUIREMENTS:
        - Base your analysis strictly on the provided source articles.
        - Do NOT speculate beyond what the sources cover. If evidence is thin, say so.
        - Every factual claim must reference its source article by index [1], [2].
        - Acknowledge explicitly that this brief is based on limited sources.
        - Target 400-600 words for a focused, honest analysis.
        - Maintain analytical neutrality.
        """

        return message
    }
}
