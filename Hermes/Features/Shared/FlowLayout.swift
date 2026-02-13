//
//  FlowLayout.swift
//  Hermes
//
//  Relocated from RefineView.swift on 12/02/2026.
//
//  Purpose: Custom SwiftUI Layout that wraps child views horizontally,
//  flowing to the next line when horizontal space runs out. Used for
//  Learn More term capsules in EnrichmentSection, onboarding sub-sector
//  chips, profile tags, report topic suggestions, and anywhere
//  pill-shaped tags need flexible wrapping.
//

import SwiftUI

// MARK: - Flow Layout

/// A flow layout that arranges child views horizontally, wrapping to
/// new lines as needed — like words in a paragraph.
///
/// ```swift
/// FlowLayout(spacing: HermesDesign.Spacing.sm) {
///     ForEach(terms) { term in
///         TermCapsule(term: term)
///     }
/// }
/// ```
///
/// The layout calculates each child's ideal size, then places them
/// left-to-right. When the next child would exceed the available
/// width, it wraps to a new line. Both horizontal and vertical
/// gaps use the same `spacing` value for visual consistency.
///
/// - SeeAlso: `EnrichmentSection.learnMoreView` — Learn More term capsules
/// - SeeAlso: `RefineView` — onboarding sub-sector chips
/// - SeeAlso: `ProfileEditView` — profile interest tags
struct FlowLayout: Layout {

    /// Spacing between items, both horizontal and vertical.
    /// Defaults to 8pt (equivalent to `HermesDesign.Spacing.sm`).
    /// Uses a literal because `Layout` protocol methods are nonisolated.
    var spacing: CGFloat = 8

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)
        return result.totalSize
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let result = arrangeSubviews(proposal: proposal, subviews: subviews)

        for (index, position) in result.positions.enumerated() {
            subviews[index].place(
                at: CGPoint(
                    x: bounds.minX + position.x,
                    y: bounds.minY + position.y
                ),
                proposal: .unspecified
            )
        }
    }

    // MARK: - Private

    private struct ArrangementResult {
        var totalSize: CGSize
        var positions: [CGPoint]
    }

    private func arrangeSubviews(
        proposal: ProposedViewSize,
        subviews: Subviews
    ) -> ArrangementResult {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var totalSize: CGSize = .zero

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            // Wrap to next line if this item would exceed available width
            if currentX + size.width > maxWidth, currentX > 0 {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }

            positions.append(CGPoint(x: currentX, y: currentY))

            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing

            totalSize.width = max(totalSize.width, currentX - spacing)
            totalSize.height = max(totalSize.height, currentY + lineHeight)
        }

        return ArrangementResult(totalSize: totalSize, positions: positions)
    }
}
