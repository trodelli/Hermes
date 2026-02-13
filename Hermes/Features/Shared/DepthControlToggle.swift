//
//  DepthControlToggle.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Depth Control Toggle

/// Collapsible segmented control for switching between Brief, Standard,
/// and Deep content depth modes.
///
/// Reads and writes the current depth level from `AppState`, which is
/// injected via the SwiftUI environment. Triggers a haptic on change.
///
/// The depth level controls AI enrichment verbosity and the amount
/// of detail shown across all Home view sections. When collapsed,
/// shows a compact header with the current selection. When expanded,
/// reveals the segmented picker and a contextual description of the
/// selected depth level.
///
/// - SeeAlso: `DepthLevel` in `AppState.swift`
/// - SeeAlso: UI/UX Design Document §9.1.1 — Depth Control
struct DepthControlToggle: View {

    // MARK: - Environment

    @Environment(AppState.self) private var appState

    // MARK: - State

    @State private var isExpanded = false

    // MARK: - Body

    var body: some View {
        @Bindable var appState = appState

        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            // Tappable header — always visible
            Button {
                hermesWithAnimation(HermesDesign.Motion.spring) {
                    isExpanded.toggle()
                }
                HermesDesign.Haptic.light()
            } label: {
                HStack(spacing: HermesDesign.Spacing.xs) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)

                    Text("Intelligence Depth")
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)

                    Spacer()

                    // Current selection badge (visible when collapsed)
                    Text(appState.currentDepthLevel.rawValue)
                        .font(.hermesCaptionSmall)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.hermesAccent)
                        .padding(.horizontal, HermesDesign.Spacing.xs)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(Color.hermesAccent.opacity(0.12))
                        )

                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
            }
            .buttonStyle(.plain)

            // Expandable content
            if isExpanded {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                    Picker("Depth", selection: $appState.currentDepthLevel) {
                        ForEach(DepthLevel.allCases, id: \.self) { level in
                            Text(level.rawValue).tag(level)
                        }
                    }
                    .pickerStyle(.segmented)

                    // Contextual description of the selected depth level
                    Text(appState.currentDepthLevel.descriptionText)
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        .padding(.vertical, HermesDesign.Spacing.sm)
        .accessibilityIdentifier(AccessibilityID.Home.depthControl)
        .onChange(of: appState.currentDepthLevel) { _, _ in
            HermesDesign.Haptic.selection()
        }
    }
}

// MARK: - Previews

#Preview {
    DepthControlToggle()
        .environment(AppState())
}
