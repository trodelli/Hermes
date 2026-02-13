//
//  ExpandedContentView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//
//  Purpose: Inline expansion panel showing AI enrichment for a content
//  item. Delegates all enrichment state rendering (loading, partial,
//  no-key, success) to EnrichmentStateView for universal consistency.
//

import SwiftUI

// MARK: - Expanded Content View

/// Inline expansion panel showing AI enrichment for a content item.
///
/// Appears below the card content when the user taps to expand.
/// Delegates enrichment state management to `EnrichmentStateView`,
/// which renders the appropriate UI for loading (shimmer skeleton),
/// partial results (retry prompt), no AI key (settings CTA), or
/// full enrichment (`EnrichmentSection`).
///
/// Animation: enters with opacity + move(edge: .top) via the
/// parent card's `.animation(HermesDesign.Motion.spring)`.
///
/// - SeeAlso: `EnrichmentStateView` for the state machine
/// - SeeAlso: `EnrichmentSection` for the enrichment renderer
/// - SeeAlso: UI/UX Design Document §10.4 — Content Card Expansion
struct ExpandedContentView: View {

    // MARK: - Properties

    let item: ContentItem
    let depth: DepthLevel
    var isEnrichmentLoading: Bool = false
    var hasAIProvider: Bool = true
    var onRetry: (() async -> Void)? = nil
    var onTermTapped: ((LearnMoreTerm) -> Void)? = nil

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            Divider()
                .padding(.vertical, HermesDesign.Spacing.xs)

            // Enrichment content (above the action bar, matching existing layout)
            // Podcast content uses source description instead of AI enrichment
            if item.contentType == .podcast {
                podcastInfoState
            } else {
                // Universal enrichment state machine:
                // loading → shimmer skeleton
                // no key → settings CTA
                // partial → retry prompt with cleaned summary
                // success → full EnrichmentSection
                EnrichmentStateView(
                    enrichment: item.enrichment,
                    isLoading: isEnrichmentLoading,
                    hasAIProvider: hasAIProvider,
                    depth: depth,
                    contentItem: item,
                    onRetry: onRetry,
                    onTermTapped: onTermTapped
                )
            }

            Divider()

            // Action bar — always visible when expanded, BELOW enrichment
            ContentActionBar(item: item, style: .compact)
        }
    }

    // MARK: - Podcast Info State

    /// Displays extended podcast description from the source feed,
    /// filling the space that would normally hold AI enrichment.
    ///
    /// Includes source name, author attribution, and full podcast
    /// description. Richer than a simple label — must be preserved
    /// as podcasts don't receive AI enrichment.
    private var podcastInfoState: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            Label("Podcast Episode", systemImage: "headphones")
                .font(.hermesCaption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            // Show full content if available, otherwise fall back to excerpt
            let description = item.rawContent ?? item.rawExcerpt
            if !description.isEmpty {
                Text(MarkdownRenderer.inline(description))
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.primary)
                    .lineSpacing(3)
            }

            // Source attribution
            HStack(spacing: HermesDesign.Spacing.xs) {
                Text(item.sourceName)
                    .font(.hermesCaptionSmall)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)

                if let author = item.author, !author.isEmpty {
                    Text("·")
                        .foregroundStyle(.quaternary)
                    Text(author)
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(Color(.tertiarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
    }

    // MARK: - Text Cleaning Utility

    /// Extracts readable text from a raw AI response that may
    /// contain JSON syntax artifacts.
    ///
    /// Handles cases where the enrichment response is raw JSON like:
    /// `{ "summary": "The article discusses...", "keyInsight": "..." }`
    /// by extracting the summary value.
    ///
    /// Retained for potential use by callers that need to clean
    /// raw AI text outside the EnrichmentStateView pipeline.
    static func cleanRawEnrichmentText(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        // If it looks like JSON, try to extract the summary field
        if trimmed.hasPrefix("{") || trimmed.hasPrefix("[") {
            if let data = trimmed.data(using: .utf8),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let summary = json["summary"] as? String {
                return summary
            }
        }

        // Strip common JSON artifacts: braces, quotes around keys
        var cleaned = trimmed
        cleaned = cleaned.replacingOccurrences(
            of: "\\{\\s*\"(summary|keyInsight|keyTakeaways|suggestedActions)\"\\s*:\\s*",
            with: "",
            options: .regularExpression
        )
        cleaned = cleaned.replacingOccurrences(of: "\\}\\s*$", with: "", options: .regularExpression)
        cleaned = cleaned.replacingOccurrences(of: "\\[\\s*$", with: "", options: .regularExpression)
        cleaned = cleaned.replacingOccurrences(of: "\\]\\s*$", with: "", options: .regularExpression)

        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Previews

#Preview("With Enrichment") {
    let item = MockDataProvider.contentItems().first!

    ExpandedContentView(item: item, depth: .standard)
        .padding()
}

#Preview("Loading") {
    ExpandedContentView(
        item: MockDataProvider.contentItems().first!,
        depth: .standard,
        isEnrichmentLoading: true
    )
    .padding()
}
