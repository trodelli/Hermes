//
//  View+Extensions.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI

// MARK: - Card Styling

extension View {
    /// Applies the standard Hermes card style: rounded corners, background, and shadow.
    func hermesCard() -> some View {
        self
            .padding(HermesDesign.Spacing.cardPadding)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
            .hermesShadow(HermesDesign.Elevation.card)
    }

    /// Applies the featured card style with larger radius and stronger shadow.
    func hermesFeaturedCard() -> some View {
        self
            .padding(HermesDesign.Spacing.cardPadding)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.large, style: .continuous))
            .hermesShadow(HermesDesign.Elevation.cardHover)
    }

    /// Applies the overlay card style for floating elements.
    func hermesOverlayCard() -> some View {
        self
            .padding(HermesDesign.Spacing.cardPadding)
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.large, style: .continuous))
            .hermesShadow(HermesDesign.Elevation.overlay)
    }
}

// MARK: - Content Margin

extension View {
    /// Applies the standard content margin from screen edges.
    func hermesContentMargin() -> some View {
        self.padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }
}

// MARK: - Section Spacing

extension View {
    /// Applies standard vertical spacing between sections.
    func hermesSectionSpacing() -> some View {
        self.padding(.bottom, HermesDesign.Spacing.sectionSpacing)
    }
}

// MARK: - Conditional Modifier

extension View {
    /// Applies a modifier only when a condition is true.
    @ViewBuilder
    func `if`<Transform: View>(_ condition: Bool, transform: (Self) -> Transform) -> some View {
        if condition {
            transform(self)
        } else {
            self
        }
    }
}

// MARK: - Reduced Motion

extension View {
    /// Applies animation that automatically respects the user's reduce-motion preference.
    ///
    /// When Reduce Motion is enabled (system or in-app), the animation is
    /// replaced with `.none` so the value change applies instantly.
    func hermesAnimation(_ animation: Animation?, value: some Equatable) -> some View {
        let effectiveAnimation = UIAccessibility.isReduceMotionEnabled ? nil : animation
        return self.animation(effectiveAnimation, value: value)
    }
}

// MARK: - Reduce-Motion-Aware withAnimation

/// A drop-in replacement for `withAnimation` that respects the user's
/// Reduce Motion preference. When Reduce Motion is enabled, the body
/// executes immediately without animation.
///
/// Using `UIAccessibility.isReduceMotionEnabled` means this function
/// works anywhere — no `@Environment` needed.
///
/// ```swift
/// // Instead of:
/// withAnimation(HermesDesign.Motion.spring) {
///     isExpanded.toggle()
/// }
///
/// // Use:
/// hermesWithAnimation(HermesDesign.Motion.spring) {
///     isExpanded.toggle()
/// }
/// ```
func hermesWithAnimation(_ animation: Animation? = .default, _ body: () -> Void) {
    if UIAccessibility.isReduceMotionEnabled {
        body()
    } else {
        withAnimation(animation) {
            body()
        }
    }
}

// MARK: - Content Transition

extension View {
    /// Applies the standard Hermes content transition for state changes.
    ///
    /// Used when content changes due to category, region, or topic
    /// selection. Provides a smooth crossfade via `.contentTransition(.opacity)`
    /// that respects Reduce Motion via the existing infrastructure.
    ///
    /// This is the **universal** approach for any filterable content area.
    /// New views that add category/filter switching should adopt this
    /// modifier to maintain cohesive transition behavior across the app.
    ///
    /// ```swift
    /// NewsFeedView(groups: viewModel.groupedContent, ...)
    ///     .hermesContentTransition(value: viewModel.selectedCategory)
    ///     .hermesContentTransition(value: viewModel.selectedRegion)
    /// ```
    ///
    /// - Parameter value: The equatable value whose changes trigger the transition.
    /// - Note: Uses `.contentTransition(.opacity)` rather than `.transition()` because
    ///   content updates in-place (same `ForEach` identity, new data) rather than
    ///   being inserted/removed from the hierarchy.
    func hermesContentTransition<V: Equatable>(value: V) -> some View {
        self
            .animation(
                UIAccessibility.isReduceMotionEnabled
                    ? .easeInOut(duration: 0.15)
                    : HermesDesign.Motion.spring,
                value: value
            )
            .contentTransition(.opacity)
    }
}

// MARK: - Skeleton Loading

extension View {
    /// Applies a skeleton/redacted loading effect.
    func hermesRedacted(_ isLoading: Bool) -> some View {
        self.redacted(reason: isLoading ? .placeholder : [])
    }
}
