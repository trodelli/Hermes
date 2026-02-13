//
//  FeaturedArticleThumbnail.swift
//  Hermes
//
//  Created by Thomas Rodelli on 13/02/2026.
//
//  Purpose: Hero thumbnail image for the Home view's Featured Article
//  section. Renders above the ContentCardView to add visual weight and
//  color without modifying the shared card component.
//

import SwiftUI

// MARK: - Featured Article Thumbnail

/// Hero image for the Home view's Featured Article.
///
/// Displays the article's `imageURL` via `AsyncImage` when available,
/// or falls back to a full-width `ContentThumbnailPlaceholder`. A
/// subtle bottom gradient overlay provides depth and visual connection
/// to the card below.
///
/// Uses the `Color.clear` + `.overlay` + `.clipped()` layout pattern
/// established in `TrendCardView.cardImage(height:cornerRadius:)` to
/// prevent `.aspectRatio(contentMode: .fill)` images from blowing out
/// the parent's layout bounds.
///
/// - Note: This component is intentionally separate from `ContentCardView`.
///   The card is a shared component across News, Home Top Reads, and other
///   surfaces. Adding an image there would impact all consumers. Instead,
///   the thumbnail sits above the card within the Home View's Featured
///   Article `VStack`, preserving the card's universal contract.
///
/// - SeeAlso: `ContentCardView` for the card rendered below
/// - SeeAlso: `ContentThumbnailPlaceholder` for the no-image fallback
/// - SeeAlso: `HermesDesign.FeaturedArticle` for sizing tokens
struct FeaturedArticleThumbnail: View {

    // MARK: - Properties

    let item: ContentItem

    // MARK: - Body

    var body: some View {
        Color.clear
            .frame(height: HermesDesign.FeaturedArticle.thumbnailHeight)
            .overlay {
                thumbnailContent
            }
            .overlay(alignment: .bottom) {
                bottomGradient
            }
            .clipped()
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: HermesDesign.FeaturedArticle.thumbnailCornerRadius,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 0,
                    topTrailingRadius: HermesDesign.FeaturedArticle.thumbnailCornerRadius,
                    style: .continuous
                )
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                item.imageURL != nil
                    ? "Featured article thumbnail for \(item.title)"
                    : "\(item.contentType.displayName) content"
            )
    }

    // MARK: - Thumbnail Content

    @ViewBuilder
    private var thumbnailContent: some View {
        if let imageURL = item.imageURL {
            AsyncImage(url: imageURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                case .failure:
                    placeholderView
                case .empty:
                    placeholderView
                        .overlay {
                            ProgressView()
                                .tint(.white)
                                .controlSize(.regular)
                        }
                @unknown default:
                    placeholderView
                }
            }
        } else {
            placeholderView
        }
    }

    // MARK: - Placeholder

    /// Full-width placeholder using the shared `ContentThumbnailPlaceholder`.
    private var placeholderView: some View {
        ContentThumbnailPlaceholder(
            contentType: item.contentType,
            size: CGSize(
                width: UIScreen.main.bounds.width,
                height: HermesDesign.FeaturedArticle.thumbnailHeight
            )
        )
    }

    // MARK: - Bottom Gradient

    /// Subtle darkening gradient at the bottom edge for depth
    /// and visual connection to the card content below.
    private var bottomGradient: some View {
        LinearGradient(
            colors: [
                .clear,
                .black.opacity(0.15)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .frame(height: 60)
        .allowsHitTesting(false)
    }
}

// MARK: - Previews

#Preview("With Image URL") {
    FeaturedArticleThumbnail(
        item: {
            let items = MockDataProvider.trendItems()
            return items.first { $0.imageURL != nil } ?? items.first!
        }()
    )
    .padding(.horizontal, HermesDesign.Spacing.contentMargin)
}

#Preview("Without Image URL") {
    FeaturedArticleThumbnail(
        item: MockDataProvider.contentItems().first!
    )
    .padding(.horizontal, HermesDesign.Spacing.contentMargin)
}
