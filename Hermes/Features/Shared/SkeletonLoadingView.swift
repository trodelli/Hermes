//
//  SkeletonLoadingView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 10/02/2026.
//

import SwiftUI

// MARK: - Skeleton Variant

/// Determines the shape of the skeleton placeholder.
///
/// Each variant mimics the layout of a specific content type,
/// providing visual continuity while real data loads.
enum SkeletonVariant: Sendable {
    /// Matches a standard content card: title + subtitle + 2 body lines
    case card
    /// Matches the EnrichmentSection: summary block + insight + takeaway lines
    case enrichment
    /// Matches a stock/index row: ticker circle + name + price
    case marketRow
    /// Full expanded article: image + title + subtitle + 8 body lines
    case fullArticle
}

// MARK: - Skeleton Loading View

/// Shimmer-animated loading placeholder that mimics content shape.
///
/// Uses a left-to-right gradient sweep for the loading animation,
/// automatically switching to a static pulsing opacity when the
/// user has enabled Reduce Motion in accessibility settings.
///
/// Usage:
/// ```swift
/// SkeletonLoadingView(.card)
/// SkeletonLoadingView(.enrichment)
/// ```
///
/// - SeeAlso: `AIProcessingIndicator` for labeled AI-specific loading
struct SkeletonLoadingView: View {

    // MARK: - Properties

    let variant: SkeletonVariant
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Animation State

    @State private var shimmerPhase: CGFloat = -1.0
    @State private var pulseOpacity: Double = 0.3

    // MARK: - Initializer

    init(_ variant: SkeletonVariant) {
        self.variant = variant
    }

    // MARK: - Body

    var body: some View {
        Group {
            switch variant {
            case .card:
                cardSkeleton
            case .enrichment:
                enrichmentSkeleton
            case .marketRow:
                marketRowSkeleton
            case .fullArticle:
                fullArticleSkeleton
            }
        }
        .onAppear { startAnimation() }
    }

    // MARK: - Card Skeleton

    private var cardSkeleton: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            // Title
            skeletonBar(width: .infinity, height: 16)
            // Subtitle
            skeletonBar(width: 200, height: 12)
            // Body lines
            skeletonBar(width: .infinity, height: 10)
            skeletonBar(width: 240, height: 10)
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
    }

    // MARK: - Enrichment Skeleton

    private var enrichmentSkeleton: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            // AI badge header
            skeletonBar(width: 100, height: 14)

            // Summary block (3 lines)
            skeletonBar(width: .infinity, height: 12)
            skeletonBar(width: .infinity, height: 12)
            skeletonBar(width: 180, height: 12)

            // Insight block
            skeletonBar(width: 80, height: 10)
            skeletonBar(width: .infinity, height: 12)

            // Takeaway lines
            skeletonBar(width: 90, height: 10)
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: HermesDesign.Spacing.sm) {
                    skeletonCircle(size: 12)
                    skeletonBar(width: .infinity, height: 10)
                }
            }
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(Color.hermesAccent.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
    }

    // MARK: - Market Row Skeleton

    private var marketRowSkeleton: some View {
        HStack(spacing: HermesDesign.Spacing.md) {
            // Ticker icon
            skeletonCircle(size: 36)

            // Name + subtitle
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                skeletonBar(width: 100, height: 14)
                skeletonBar(width: 60, height: 10)
            }

            Spacer()

            // Price + change
            VStack(alignment: .trailing, spacing: HermesDesign.Spacing.xxs) {
                skeletonBar(width: 70, height: 14)
                skeletonBar(width: 50, height: 10)
            }
        }
        .padding(.vertical, HermesDesign.Spacing.sm)
        .padding(.horizontal, HermesDesign.Spacing.cardPadding)
    }

    // MARK: - Full Article Skeleton

    private var fullArticleSkeleton: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            // Hero image
            skeletonBar(width: .infinity, height: 180)
                .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))

            // Title
            skeletonBar(width: .infinity, height: 20)
            skeletonBar(width: 260, height: 20)

            // Subtitle / meta
            skeletonBar(width: 180, height: 12)

            // Body lines
            ForEach(0..<8, id: \.self) { index in
                skeletonBar(
                    width: index == 7 ? 200 : .infinity,
                    height: 12
                )
            }
        }
        .padding(HermesDesign.Spacing.cardPadding)
    }

    // MARK: - Skeleton Primitives

    /// Rounded rectangle bar placeholder.
    private func skeletonBar(width: CGFloat, height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(skeletonFill)
            .frame(maxWidth: width == .infinity ? .infinity : width, maxHeight: height)
            .frame(height: height)
    }

    /// Circular placeholder for icons / avatars.
    private func skeletonCircle(size: CGFloat) -> some View {
        Circle()
            .fill(skeletonFill)
            .frame(width: size, height: size)
    }

    /// Shimmer or pulse fill depending on accessibility settings.
    private var skeletonFill: some ShapeStyle {
        if reduceMotion {
            return AnyShapeStyle(Color(.systemGray5).opacity(pulseOpacity))
        } else {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [
                        Color(.systemGray5),
                        Color(.systemGray4),
                        Color(.systemGray5)
                    ],
                    startPoint: UnitPoint(x: shimmerPhase - 0.3, y: 0.5),
                    endPoint: UnitPoint(x: shimmerPhase + 0.3, y: 0.5)
                )
            )
        }
    }

    // MARK: - Animation Control

    private func startAnimation() {
        if reduceMotion {
            // Static pulsing opacity for Reduce Motion
            withAnimation(
                .easeInOut(duration: 1.2)
                .repeatForever(autoreverses: true)
            ) {
                pulseOpacity = 0.6
            }
        } else {
            // Shimmer sweep left → right
            withAnimation(
                .linear(duration: 1.5)
                .repeatForever(autoreverses: false)
            ) {
                shimmerPhase = 2.0
            }
        }
    }
}

// MARK: - Previews

#Preview("All Variants") {
    ScrollView {
        VStack(spacing: HermesDesign.Spacing.lg) {
            Text("Card").font(.hermesCaption).foregroundStyle(.secondary)
            SkeletonLoadingView(.card)

            Text("Enrichment").font(.hermesCaption).foregroundStyle(.secondary)
            SkeletonLoadingView(.enrichment)

            Text("Market Row").font(.hermesCaption).foregroundStyle(.secondary)
            SkeletonLoadingView(.marketRow)
            SkeletonLoadingView(.marketRow)

            Text("Full Article").font(.hermesCaption).foregroundStyle(.secondary)
            SkeletonLoadingView(.fullArticle)
        }
        .padding()
    }
}
