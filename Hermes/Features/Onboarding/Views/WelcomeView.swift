//
//  WelcomeView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI

// MARK: - Welcome View

/// The opening brand moment of the onboarding flow.
///
/// Displays the Hermes wing icon and tagline with a cinematic
/// fade-in sequence. Auto-advances after 4 seconds, or the user
/// can tap anywhere to advance immediately.
///
/// Respects Reduce Motion by skipping animation and showing
/// all elements immediately.
struct WelcomeView: View {
    let onContinue: () -> Void

    @State private var showLogo = false
    @State private var showTagline = false
    @State private var showPrompt = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            // Background
            Color(.systemBackground)
                .ignoresSafeArea()

            VStack(spacing: HermesDesign.Spacing.xxl) {
                Spacer()

                // Wing icon
                Image(systemName: "paperplane.fill")
                    .font(.system(size: 72, weight: .thin))
                    .foregroundStyle(Color.hermesAccent)
                    .opacity(showLogo ? 1 : 0)
                    .scaleEffect(showLogo ? 1 : 0.8)

                // App name
                Text("Hermes")
                    .font(.hermesDisplayLarge)
                    .opacity(showLogo ? 1 : 0)

                // Tagline
                Text("Executive Intelligence")
                    .font(.hermesSubheadline)
                    .foregroundStyle(.secondary)
                    .opacity(showTagline ? 1 : 0)

                Spacer()

                // Tap prompt
                Text("Tap to begin")
                    .font(.hermesCaption)
                    .foregroundStyle(.tertiary)
                    .opacity(showPrompt ? 1 : 0)
                    .padding(.bottom, HermesDesign.Spacing.huge)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            HermesDesign.Haptic.light()
            onContinue()
        }
        .onAppear {
            if reduceMotion {
                showLogo = true
                showTagline = true
                showPrompt = true
            } else {
                hermesWithAnimation(.easeOut(duration: 0.8)) {
                    showLogo = true
                }
                hermesWithAnimation(.easeOut(duration: 0.6).delay(0.5)) {
                    showTagline = true
                }
                hermesWithAnimation(.easeOut(duration: 0.4).delay(1.2)) {
                    showPrompt = true
                }
            }
        }
        .task {
            // Auto-advance after 4 seconds
            try? await Task.sleep(for: .seconds(4))
            onContinue()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Hermes. Executive Intelligence. Tap to begin.")
        .accessibilityAddTraits(.isButton)
    }
}
