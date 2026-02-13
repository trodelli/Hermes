//
//  TrendCardView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI



// MARK: - Trend Card View

/// Visual-forward card for the Trends feed.
///
/// Supports three variant sizes — large (full-width hero), half
/// (half-width, image or text-only), and banner (full-width compact) —
/// creating the masonry-style energy that distinguishes the Trends
/// view from the structured News feed.
///
/// Video content displays a translucent play button overlay on the
/// thumbnail. All variants include source attribution, category badge,
/// and save/share context menu.
///
/// - SeeAlso: UI/UX Design Document §13 — Trends View
/// - SeeAlso: `TrendCardVariant` for size definitions
struct TrendCardView: View {

    // MARK: - Properties

    let item: ContentItem
    let variant: TrendCardVariant
    let category: TrendCategory
    let isExpanded: Bool
    var onTap: () -> Void = {}
    var onSave: () -> Void = {}
    var onShare: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Body

    var body: some View {
        Group {
            switch variant {
            case .large:
                largeCard
            case .half:
                halfCard
            case .banner:
                bannerCard
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            onTap()
        }
        .contextMenu {
            contextMenuItems
        }
        .animation(reduceMotion ? .none : HermesDesign.Motion.spring, value: isExpanded)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
    }

    // MARK: - Large Card (Full-width Hero)

    private var largeCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Hero image area — fixed height, clipped
            cardImage(height: HermesDesign.TrendCard.largeImageHeight, cornerRadius: 0)

            // Content area
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                // Category + source row
                HStack(spacing: HermesDesign.Spacing.sm) {
                    TrendCategoryBadge(category: category)

                    Spacer()

                    SourceBadge(sourceName: item.sourceName, tier: item.sourceTier)
                }

                // Title
                Text(item.title)
                    .font(.hermesHeadline)
                    .foregroundStyle(.primary)
                    .lineLimit(isExpanded ? nil : HermesDesign.Content.maxCardTitleLines)

                // Excerpt — render with inline markdown support
                if !item.rawExcerpt.isEmpty {
                    Text(MarkdownRenderer.inline(item.rawExcerpt))
                        .font(.hermesBodySmall)
                        .foregroundStyle(.secondary)
                        .lineLimit(isExpanded ? nil : HermesDesign.Content.maxTeaserLines)
                }

                // Metadata
                largeCardMetadata

                // Expanded enrichment
                if isExpanded {
                    expandedContent
                }
            }
            .padding(HermesDesign.Spacing.cardPadding)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(
            RoundedRectangle(cornerRadius: HermesDesign.Radius.large, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: HermesDesign.Radius.large, style: .continuous)
                .stroke(isExpanded ? Color.hermesAccent.opacity(0.3) : .clear, lineWidth: 1)
        )
        .hermesShadow(isExpanded ? HermesDesign.Elevation.cardHover : HermesDesign.Elevation.card)
    }

    // MARK: - Half Card (Half-width, Image or Text-only)

    private var halfCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            if item.imageURL != nil {
                // Image variant: square thumbnail + content below
                cardImage(height: 120, cornerRadius: 0)

                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    TrendCategoryBadge(category: category)

                    Text(item.title)
                        .font(.hermesBodySmall)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                        .lineLimit(3)

                    HStack(spacing: HermesDesign.Spacing.xs) {
                        Text(item.sourceName)
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)

                        Spacer()

                        if item.isSaved {
                            Image(systemName: "bookmark.fill")
                                .font(.caption2)
                                .foregroundStyle(Color.hermesAccent)
                        }
                    }
                }
                .padding(HermesDesign.Spacing.md)
            } else {
                // Text-only variant: badge, title, excerpt, metadata
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    TrendCategoryBadge(category: category)

                    Text(item.title)
                        .font(.hermesBodySmall)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                        .lineLimit(4)

                    if !item.rawExcerpt.isEmpty {
                        Text(MarkdownRenderer.inline(item.rawExcerpt))
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }

                    Spacer(minLength: 0)

                    HStack(spacing: HermesDesign.Spacing.xs) {
                        Text(item.sourceName)
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)

                        Text("·")
                            .foregroundStyle(.quaternary)

                        Text(item.ageDescription)
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.tertiary)

                        Spacer()

                        if item.isSaved {
                            Image(systemName: "bookmark.fill")
                                .font(.caption2)
                                .foregroundStyle(Color.hermesAccent)
                        }
                    }
                }
                .padding(HermesDesign.Spacing.md)
            }
        }
        .frame(minHeight: HermesDesign.TrendCard.halfMinHeight)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(
            RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous)
        )
        .hermesShadow(HermesDesign.Elevation.card)
    }

    // MARK: - Banner Card (Full-width Compact)

    private var bannerCard: some View {
        Group {
            if let imageURL = item.imageURL {
                // With-image variant: HStack with 60pt thumbnail leading
                HStack(spacing: HermesDesign.Spacing.md) {
                    // 60pt square thumbnail
                    AsyncImage(url: imageURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        case .failure:
                            bannerThumbnailPlaceholder
                        case .empty:
                            bannerThumbnailPlaceholder
                                .overlay(
                                    ProgressView()
                                        .tint(.white)
                                        .controlSize(.small)
                                )
                        @unknown default:
                            bannerThumbnailPlaceholder
                        }
                    }
                    .frame(
                        width: HermesDesign.TrendCard.bannerThumbnailSize,
                        height: HermesDesign.TrendCard.bannerThumbnailSize
                    )
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.small, style: .continuous))

                    // Content
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                        TrendCategoryBadge(category: category)

                        Text(item.title)
                            .font(.hermesBodySmall)
                            .fontWeight(.semibold)
                            .foregroundStyle(.primary)
                            .lineLimit(2)

                        HStack(spacing: HermesDesign.Spacing.xs) {
                            Text(item.sourceName)
                                .font(.hermesCaptionSmall)
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)

                            Text("·")
                                .foregroundStyle(.quaternary)

                            Text(item.ageDescription)
                                .font(.hermesCaptionSmall)
                                .foregroundStyle(.tertiary)

                            Spacer()

                            if item.isSaved {
                                Image(systemName: "bookmark.fill")
                                    .font(.caption2)
                                    .foregroundStyle(Color.hermesAccent)
                            }
                        }
                    }
                }
                .padding(HermesDesign.Spacing.md)
            } else {
                // No-image variant: compact text layout
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                    // Top row: badge + source + age
                    HStack(spacing: HermesDesign.Spacing.xs) {
                        TrendCategoryBadge(category: category)

                        Spacer()

                        Text(item.sourceName)
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)

                        Text("·")
                            .foregroundStyle(.quaternary)

                        Text(item.ageDescription)
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.tertiary)
                    }

                    // Title
                    Text(item.title)
                        .font(.hermesBodySmall)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                        .lineLimit(2)

                    // Excerpt + indicators
                    HStack(spacing: HermesDesign.Spacing.xs) {
                        if !item.rawExcerpt.isEmpty {
                            Text(MarkdownRenderer.inline(item.rawExcerpt))
                                .font(.hermesCaptionSmall)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }

                        Spacer()

                        if item.isEnriched {
                            Image(systemName: "sparkles")
                                .font(.caption2)
                                .foregroundStyle(Color.hermesAccent)
                        }

                        if item.isSaved {
                            Image(systemName: "bookmark.fill")
                                .font(.caption2)
                                .foregroundStyle(Color.hermesAccent)
                        }
                    }
                }
                .padding(HermesDesign.Spacing.md)
            }
        }
        .frame(maxWidth: .infinity, minHeight: HermesDesign.TrendCard.bannerHeight)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(
            RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous)
        )
        .hermesShadow(HermesDesign.Elevation.card)
    }

    /// Gradient placeholder for banner card thumbnails.
    private var bannerThumbnailPlaceholder: some View {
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
                .font(.system(size: 18))
                .foregroundStyle(Color(category.tintColor).opacity(0.4))
        }
    }

    // MARK: - Card Image

    /// Renders a properly contained image area at a fixed height.
    ///
    /// This is the **critical layout component**. The image is placed
    /// inside a `Color.clear` frame that establishes the exact layout
    /// bounds, then overlaid with the image content, then clipped.
    /// This ensures the layout system uses the frame height — not the
    /// image's natural size — for vertical spacing calculations.
    ///
    /// Without this pattern, `.aspectRatio(contentMode: .fill)` causes
    /// images to push their parent's bounds beyond the frame, leading
    /// to cards overlapping and extending beyond screen width.
    private func cardImage(height: CGFloat, cornerRadius: CGFloat) -> some View {
        Color.clear
            .frame(height: height)
            .overlay {
                if let imageURL = item.imageURL {
                    AsyncImage(url: imageURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        case .failure:
                            imagePlaceholder
                        case .empty:
                            imagePlaceholder
                                .overlay(
                                    ProgressView()
                                        .tint(.white)
                                )
                        @unknown default:
                            imagePlaceholder
                        }
                    }
                } else {
                    imagePlaceholder
                }
            }
            .overlay {
                // Video play overlay
                if isVideoContent {
                    videoPlayOverlay
                }

                // Podcast indicator
                if item.contentType == .podcast {
                    podcastIndicatorOverlay
                }
            }
            .clipped()
    }

    /// Gradient placeholder for missing thumbnails.
    private var imagePlaceholder: some View {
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
                .font(.system(size: variant == .large ? 32 : 24))
                .foregroundStyle(Color(category.tintColor).opacity(0.4))
        }
    }

    /// Translucent play button for video content.
    private var videoPlayOverlay: some View {
        ZStack {
            Color.black.opacity(0.25)

            Circle()
                .fill(.ultraThinMaterial)
                .frame(width: 56, height: 56)
                .overlay(
                    Image(systemName: "play.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                        .offset(x: 2) // Optical center for play icon
                )
        }
    }

    /// Podcast indicator badge in the top-right corner.
    private var podcastIndicatorOverlay: some View {
        VStack(alignment: .trailing) {
            HStack(spacing: 0) {
                Spacer()

                HStack(spacing: HermesDesign.Spacing.xxs) {
                    Image(systemName: "headphones")
                        .font(.caption2)
                        .foregroundStyle(.white)

                    Text("Podcast")
                        .font(.hermesCaptionSmall)
                        .fontWeight(.medium)
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, HermesDesign.Spacing.sm)
                .padding(.vertical, HermesDesign.Spacing.xxs)
                .background(Color.black.opacity(0.5))
                .clipShape(Capsule())
                .padding(HermesDesign.Spacing.sm)
            }

            Spacer()
        }
    }

    /// Whether this item represents video content.
    private var isVideoContent: Bool {
        item.contentType == .commentary && item.imageURL != nil
    }

    /// Constructs a VoiceOver description including card type context.
    private var accessibilityDescription: String {
        let cardType: String
        switch variant {
        case .large: cardType = "Featured article"
        case .half: cardType = "Article"
        case .banner: cardType = "Brief"
        }

        var components = ["\(cardType): \(item.title)"]
        components.append("From \(item.sourceName)")
        components.append(item.ageDescription)

        if item.isSaved {
            components.append("Saved")
        }
        if item.isEnriched {
            components.append("AI enhanced")
        }
        if isVideoContent {
            components.append("Video")
        }

        return components.joined(separator: ", ")
    }

    // MARK: - Metadata Row (Large Card)

    private var largeCardMetadata: some View {
        HStack(spacing: HermesDesign.Spacing.sm) {
            Label(item.ageDescription, systemImage: "clock")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)

            if let content = item.rawContent {
                ReadingTimeLabel(text: content)
            } else {
                ReadingTimeLabel(text: item.rawExcerpt)
            }

            Spacer()

            if item.isEnriched {
                Image(systemName: "sparkles")
                    .font(.caption2)
                    .foregroundStyle(Color.hermesAccent)
            }

            if item.isSaved {
                Image(systemName: "bookmark.fill")
                    .font(.caption2)
                    .foregroundStyle(Color.hermesAccent)
            }
        }
    }

    // MARK: - Expanded Content

    private var expandedContent: some View {
        Group {
            if item.isEnriched {
                Divider()
                    .padding(.vertical, HermesDesign.Spacing.sm)

                EnrichmentSection(
                    enrichment: item.enrichment!,
                    depth: .brief
                )
            }
        }
        .transition(
            .opacity
                .combined(with: .move(edge: .top))
        )
    }

    // MARK: - Context Menu

    @ViewBuilder
    private var contextMenuItems: some View {
        Button {
            onSave()
        } label: {
            Label(item.isSaved ? "Unsave" : "Save", systemImage: item.isSaved ? "bookmark.slash" : "bookmark")
        }

        ShareLink(
            item: item.sourceURL,
            subject: Text(item.title),
            message: Text("\(item.title) — via Hermes Intelligence")
        ) {
            Label("Share", systemImage: "square.and.arrow.up")
        }
        .simultaneousGesture(TapGesture().onEnded {
            onShare()
        })

        Link(destination: item.sourceURL) {
            Label("Open Source", systemImage: "safari")
        }
    }
}

// MARK: - Previews

#Preview("Large Card") {
    TrendCardView(
        item: MockDataProvider.trendItems().first!,
        variant: .large,
        category: .aiProducts,
        isExpanded: false
    )
    .padding()
    .environment(AppState())
}

#Preview("Half Card") {
    TrendCardView(
        item: MockDataProvider.trendItems()[1],
        variant: .half,
        category: .research,
        isExpanded: false
    )
    .frame(width: 180)
    .padding()
    .environment(AppState())
}

#Preview("Banner Card") {
    TrendCardView(
        item: MockDataProvider.trendItems()[2],
        variant: .banner,
        category: .viralTrends,
        isExpanded: false
    )
    .padding()
    .environment(AppState())
}
