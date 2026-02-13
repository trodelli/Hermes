//
//  SourceBadge.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Source Badge

/// Compact pill displaying a content source name with tier-colored background.
///
/// Used alongside headlines in `ContentCardView` and other content
/// surfaces to communicate source credibility at a glance.
///
/// Tier colors:
/// - **Premium (Tier 1)** — Gold
/// - **Established (Tier 2)** — Silver
/// - **Emerging (Tier 3)** — Bronze
/// - **Social (Tier 4)** — Blue
///
/// - SeeAlso: `SourceTier` for the credibility classification
struct SourceBadge: View {

    // MARK: - Properties

    let sourceName: String
    let tier: SourceTier

    // MARK: - Body

    var body: some View {
        Text(sourceName)
            .font(.hermesCaptionSmall)
            .fontWeight(.medium)
            .foregroundStyle(.white)
            .padding(.horizontal, HermesDesign.Spacing.sm)
            .padding(.vertical, HermesDesign.Spacing.xxs)
            .background(badgeColor)
            .clipShape(Capsule())
            .accessibilityIdentifier(AccessibilityID.Shared.sourceBadge)
            .accessibilityLabel("Source: \(sourceName), \(tier.rawValue) tier")
    }

    // MARK: - Private

    private var badgeColor: Color {
        HermesDesign.SourceColors.color(for: sourceName, tier: tier)
    }
}

// MARK: - Previews

#Preview {
    VStack(spacing: 12) {
        SourceBadge(sourceName: "Reuters", tier: .premium)
        SourceBadge(sourceName: "TechCrunch", tier: .established)
        SourceBadge(sourceName: "Substack", tier: .emerging)
        SourceBadge(sourceName: "Hacker News", tier: .social)
    }
    .padding()
}
