//
//  AIRelevanceScorer.swift
//  Hermes
//
//  Created for Phase 19: Content & AI Refinement.
//  Relocated on 12/02/2026 — moved from Scoring/ to Content/
//  to clarify its role as pipeline filtering logic, not
//  user-facing quality scoring.
//  Updated on 12/02/2026 — Methodically adjusted relevance thresholds:
//  added tech-adjacent source tier, increased secondary keyword weight
//  (3→4 pts, cap 10→16), lowered general gate threshold (40→30).
//  These changes prevent filtering of legitimate tech-adjacent content
//  (cybersecurity, regulation, cloud) while maintaining noise rejection.
//
//  Purpose: Determines whether a content item is sufficiently
//  AI/technology-relevant to include in the Hermes feed.
//  This is a pipeline ingestion gate — not a display score.
//

import Foundation

// MARK: - AI Relevance Scorer

/// Computes a 0–100 AI-relevance score for content items during
/// pipeline ingestion. Used as a gate to filter out content that
/// has no meaningful connection to AI or technology topics.
///
/// This is pipeline infrastructure — it determines what enters
/// the feed, not how content is presented to the user.
///
/// **Scoring signals:**
/// - Title keyword matches (strongest signal)
/// - Excerpt keyword matches (supporting signal)
/// - Source domain reputation for AI coverage
///
/// - SeeAlso: `ContentPipeline` for integration point
enum AIRelevanceScorer: Sendable {

    // MARK: - AI Keywords

    /// High-signal AI and technology keywords.
    private static let primaryKeywords: Set<String> = [
        "ai", "artificial intelligence", "machine learning", "deep learning",
        "neural network", "large language model", "llm", "gpt", "claude",
        "transformer", "diffusion", "generative ai", "gen ai",
        "openai", "anthropic", "google deepmind", "meta ai",
        "chatbot", "copilot", "foundation model", "frontier model",
        "agi", "alignment", "ai safety", "responsible ai",
        "computer vision", "natural language processing", "nlp",
        "reinforcement learning", "robotics", "autonomous",
        "semiconductor", "chip", "gpu", "nvidia", "tensor",
        "quantum computing", "edge ai", "mlops",
    ]

    /// Supporting technology keywords (lower weight).
    private static let secondaryKeywords: Set<String> = [
        "technology", "tech", "software", "algorithm", "data",
        "cloud", "cybersecurity", "blockchain", "crypto",
        "startup", "venture capital", "vc", "funding",
        "automation", "digital transformation",
        "api", "developer", "open source", "saas",
    ]

    /// Sources known for strong AI/tech coverage (lowest threshold).
    private static let aiNativeSources: Set<String> = [
        "mit technology review", "ars technica", "the verge",
        "wired", "techcrunch", "venturebeat", "the information",
        "simon willison", "stratechery", "arxiv",
    ]

    /// Sources that regularly cover technology and adjacent topics
    /// (cybersecurity, policy, regulation) but aren't exclusively
    /// AI-focused. Slightly lower threshold than general news.
    private static let techAdjacentSources: Set<String> = [
        "bbc business", "reuters", "financial times",
        "the economist", "project syndicate", "brookings institution",
        "benedict evans", "hacker news", "bloomberg",
    ]

    // MARK: - Scoring

    /// Computes an AI-relevance score (0–100) for a content item.
    ///
    /// **Scoring breakdown:**
    /// - Title primary keywords: 15 pts each, max 60
    /// - Excerpt primary keywords: 5 pts each, max 20
    /// - Secondary keywords (title + excerpt): 4 pts each, max 16
    /// - Source reputation: 10 pts (AI-native) or 5 pts (tech-adjacent)
    ///
    /// - Parameters:
    ///   - title: The article title.
    ///   - excerpt: The article excerpt or description.
    ///   - source: The source name.
    /// - Returns: An integer score from 0 (no relevance) to 100 (highly relevant).
    static func score(title: String, excerpt: String, source: String) -> Int {
        let titleLower = title.lowercased()
        let excerptLower = excerpt.lowercased()
        let sourceLower = source.lowercased()

        var score = 0

        // Title keyword matches (strong signal — 15 points each, max 60)
        var titleMatches = 0
        for keyword in primaryKeywords {
            if titleLower.contains(keyword) {
                titleMatches += 1
            }
        }
        score += min(titleMatches * 15, 60)

        // Excerpt keyword matches (supporting signal — 5 points each, max 20)
        var excerptMatches = 0
        for keyword in primaryKeywords {
            if excerptLower.contains(keyword) {
                excerptMatches += 1
            }
        }
        score += min(excerptMatches * 5, 20)

        // Secondary keyword matches (moderate signal — 4 points each, max 16)
        // Increased from 3→4 pts and cap from 10→16 to better capture
        // tech-adjacent content (cybersecurity, cloud, policy) that
        // triggers multiple secondary keywords but no primary ones.
        var secondaryMatches = 0
        for keyword in secondaryKeywords {
            if titleLower.contains(keyword) || excerptLower.contains(keyword) {
                secondaryMatches += 1
            }
        }
        score += min(secondaryMatches * 4, 16)

        // Source reputation boost
        if aiNativeSources.contains(sourceLower) {
            score += 10
        } else if techAdjacentSources.contains(sourceLower) {
            score += 5
        }

        return min(score, 100)
    }

    // MARK: - Gate

    /// Determines whether a content item passes the relevance gate.
    ///
    /// The threshold varies by content type and source reputation
    /// to avoid filtering out legitimate content from trusted sources.
    ///
    /// **Threshold tiers:**
    /// - AI-native sources: ≥ 15 (very permissive — these sources
    ///   are specifically curated for their AI coverage)
    /// - Tech-adjacent sources: ≥ 25 (moderate — good tech coverage
    ///   but content ranges broader)
    /// - Research content: ≥ 20 (permissive — academic content is
    ///   typically high-signal when it matches at all)
    /// - General sources: ≥ 30 (standard — requires at least one
    ///   primary keyword in excerpt or two secondary keywords)
    ///
    /// - Parameters:
    ///   - score: The AI relevance score (0–100).
    ///   - contentType: The classified content type.
    ///   - source: The source name.
    /// - Returns: `true` if the item should be included in the feed.
    static func passesGate(
        score: Int,
        for contentType: ContentType,
        source: String
    ) -> Bool {
        let sourceLower = source.lowercased()

        // AI-native sources get the lowest threshold
        if aiNativeSources.contains(sourceLower) {
            return score >= 15
        }

        // Research content (arXiv) gets a low threshold
        if contentType == .research {
            return score >= 20
        }

        // Tech content: permissive threshold (core to Hermes's domain)
        if contentType == .tech {
            return score >= 20
        }

        // Tech-adjacent sources: moderate threshold
        if techAdjacentSources.contains(sourceLower) {
            return score >= 25
        }

        // Standard threshold for general news sources
        // Lowered from 40→30 to prevent filtering of tech-adjacent
        // content (cybersecurity, regulation, policy) that triggers
        // secondary keywords but few primary AI keywords.
        return score >= 30
    }
}
