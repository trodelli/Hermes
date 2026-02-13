//
//  BriefingPrompt.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation

// MARK: - Briefing Prompt

/// Time-of-day and depth-aware briefing synthesis prompt template.
///
/// Synthesizes the top-N articles and an optional market snapshot
/// into a structured executive briefing adapted to:
/// - **Session:** Morning (day preview), Afternoon (midday update), Evening (recap)
/// - **Depth:** Brief (headlines), Standard (analysis), Deep (comprehensive)
///
/// Requests JSON-structured output for reliable parsing into
/// the briefing UI components.
///
/// - SeeAlso: `BriefingSession` for time-of-day model
/// - SeeAlso: `DepthLevel` for intelligence depth control
/// - SeeAlso: AI Strategy Document §2 "Report Generator (RAG)"
enum BriefingPrompt {

    // MARK: - Build

    /// Constructs the user message for briefing generation.
    ///
    /// - Parameters:
    ///   - articles: The top articles to synthesize.
    ///   - marketSnapshot: Optional formatted market indices snapshot.
    ///   - session: The time-of-day briefing session.
    ///   - depth: The intelligence depth level.
    /// - Returns: The formatted user message string.
    static func build(
        articles: [BriefingArticle],
        marketSnapshot: String?,
        session: BriefingSession = .morning,
        depth: DepthLevel = .standard
    ) -> String {
        let currentDate = Date.now.formatted(date: .complete, time: .omitted)
        let currentTime = Date.now.formatted(date: .omitted, time: .shortened)
        let (wordTarget, themeLimit) = depthParameters(depth)

        var message = """
        Current Date: \(currentDate)
        Current Time: \(currentTime)

        \(session.focusDescription)

        Generate a structured executive briefing from the following intelligence inputs.

        """

        // Inject market context if available
        if let snapshot = marketSnapshot, !snapshot.isEmpty {
            message += """
            MARKET SNAPSHOT:
            \(snapshot)

            ---

            """
        }

        // Inject articles
        message += "ARTICLES (\(articles.count) items):\n\n"

        for (index, article) in articles.enumerated() {
            message += """
            [\(index)] \(article.title)
            Source: \(article.sourceName) | \(article.formattedDate)
            \(article.excerpt)

            ---

            """
        }

        // Output structure
        message += """

        Produce your briefing in the following JSON structure:

        ```json
        {
          "executiveSummary": "\(summaryInstruction(depth))",
          "topThemes": [
            {
              "theme": "Theme Name",
              "summary": "What happened and why it matters.",
              "quantitativeData": "Key metrics: funding amounts, deal values, market movements in percentages, growth rates",
              "sourceArticles": ["Article Title 1", "Article Title 2"],
              "relatedArticles": [0, 2],
              "sentiment": "Bullish"
            }
          ],
          "marketContext": "How today's market movements correlate with the news themes.",
          "lookingAhead": {
            "upcomingEvents": [
              "Earnings dates and companies",
              "Regulatory decisions and timelines",
              "Conference dates and key announcements"
            ]
          },
          "strategicOutlook": "Forward-looking assessment.",
          "actionItems": [
            "Specific action or decision point for the executive."
          ]
        }
        ```

        REQUIREMENTS:
        - executiveSummary: High-bandwidth, no preamble. Start with the most important development.
        - topThemes: Group related articles. Limit to \(themeLimit) themes.
        - quantitativeData: Include specific numbers — funding amounts, deal values, market movements (percentages), growth rates, revenue figures.
        - sourceArticles: Include the original article titles so users can find them in the News feed.
        - relatedArticles: Reference articles by their index number. Valid indices are [0] through [\(articles.count - 1)]. Only reference articles that directly support the theme.
        - sentiment: Choose exactly ONE of: "Bullish", "Bearish", "Neutral", or "Volatile". Bullish = positive momentum, growth indicators, favorable outlook. Bearish = negative pressure, decline indicators, concerning outlook. Neutral = balanced or unclear direction, steady state. Volatile = rapid changes, high uncertainty, conflicting signals.
        - marketContext: Correlate market data with news if snapshot is provided. Reference specific indices and percentage movements. If no market data, state "Market data unavailable."
        - lookingAhead: Upcoming events — include specific dates for earnings, regulatory decisions, conferences, and product launches.
        - strategicOutlook: Evidence-based outlook, not speculation.
        - actionItems: \(actionItemInstruction(depth)). Frame as decisions, not tasks.
        - Total briefing target: \(wordTarget) words.\(deepModeAddendum(depth))
        """

        return message
    }

    // MARK: - Depth Parameters

    /// Returns (wordTarget, themeLimit) for the given depth.
    private static func depthParameters(_ depth: DepthLevel) -> (String, String) {
        switch depth {
        case .brief:
            return ("200-300", "2")
        case .standard:
            return ("500-700", "3-5")
        case .deep:
            return ("800-1200", "5-7")
        }
    }

    /// Summary instruction adjusted by depth.
    private static func summaryInstruction(_ depth: DepthLevel) -> String {
        switch depth {
        case .brief:
            return "1-2 sentence headline overview."
        case .standard:
            return "3-4 sentence overview of today's key themes and their strategic significance."
        case .deep:
            return "4-6 sentence comprehensive overview with strategic significance and cross-sector implications."
        }
    }

    /// Action items instruction by depth.
    private static func actionItemInstruction(_ depth: DepthLevel) -> String {
        switch depth {
        case .brief:
            return "1-2 concise items"
        case .standard:
            return "2-4 concrete items"
        case .deep:
            return "3-5 detailed items with supporting rationale"
        }
    }

    /// Additional instructions for deep mode.
    private static func deepModeAddendum(_ depth: DepthLevel) -> String {
        guard depth == .deep else { return "" }
        return """
        
        DEEP MODE ADDITIONS:
        - Include investment angle analysis for each theme (upside catalysts, downside risks).
        - Add cross-sector implications where themes connect to adjacent industries.
        - Expand strategicOutlook to include 48-72 hour horizon with scenario analysis.
        """
    }
}
