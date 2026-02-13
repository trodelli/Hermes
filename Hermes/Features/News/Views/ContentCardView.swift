//
//  ContentCardView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//
//  Purpose: Unified content card for all content presentation across
//  the application. Adapts its visual treatment via ContentCardStyle
//  for standard (News feed, Top Reads) and featured (Home hero) contexts.
//

import SwiftUI

// MARK: - Content Card Style

/// Visual style for the unified content card.
///
/// Controls typography scale, corner radius, and shadow weight.
/// Layout and information hierarchy are identical across styles.
///
/// - SeeAlso: `ContentCardView` for the card implementation
enum ContentCardStyle {
    /// Standard card for News feed and Home Top Reads.
    case standard
    /// Elevated card for Home Featured Intelligence.
    case featured
}

// MARK: - Content Card View

/// Unified content card — the structural authority for content
/// presentation across News, Home, and any future content surfaces.
///
/// Displays source badge, unread indicator, headline, excerpt,
/// content type badge, and metadata row. Tapping triggers inline
/// expansion with AI enrichment via `ExpandedContentView`.
///
/// Adapts visual treatment based on `style`:
/// - `.standard` — compact typography, standard shadow
/// - `.featured` — larger headline, elevated shadow, larger radius
///
/// - SeeAlso: UI/UX Design Document §10.4 — Content Card
/// - SeeAlso: `ContentItem` for the data model
/// - SeeAlso: `ExpandedContentView` for the expansion panel
struct ContentCardView: View {

    // MARK: - Properties

    let item: ContentItem
    let isExpanded: Bool
    var style: ContentCardStyle = .standard
    var isEnrichmentLoading: Bool = false
    var onTap: () -> Void = {}
    var onSave: () -> Void = {}
    var onShare: () -> Void = {}
    var onRetryEnrichment: (() async -> Void)? = nil
    var onTermTapped: ((LearnMoreTerm) -> Void)? = nil

    @Environment(AppState.self) private var appState

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            // Source badge + unread indicator + content type + AI sparkle
            headerRow

            // Headline — typography adapts to card style
            Text(item.title)
                .font(style == .featured ? .hermesHeadline : .hermesBodySmall)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
                .lineLimit(isExpanded ? nil : HermesDesign.Content.maxCardTitleLines)

            // Excerpt — render with inline markdown support
            if !item.rawExcerpt.isEmpty {
                Text(MarkdownRenderer.inline(item.rawExcerpt))
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : HermesDesign.Content.maxTeaserLines)
            }

            // Metadata row
            metadataRow

            // Expanded enrichment
            if isExpanded {
                ExpandedContentView(
                    item: item,
                    depth: appState.currentDepthLevel,
                    isEnrichmentLoading: isEnrichmentLoading,
                    hasAIProvider: appState.hasActiveAIProvider,
                    onRetry: onRetryEnrichment,
                    onTermTapped: onTermTapped
                )
                .transition(
                    .opacity
                        .combined(with: .move(edge: .top))
                )
            }
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(
            RoundedRectangle(
                cornerRadius: style == .featured
                    ? HermesDesign.Radius.large
                    : HermesDesign.Radius.standard,
                style: .continuous
            )
        )
        .overlay(
            RoundedRectangle(
                cornerRadius: style == .featured
                    ? HermesDesign.Radius.large
                    : HermesDesign.Radius.standard,
                style: .continuous
            )
            .stroke(isExpanded ? Color.hermesAccent.opacity(0.3) : .clear, lineWidth: 1)
        )
        .hermesShadow(
            isExpanded
                ? HermesDesign.Elevation.cardHover
                : (style == .featured
                    ? HermesDesign.Elevation.cardHover
                    : HermesDesign.Elevation.card)
        )
        .contentShape(Rectangle())
        .onTapGesture {
            HermesDesign.Haptic.light()
            onTap()
        }
        .contextMenu {
            contextMenuItems
        }
        .animation(HermesDesign.Motion.spring, value: isExpanded)
        .accessibilityIdentifier(AccessibilityID.News.contentCard(item.id.uuidString))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(item.isRead ? "" : "Unread, ")\(item.title), from \(item.sourceName), \(item.contentType.displayName)"
        )
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
        .accessibilityHint(isExpanded ? "Tap to collapse" : "Tap to expand and read more")
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Header Row

    private var headerRow: some View {
        HStack(spacing: HermesDesign.Spacing.sm) {
            // Unread indicator — amber dot, disappears when read
            if !item.isRead {
                Circle()
                    .fill(Color.hermesAccent)
                    .frame(width: 6, height: 6)
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityLabel("Unread")
            }

            SourceBadge(sourceName: item.sourceName, tier: item.sourceTier)

            Text(item.contentType.displayName)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.secondary)

            Spacer()

            if item.isEnriched {
                Image(systemName: "sparkles")
                    .font(.caption2)
                    .foregroundStyle(Color.hermesAccent)
                    .accessibilityLabel("AI enhanced")
            }
        }
    }

    // MARK: - Metadata Row

    private var metadataRow: some View {
        HStack(spacing: HermesDesign.Spacing.sm) {
            // Content type badge (styled capsule)
            Label(item.contentType.displayName, systemImage: item.contentType.icon)
                .font(.hermesCaptionSmall)
                .fontWeight(.medium)
                .foregroundStyle(Color.hermesAccent)
                .padding(.horizontal, HermesDesign.Spacing.sm)
                .padding(.vertical, HermesDesign.Spacing.xxs)
                .background(
                    Capsule().fill(Color.hermesAccent.opacity(0.10))
                )

            Label(item.ageDescription, systemImage: "clock")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)

            if let content = item.rawContent {
                ReadingTimeLabel(text: content)
            } else {
                ReadingTimeLabel(text: item.rawExcerpt)
            }

            Spacer()

            if item.isSaved {
                Image(systemName: "bookmark.fill")
                    .font(.caption2)
                    .foregroundStyle(Color.hermesAccent)
                    .accessibilityLabel("Saved")
            }
        }
    }

    // MARK: - Context Menu

    @ViewBuilder
    private var contextMenuItems: some View {
        Button {
            onSave()
        } label: {
            Label(item.isSaved ? "Unsave" : "Save", systemImage: item.isSaved ? "bookmark.slash" : "bookmark")
        }

        Button {
            onShare()
        } label: {
            Label("Share", systemImage: "square.and.arrow.up")
        }

        Link(destination: item.sourceURL) {
            Label("Open Source", systemImage: "safari")
        }
    }
}

// MARK: - Previews

#Preview("Collapsed") {
    ContentCardView(
        item: MockDataProvider.contentItems().first!,
        isExpanded: false
    )
    .padding()
    .environment(AppState())
}

#Preview("Expanded") {
    ContentCardView(
        item: MockDataProvider.contentItems().first!,
        isExpanded: true
    )
    .padding()
    .environment(AppState())
}
