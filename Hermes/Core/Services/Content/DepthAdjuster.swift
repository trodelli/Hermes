//
//  DepthAdjuster.swift
//  Hermes
//
//  Created for Phase 19: Content & AI Refinement.
//
//  Tailors enrichment parameters based on the requested DepthLevel.
//  Each depth level produces different constraints for summary length,
//  included sections, and analysis detail.
//
//  - SeeAlso: `ContentEnricher` for the consumer of these parameters
//  - SeeAlso: `DepthLevel` for the depth level definitions

import Foundation
import os.log

// MARK: - Enrichment Parameters

/// Parameters that control how enrichment content is generated.
///
/// Produced by `DepthAdjuster` based on the requested `DepthLevel`,
/// and consumed by `ContentEnricher` to constrain the AI prompt.
struct EnrichmentParameters: Sendable {

    /// Target word count range for the summary.
    let summaryWordRange: ClosedRange<Int>

    /// Maximum number of key insights to extract.
    let maxKeyInsights: Int

    /// Maximum number of takeaways to include.
    let maxTakeaways: Int

    /// Whether to include detailed analysis section.
    let includeAnalysis: Bool

    /// Whether to include related source references.
    let includeSourceReferences: Bool

    /// Whether to include "learn more" terms.
    let includeLearnMoreTerms: Bool

    /// Maximum number of "learn more" terms.
    let maxLearnMoreTerms: Int

    /// Prompt instruction describing the desired depth.
    let depthInstruction: String
}

// MARK: - Depth Adjuster

/// Produces `EnrichmentParameters` calibrated to a `DepthLevel` level.
///
/// ### Depth Levels
///
/// | Level    | Summary    | Insights | Analysis | Sources |
/// |----------|-----------|----------|----------|---------|
/// | Brief    | 20–50 w   | 0        | No       | No      |
/// | Standard | 200–400 w | 3        | Summary  | Brief   |
/// | Deep     | 400–800 w | 5+       | Detailed | Yes     |
struct DepthAdjuster: Sendable {

    // MARK: - Parameter Generation

    /// Produces enrichment parameters for the given depth level.
    ///
    /// - Parameter depth: The requested content depth.
    /// - Returns: An `EnrichmentParameters` instance.
    func parameters(for depth: DepthLevel) -> EnrichmentParameters {
        switch depth {
        case .brief:
            EnrichmentParameters(
                summaryWordRange: 20...50,
                maxKeyInsights: 0,
                maxTakeaways: 0,
                includeAnalysis: false,
                includeSourceReferences: false,
                includeLearnMoreTerms: false,
                maxLearnMoreTerms: 0,
                depthInstruction: "Provide a brief, concise summary in 1-2 sentences. Focus only on the core message. Do not include analysis, takeaways, or supplementary information."
            )

        case .standard:
            EnrichmentParameters(
                summaryWordRange: 200...400,
                maxKeyInsights: 3,
                maxTakeaways: 2,
                includeAnalysis: true,
                includeSourceReferences: true,
                includeLearnMoreTerms: true,
                maxLearnMoreTerms: 3,
                depthInstruction: "Provide a thorough summary covering the key points. Include up to 3 key insights and 2 actionable takeaways. Add a brief analysis of implications and relevant context."
            )

        case .deep:
            EnrichmentParameters(
                summaryWordRange: 400...800,
                maxKeyInsights: 5,
                maxTakeaways: 4,
                includeAnalysis: true,
                includeSourceReferences: true,
                includeLearnMoreTerms: true,
                maxLearnMoreTerms: 5,
                depthInstruction: "Provide a comprehensive, in-depth analysis. Include at least 5 key insights with supporting evidence. Provide 4 actionable takeaways. Add detailed analysis of broader implications, industry context, and connections to related developments. Include relevant terminology for further exploration."
            )
        }
    }
}
