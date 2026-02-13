//
//  AIProcessingIndicator.swift
//  Hermes
//
//  Created by Thomas Rodelli on 10/02/2026.
//

import SwiftUI

// MARK: - AI Processing Indicator

/// Small centered indicator showing that AI analysis is in progress.
///
/// Displays an animated sparkle icon with the current provider name,
/// providing visual feedback during on-demand enrichment loading.
///
/// Usage:
/// ```swift
/// AIProcessingIndicator() // defaults to active provider
/// AIProcessingIndicator(providerName: "Gemini")
/// ```
///
/// - SeeAlso: `SkeletonLoadingView` for full-shape loading placeholders
struct AIProcessingIndicator: View {

    // MARK: - Properties

    /// Name of the AI provider performing analysis.
    /// Defaults to "AI" when no specific provider is passed.
    var providerName: String = "AI"

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Animation State

    @State private var isRotating = false
    @State private var pulseScale: CGFloat = 1.0

    // MARK: - Body

    var body: some View {
        HStack(spacing: HermesDesign.Spacing.sm) {
            Image(systemName: "sparkles")
                .font(.caption)
                .foregroundStyle(Color.hermesAccent)
                .rotationEffect(.degrees(isRotating ? 360 : 0))
                .scaleEffect(pulseScale)

            Text("Analyzing with \(providerName)…")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, HermesDesign.Spacing.md)
        .onAppear { startAnimation() }
    }

    // MARK: - Animation

    private func startAnimation() {
        if reduceMotion {
            // Subtle pulse instead of rotation
            withAnimation(
                .easeInOut(duration: 1.0)
                .repeatForever(autoreverses: true)
            ) {
                pulseScale = 1.2
            }
        } else {
            // Continuous rotation
            withAnimation(
                .linear(duration: 2.0)
                .repeatForever(autoreverses: false)
            ) {
                isRotating = true
            }
        }
    }
}

// MARK: - Previews

#Preview {
    VStack(spacing: HermesDesign.Spacing.lg) {
        AIProcessingIndicator(providerName: "Claude")
        AIProcessingIndicator(providerName: "Gemini")
        AIProcessingIndicator()
    }
    .padding()
}
