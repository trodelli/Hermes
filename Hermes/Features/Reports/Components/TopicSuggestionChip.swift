//
//  TopicSuggestionChip.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Topic Suggestion Chip

/// A tappable pill-shaped chip displaying a suggested report topic.
///
/// Renders in the suggested topics section of `ReportsView`.
/// Uses the design system's small radius and tertiary background
/// for a subtle, scannable appearance.
///
/// - SeeAlso: `ReportsView` for usage context
struct TopicSuggestionChip: View {
    let topic: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(topic)
                .font(.hermesCaption)
                .foregroundStyle(.primary)
                .padding(.horizontal, HermesDesign.Spacing.md)
                .padding(.vertical, HermesDesign.Spacing.sm)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(.quaternary, lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Suggested topic: \(topic)")
        .accessibilityHint("Double tap to use this topic")
    }
}

// MARK: - Previews

#Preview {
    HStack {
        TopicSuggestionChip(topic: "AI Regulation") {}
        TopicSuggestionChip(topic: "Semiconductor Supply Chain") {}
    }
    .padding()
}
