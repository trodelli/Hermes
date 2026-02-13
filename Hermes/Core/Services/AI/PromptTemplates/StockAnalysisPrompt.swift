//
//  StockAnalysisPrompt.swift
//  Hermes
//
//  Created by Thomas Rodelli on 10/02/2026.
//

import Foundation

// MARK: - Stock Analysis Prompt

/// Prompt template for structured executive stock analysis.
///
/// Generates 5-subsection analysis:
/// 1. Position Signal (Buy/Hold/Sell with confidence)
/// 2. Industry Context
/// 3. Peer Comparison
/// 4. Risk Factors
/// 5. Catalyst Watch
///
/// - SeeAlso: `CompanyProfileView.aiAnalysisSection` for rendering
/// - SeeAlso: Implementation Roadmap Task 3D.5
enum StockAnalysisPrompt {

    // MARK: - Build

    /// Constructs the AI prompt for structured stock analysis.
    ///
    /// - Parameters:
    ///   - ticker: Stock symbol (e.g., "NVDA")
    ///   - companyName: Full company name
    ///   - currentPrice: Current trading price
    ///   - changePercent: Today's price change percentage
    ///   - dayRange: Formatted day range string
    ///   - volume: Formatted volume string
    ///   - marketCap: Formatted market cap string
    ///   - peRatio: Formatted P/E ratio string
    ///   - weekRange52: Formatted 52-week range string
    ///   - dataType: Stock or index type
    ///   - userIndustry: User's primary industry for contextual analysis
    /// - Returns: An `AIPrompt` ready for the AI provider
    static func build(
        ticker: String,
        companyName: String,
        currentPrice: String,
        changePercent: String,
        dayRange: String,
        volume: String,
        marketCap: String,
        peRatio: String,
        weekRange52: String,
        dataType: String,
        userIndustry: String?
    ) -> AIPrompt {
        let industryContext = userIndustry ?? "technology"

        return AIPrompt(
            systemPrompt: """
            You are a senior financial analyst preparing an executive intelligence \
            briefing. Provide a structured analysis in EXACTLY 5 sections. \
            Use plain text — no markdown headers, no bullet point characters, no formatting. \
            Separate each section with a blank line. Use the format:

            POSITION SIGNAL: [Buy/Hold/Sell] — Confidence: [High/Medium/Low]
            [1-2 sentence rationale]

            INDUSTRY CONTEXT:
            [2 sentences on how this relates to \(industryContext) sector]

            PEER COMPARISON:
            [2 sentences comparing to 2-3 sector peers]

            RISK FACTORS:
            1. [Risk one]
            2. [Risk two]
            3. [Risk three]

            CATALYST WATCH:
            1. [Upcoming event or catalyst]
            2. [Another upcoming trigger]

            IMPORTANT: End with "AI-generated analysis. Not financial advice."
            """,
            userMessage: """
            Analyze \(companyName) (\(ticker)):
            - Current Price: $\(currentPrice)
            - Change: \(changePercent)
            - Day Range: \(dayRange)
            - Volume: \(volume)
            - Market Cap: \(marketCap)
            - P/E Ratio: \(peRatio)
            - 52-Week Range: \(weekRange52)
            - Type: \(dataType)
            - Analyst Industry Context: \(industryContext)
            """,
            maxTokens: 600,
            temperature: 0.3,
            operationType: .curation
        )
    }

    // MARK: - Parsing

    /// Parsed result from structured stock analysis.
    struct AnalysisResult {
        var positionSignal: String = ""
        var industryContext: String = ""
        var peerComparison: String = ""
        var riskFactors: String = ""
        var catalystWatch: String = ""
        var disclaimer: String = "AI-generated analysis. Not financial advice."

        /// The signal type extracted from position signal text.
        var signalType: SignalType {
            let upper = positionSignal.uppercased()
            if upper.contains("BUY") { return .buy }
            if upper.contains("SELL") { return .sell }
            return .hold
        }

        /// Confidence level extracted from position signal text.
        var confidence: String {
            let upper = positionSignal.uppercased()
            if upper.contains("HIGH") { return "High" }
            if upper.contains("LOW") { return "Low" }
            return "Medium"
        }
    }

    enum SignalType: String {
        case buy = "Buy"
        case hold = "Hold"
        case sell = "Sell"
    }

    /// Parses raw AI response text into structured sections.
    static func parse(_ text: String) -> AnalysisResult {
        var result = AnalysisResult()
        let lines = text.components(separatedBy: "\n")
        var currentSection = ""
        var currentContent: [String] = []

        func commitSection() {
            let content = currentContent.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            switch currentSection {
            case "POSITION SIGNAL": result.positionSignal = content
            case "INDUSTRY CONTEXT": result.industryContext = content
            case "PEER COMPARISON": result.peerComparison = content
            case "RISK FACTORS": result.riskFactors = content
            case "CATALYST WATCH": result.catalystWatch = content
            default: break
            }
            currentContent = []
        }

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.uppercased().hasPrefix("POSITION SIGNAL") {
                commitSection()
                currentSection = "POSITION SIGNAL"
                // Include any content after the colon on the same line
                if let colonIdx = trimmed.firstIndex(of: ":") {
                    let afterColon = String(trimmed[trimmed.index(after: colonIdx)...]).trimmingCharacters(in: .whitespaces)
                    if !afterColon.isEmpty { currentContent.append(afterColon) }
                }
            } else if trimmed.uppercased().hasPrefix("INDUSTRY CONTEXT") {
                commitSection()
                currentSection = "INDUSTRY CONTEXT"
            } else if trimmed.uppercased().hasPrefix("PEER COMPARISON") {
                commitSection()
                currentSection = "PEER COMPARISON"
            } else if trimmed.uppercased().hasPrefix("RISK FACTORS") {
                commitSection()
                currentSection = "RISK FACTORS"
            } else if trimmed.uppercased().hasPrefix("CATALYST WATCH") {
                commitSection()
                currentSection = "CATALYST WATCH"
            } else if trimmed.lowercased().contains("not financial advice") {
                result.disclaimer = trimmed
            } else if !trimmed.isEmpty {
                currentContent.append(trimmed)
            }
        }
        commitSection()

        return result
    }
}
