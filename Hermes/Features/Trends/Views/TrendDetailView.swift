//
//  TrendDetailView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI
import SwiftData

// MARK: - Trend Detail View

/// Full-screen detail view for trend content.
///
/// Displays the trend's hero image, full content body, source
/// attribution, and AI enrichment. Accessed via push navigation
/// from `TrendsView` when a card is tapped.
///
/// Structure:
/// 1. Hero image/video thumbnail (full-width)
/// 2. Category badge + source badge
/// 3. Title + excerpt
/// 4. Full content body
/// 5. AI enrichment section (if available)
/// 6. Save/share action bar
///
/// - SeeAlso: UI/UX Design Document §13 — Trends View
struct TrendDetailView: View {

    // MARK: - Properties

    let item: ContentItem
    let category: TrendCategory
    var onSave: () -> Void = {}
    var onShare: () -> Void = {}

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.sectionSpacing) {
                // Hero image
                heroSection

                // Content
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
                    // Meta row
                    metaRow

                    // Title
                    Text(item.title)
                        .font(.hermesHeadline)
                        .foregroundStyle(.primary)

                    // Excerpt — render with inline markdown support
                    if !item.rawExcerpt.isEmpty {
                        Text(MarkdownRenderer.inline(item.rawExcerpt))
                            .font(.hermesBody)
                            .foregroundStyle(.secondary)
                    }

                    Divider()

                    // Full content — render with full markdown support
                    if let content = item.rawContent, !content.isEmpty {
                        Text(MarkdownRenderer.block(content))
                            .font(.hermesBody)
                            .foregroundStyle(.primary)
                            .lineSpacing(4)
                    }

                    // Enrichment — handle partial results from JSON parse failures
                    if let enrichment = item.enrichment {
                        Divider()

                        if enrichment.isPartialResult {
                            // Partial result: extract clean text from raw JSON
                            partialEnrichmentFallback(enrichment)
                        } else {
                            EnrichmentSection(
                                enrichment: enrichment,
                                depth: appState.currentDepthLevel,
                                contentItem: item,
                                onTermTapped: { term in
                                    appState.navigateToReport(topic: term.term)
                                }
                            )
                        }
                    }

                    // Source attribution (shown when no enrichment or enrichment is partial)
                    if item.enrichment == nil || item.enrichment?.isPartialResult == true {
                        Divider()
                        sourceAttribution
                    }

                    // Action bar — standard system-wide component
                    ContentActionBar(item: item, style: .full)
                }
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                Spacer()
                    .frame(height: HermesDesign.Spacing.huge)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            // Record view signal
            SignalCollector.recordExpand(item: item, modelContext: modelContext)
        }
    }

    // MARK: - Partial Enrichment Fallback

    /// Renders a cleaned version of a partial enrichment result.
    ///
    /// When JSON parsing fails, the raw AI response (possibly JSON syntax)
    /// is stored as the summary. This view extracts readable content.
    @ViewBuilder
    private func partialEnrichmentFallback(_ enrichment: EnrichmentData) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            Label("AI Analysis", systemImage: "sparkles")
                .font(.hermesCaption)
                .fontWeight(.semibold)
                .foregroundStyle(.orange)

            if let summary = enrichment.summary, !summary.isEmpty {
                let cleaned = EnrichmentSection.sanitizeSummary(summary)
                Text(MarkdownRenderer.inline(cleaned))
                    .font(.hermesBodySmall)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(Color.orange.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
    }

    // MARK: - Hero Section

    private var heroSection: some View {
        ZStack {
            if let imageURL = item.imageURL {
                AsyncImage(url: imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    case .failure, .empty:
                        placeholderGradient
                    @unknown default:
                        placeholderGradient
                    }
                }
            } else {
                placeholderGradient
            }

            // Video overlay
            if item.contentType == .commentary && item.imageURL != nil {
                ZStack {
                    Color.black.opacity(0.2)

                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 64, height: 64)
                        .overlay(
                            Image(systemName: "play.fill")
                                .font(.title2)
                                .foregroundStyle(.white)
                                .offset(x: 2)
                        )
                }
            }
        }
        .frame(height: 240)
        .clipped()
    }

    private var placeholderGradient: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(category.tintColor).opacity(0.3),
                    Color(category.tintColor).opacity(0.1)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Image(systemName: category.icon)
                .font(.system(size: 40))
                .foregroundStyle(Color(category.tintColor).opacity(0.4))
        }
    }

    // MARK: - Meta Row

    private var metaRow: some View {
        HStack(spacing: HermesDesign.Spacing.sm) {
            TrendCategoryBadge(category: category)
            SourceBadge(sourceName: item.sourceName, tier: item.sourceTier)
            Spacer()
            Text(item.ageDescription)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Source Attribution

    private var sourceAttribution: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            HStack(spacing: HermesDesign.Spacing.sm) {
                Text("Source:")
                    .font(.hermesCaption)
                    .foregroundStyle(.tertiary)

                Text(item.sourceName)
                    .font(.hermesCaption)
                    .fontWeight(.medium)
                    .foregroundStyle(.secondary)

                Text("·")
                    .foregroundStyle(.quaternary)

                Text(item.sourceTier.displayName)
                    .font(.hermesCaption)
                    .foregroundStyle(.tertiary)
            }

            if let author = item.author {
                HStack(spacing: HermesDesign.Spacing.sm) {
                    Text("Author:")
                        .font(.hermesCaption)
                        .foregroundStyle(.tertiary)

                    Text(author)
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(HermesDesign.Spacing.md)
        .background(Color(.tertiarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.small, style: .continuous))
    }

}

// MARK: - Previews

#Preview {
    NavigationStack {
        TrendDetailView(
            item: MockDataProvider.trendItems().first!,
            category: .aiProducts
        )
    }
    .environment(AppState())
    .modelContainer(PersistenceController.preview().container!)
}
