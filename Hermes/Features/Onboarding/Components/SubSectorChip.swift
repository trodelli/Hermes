//
//  SubSectorChip.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI

// MARK: - Sub-Sector Chip

/// A toggle chip for sub-sector selection within the Refine step.
///
/// All chips start selected (representing all sub-sectors of the chosen
/// industry). The user deselects those they don't care about.
/// At least one must remain selected.
struct SubSectorChip: View {
    let name: String
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: {
            HermesDesign.Haptic.selection()
            action()
        }) {
            Text(name)
                .font(.hermesBodySmall)
                .fontWeight(isSelected ? .medium : .regular)
                .foregroundStyle(isSelected ? .white : .primary)
                .padding(.horizontal, HermesDesign.Spacing.lg)
                .padding(.vertical, HermesDesign.Spacing.sm)
                .background {
                    Capsule()
                        .fill(isSelected ? Color.hermesAccent : Color(.tertiarySystemGroupedBackground))
                }
                .overlay {
                    Capsule()
                        .strokeBorder(isSelected ? Color.hermesAccent : Color(.separator), lineWidth: 1)
                }
                .animation(reduceMotion ? .none : .easeInOut(duration: HermesDesign.Motion.quick), value: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityHint(isSelected ? "Selected. Double tap to deselect." : "Deselected. Double tap to select.")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
