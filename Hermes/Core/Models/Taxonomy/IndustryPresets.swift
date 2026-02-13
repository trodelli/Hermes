//
//  IndustryPresets.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation

// MARK: - Industry Preset

/// Curated default configuration applied when an executive
/// selects their primary industry during onboarding.
///
/// Each sector in the taxonomy carries a preset that immediately
/// populates news sources, market watch lists, content priorities,
/// and notification thresholds—making Hermes feel personal from
/// the very first content load.
nonisolated struct IndustryPreset: Codable, Sendable, Hashable {

    // MARK: News Configuration

    /// Active news categories for API queries.
    let defaultNewsCategories: [String]

    /// RSS feeds and news sources to prioritize.
    let prioritizedSources: [String]

    /// Industry-specific keywords for API queries.
    let keyTerms: [String]

    // MARK: Market Configuration

    /// Relevant market indexes to display.
    let suggestedIndexes: [MarketIndex]

    /// Initial watch list companies (10–15).
    let suggestedCompanies: [CompanyReference]

    /// Market sector codes for filtering.
    let relevantSectors: [String]

    // MARK: Content Configuration

    /// Topic → weight mapping for content ranking.
    let topicPriorities: [String: Double]

    /// Relevant arXiv categories for research content.
    let arxivCategories: [String]

    /// Relevant trend categories.
    let trendCategories: [String]

    // MARK: Notification Configuration

    /// Suggested notification tier for this industry.
    let suggestedNotificationTier: NotificationTier

    /// Breaking news threshold configuration.
    let breakingNewsThresholds: BreakingNewsConfig

    // MARK: Persona Context

    /// Industry description injected into Claude prompts.
    let industryContext: String

    /// Suggested role descriptors.
    let roleContextSuggestions: [String]

    /// Expected familiarity topics.
    let expertiseIndicators: [String]
}

// MARK: - Market Index

extension IndustryPreset {

    /// A market index relevant to a specific industry.
    nonisolated struct MarketIndex: Codable, Sendable, Hashable {
        let symbol: String
        let name: String
        let relevanceNote: String
    }
}

// MARK: - Company Reference

extension IndustryPreset {

    /// A company included in the initial watch list for an industry.
    nonisolated struct CompanyReference: Codable, Sendable, Hashable {
        let symbol: String
        let name: String
        let relevanceNote: String
    }
}

// MARK: - Breaking News Config

extension IndustryPreset {

    /// Thresholds for breaking news alerts, calibrated per industry.
    nonisolated struct BreakingNewsConfig: Codable, Sendable, Hashable {
        /// Percentage movement that triggers a market alert.
        let marketMovementThreshold: Double
        /// Deal size (in millions USD) that triggers an M&A alert.
        let maValuationThreshold: Double
    }
}
