//
//  MADealExtractionPrompt.swift
//  Hermes
//
//  Created on 13/02/2026.
//
//  Purpose: Prompt template for extracting structured M&A deal data
//  from news articles classified as .maActivity by the content pipeline.
//  Uses Claude to analyze article text and produce MADeal records.
//

import Foundation

// MARK: - M&A Deal Extraction Prompt

/// Prompt template for AI-powered M&A deal extraction.
///
/// Given a batch of content items classified as `.maActivity`,
/// instructs Claude to extract structured deal information
/// (acquirer, target, value, status, sector, relevance).
///
/// Returns `null` for articles that mention M&A but don't
/// describe a specific deal.
///
/// - SeeAlso: `MADealExtractor` for the orchestration layer
/// - SeeAlso: `MADeal` for the persisted model
enum MADealExtractionPrompt {

    // MARK: - Article Input (Encodable)

    /// Structured input for safe JSON serialization.
    ///
    /// Uses `JSONEncoder` instead of manual string interpolation
    /// to eliminate prompt injection vulnerability.
    private struct ArticleInput: Encodable {
        let index: Int
        let title: String
        let source: String
        let excerpt: String
        let content: String
    }

    // MARK: - Build

    /// Constructs the AI prompt for batch M&A deal extraction.
    ///
    /// - Parameter snapshots: Array of `ArticleSnapshot` extracted from ContentItem.
    /// - Returns: An `AIPrompt` ready for ClaudeService
    nonisolated static func build(from snapshots: [MADealExtractor.ArticleSnapshot]) -> AIPrompt {
        let inputs = snapshots.enumerated().map { index, snapshot in
            ArticleInput(
                index: index,
                title: snapshot.title,
                source: snapshot.sourceName,
                excerpt: snapshot.rawExcerpt,
                content: String(snapshot.rawContent.prefix(1000))
            )
        }

        let articlesJSON: String
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let data = try encoder.encode(inputs)
            articlesJSON = String(data: data, encoding: .utf8) ?? "[]"
        } catch {
            articlesJSON = "[]"
        }

        return AIPrompt(
            systemPrompt: """
            You are a financial analyst specializing in M&A activity \
            in the technology and AI sectors. You extract structured \
            deal data from news articles. You always respond with \
            valid JSON only — no preamble, no markdown fences, \
            no explanation.
            """,
            userMessage: """
            Analyze each article below and extract structured M&A deal information. For each article:

            1. If the article describes a specific M&A deal (acquisition, merger, buyout, spinoff, divestiture, or stake purchase), extract the deal details.
            2. If the article mentions M&A activity generally but is not about a specific deal, return null for that article.
            3. If the article is not related to M&A at all, return null for that article.

            IMPORTANT: Some articles may be general news that only tangentially mentions M&A activity. Be selective — only extract deals where there is a clear acquirer, target, and transaction described.

            For each valid deal, extract:
            - acquirerName: The acquiring company's name
            - targetName: The company being acquired
            - dealValueBillions: Deal value in billions USD (use 0 if not disclosed)
            - status: One of ["pending", "approved", "completed", "blocked"]
            - industrySector: Primary industry sector of the deal
            - relevanceScore: 0.0-1.0 relevance to AI and technology industry
            - aiAnalysis: 2-3 sentences contextualizing this deal for a technology executive

            Respond ONLY with a JSON array matching this schema:
            [
              {
                "index": 0,
                "deal": {
                  "acquirerName": "string",
                  "targetName": "string",
                  "dealValueBillions": 0.0,
                  "status": "pending",
                  "industrySector": "string",
                  "relevanceScore": 0.0,
                  "aiAnalysis": "string"
                }
              },
              { "index": 1, "deal": null }
            ]

            Articles:
            \(articlesJSON)
            """,
            maxTokens: 2048,
            temperature: 0.2,
            operationType: .enrichment
        )
    }

    // MARK: - Response DTOs

    /// Parsed extraction result for a single article.
    struct ExtractionResult: Codable {
        let index: Int
        let deal: DealData?
    }

    /// Structured deal data extracted by Claude.
    struct DealData: Codable {
        let acquirerName: String
        let targetName: String
        let dealValueBillions: Double
        let status: String
        let industrySector: String
        let relevanceScore: Double
        let aiAnalysis: String?
    }
}

