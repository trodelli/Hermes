//
//  IndustryCard.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI

// MARK: - Industry Card

/// A tappable card displaying an industry sector with its SF Symbol and name.
///
/// Used in the "Your World" onboarding step for primary industry selection
/// and in the "Your Horizons" step for secondary interest selection.
///
/// **States:**
/// - Default: Subdued card with icon and label
/// - Selected: Amber border, slight scale, elevated shadow
struct IndustryCard: View {
    let sector: IndustryTaxonomy.Sector
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: {
            HermesDesign.Haptic.selection()
            action()
        }) {
            VStack(spacing: HermesDesign.Spacing.sm) {
                Image(systemName: sector.icon)
                    .font(.system(size: 28))
                    .foregroundStyle(isSelected ? Color.hermesAccent : .secondary)
                    .frame(height: 36)

                Text(sector.name)
                    .font(.hermesCaptionSmall)
                    .fontWeight(.medium)
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 100)
            .padding(.vertical, HermesDesign.Spacing.sm)
            .padding(.horizontal, HermesDesign.Spacing.xs)
            .background {
                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                    .fill(isSelected ? Color.hermesAccent.opacity(0.08) : Color(.secondarySystemGroupedBackground))
            }
            .overlay {
                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                    .strokeBorder(isSelected ? Color.hermesAccent : .clear, lineWidth: 2)
            }
            .hermesShadow(isSelected ? HermesDesign.Elevation.cardHover : HermesDesign.Elevation.none)
            .scaleEffect(isSelected ? 1.03 : 1.0)
            .animation(reduceMotion ? .none : HermesDesign.Motion.quickSpring, value: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(sector.name)
        .accessibilityHint(isSelected ? "Selected. Double tap to deselect." : "Double tap to select.")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
