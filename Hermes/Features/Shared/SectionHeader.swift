//
//  SectionHeader.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Section Header

/// Reusable section header used across all feature views.
///
/// Displays a title with an optional subtitle and "See All" action.
/// Follows the Hermes design system: `.hermesDisplayMedium` title,
/// `.hermesCaption` subtitle, and `HermesAmber` action tint.
///
/// Usage:
/// ```swift
/// SectionHeader(title: "Top Reads", subtitle: "Today's essentials") {
///     navigateToNewsFeed()
/// }
/// ```
struct SectionHeader: View {

    // MARK: - Properties

    let title: String
    var subtitle: String? = nil
    var actionLabel: String = "See All"
    var action: (() -> Void)? = nil

    // MARK: - Body

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                Text(title)
                    .font(.hermesSubheadline)
                    .foregroundStyle(.primary)

                if let subtitle {
                    Text(subtitle)
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if let action {
                Button(action: action) {
                    HStack(spacing: HermesDesign.Spacing.xxs) {
                        Text(actionLabel)
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                    }
                    .font(.hermesCaption)
                    .foregroundStyle(Color.hermesAccent)
                }
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        .accessibilityIdentifier(AccessibilityID.Shared.sectionHeader(title))
    }
}

// MARK: - Previews

#Preview("With Action") {
    SectionHeader(title: "Top Reads", subtitle: "Today's essentials") {
        // Action
    }
}

#Preview("Without Action") {
    SectionHeader(title: "Market Snapshot")
}
