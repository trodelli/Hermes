//
//  ContentThumbnailPlaceholder.swift
//  Hermes
//
//  Created by Thomas Rodelli on 10/02/2026.
//

import SwiftUI

// MARK: - Content Thumbnail Placeholder

/// Styled placeholder view for content items without thumbnail images.
///
/// Displays a content-type-specific SF Symbol over a subtle gradient
/// background, ensuring cards maintain visual structure even when
/// no hero image is available.
///
/// The symbol and accent color are derived from the `ContentType`,
/// using the same semantic mapping defined in `ContentType.systemImage`.
///
/// Usage:
/// ```swift
/// if let imageURL = item.imageURL {
///     AsyncImage(url: imageURL) { ... }
/// } else {
///     ContentThumbnailPlaceholder(
///         contentType: item.contentType,
///         size: CGSize(width: 80, height: 80)
///     )
/// }
/// ```
///
/// - SeeAlso: `ContentType.systemImage` for the symbol mapping
struct ContentThumbnailPlaceholder: View {

    // MARK: - Properties

    let contentType: ContentType
    var size: CGSize = CGSize(width: 80, height: 80)

    // MARK: - Body

    var body: some View {
        ZStack {
            // Gradient background
            RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            accentColor.opacity(0.08),
                            accentColor.opacity(0.15)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Centered SF Symbol
            Image(systemName: symbolName)
                .font(.system(size: min(size.width, size.height) * 0.4))
                .fontWeight(.light)
                .foregroundStyle(accentColor.opacity(0.6))
        }
        .frame(width: size.width, height: size.height)
        .accessibilityLabel("\(contentType.displayName) content")
    }

    // MARK: - Symbol Mapping

    /// SF Symbol name for the content type's placeholder.
    ///
    /// Uses filled variants where available for stronger visual presence.
    private var symbolName: String {
        switch contentType {
        case .news:         "newspaper.fill"
        case .analysis:     "chart.bar.xaxis"
        case .research:     "book.closed.fill"
        case .tech:         "desktopcomputer"
        case .regulatory:   "building.columns.fill"
        case .earnings:     "dollarsign.circle.fill"
        case .maActivity:   "arrow.triangle.merge"
        case .commentary:   "text.quote"
        case .podcast:      "waveform"
        }
    }

    /// Accent color for the content type's placeholder.
    private var accentColor: Color {
        switch contentType {
        case .news:         .blue
        case .analysis:     .green
        case .research:     .purple
        case .tech:         .teal
        case .regulatory:   .indigo
        case .earnings:     .green
        case .maActivity:   .orange
        case .commentary:   Color.hermesAccent
        case .podcast:      .pink
        }
    }
}

// MARK: - Previews

#Preview("All Content Types") {
    LazyVGrid(columns: [
        GridItem(.adaptive(minimum: 100))
    ], spacing: HermesDesign.Spacing.md) {
        ForEach(ContentType.allCases, id: \.self) { type in
            VStack(spacing: HermesDesign.Spacing.xs) {
                ContentThumbnailPlaceholder(
                    contentType: type,
                    size: CGSize(width: 100, height: 100)
                )
                Text(type.displayName)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)
            }
        }
    }
    .padding()
}

#Preview("Compact Size") {
    HStack(spacing: HermesDesign.Spacing.md) {
        ContentThumbnailPlaceholder(
            contentType: .news,
            size: CGSize(width: 60, height: 60)
        )
        ContentThumbnailPlaceholder(
            contentType: .analysis,
            size: CGSize(width: 60, height: 60)
        )
        ContentThumbnailPlaceholder(
            contentType: .research,
            size: CGSize(width: 60, height: 60)
        )
    }
    .padding()
}
