//
//  TrendCategoryBadge.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Trend Category Badge

/// Compact category badge for trend cards.
///
/// Displays an SF Symbol icon and category label with a subtle
/// tinted background. Used within `TrendCardView` to communicate
/// the trend's category at a glance.
///
/// - SeeAlso: `TrendCategory` for category definitions
/// - SeeAlso: `SourceBadge` for analogous pattern in News cards
struct TrendCategoryBadge: View {

    // MARK: - Properties

    let category: TrendCategory

    // MARK: - Body

    var body: some View {
        HStack(spacing: HermesDesign.Spacing.xs) {
            Image(systemName: category.icon)
                .font(.system(size: 10, weight: .semibold))

            Text(category.displayName)
                .font(.hermesCaptionSmall)
                .fontWeight(.medium)
        }
        .foregroundStyle(Color(category.tintColor))
        .padding(.horizontal, HermesDesign.Spacing.sm)
        .padding(.vertical, HermesDesign.Spacing.xs)
        .background(
            Color(category.tintColor).opacity(0.12)
        )
        .clipShape(
            RoundedRectangle(cornerRadius: HermesDesign.Radius.small, style: .continuous)
        )
    }
}

// MARK: - Previews

#Preview("All Categories") {
    VStack(spacing: HermesDesign.Spacing.sm) {
        ForEach(TrendCategory.allCases) { category in
            TrendCategoryBadge(category: category)
        }
    }
    .padding()
}
