//
//  ReportGenerationView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Report Generation View

/// Full-screen view displaying the streaming report generation.
///
/// Shows an indeterminate progress indicator, the `StreamingTextView`
/// with live markdown content, and a cancel button in the toolbar.
/// On completion, the parent navigates to `ReportResultView`.
///
/// - SeeAlso: `StreamingTextView` for the text rendering component
/// - SeeAlso: `ReportsViewModel` for the streaming data source
struct ReportGenerationView: View {
    let topic: String
    let streamedContent: String
    let isGenerating: Bool
    let outputTokens: Int
    let generationError: String?
    let onCancel: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            // MARK: Progress Header
            if isGenerating {
                generationHeader
            }

            // MARK: Error State
            if let error = generationError {
                errorView(error)
            }

            // MARK: Streaming Content
            if !streamedContent.isEmpty {
                StreamingTextView(
                    text: streamedContent,
                    isStreaming: isGenerating
                )
            } else if isGenerating {
                loadingState
            }
        }
        .navigationTitle("Generating Report")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(isGenerating)
        .toolbar {
            if isGenerating {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                        .foregroundStyle(.red)
                }
            }
        }
    }

    // MARK: - Generation Header

    private var generationHeader: some View {
        VStack(spacing: HermesDesign.Spacing.sm) {
            ProgressView()
                .tint(Color.hermesAccent)

            Text("Generating report on \"\(topic)\"...")
                .font(.hermesCaption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            if outputTokens > 0 {
                Text("\(outputTokens) tokens generated")
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, HermesDesign.Spacing.md)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
    }

    // MARK: - Loading State

    private var loadingState: some View {
        VStack(spacing: HermesDesign.Spacing.xl) {
            Spacer()

            Image(systemName: "sparkles")
                .font(.system(size: 48))
                .foregroundStyle(Color.hermesAccent.opacity(0.6))
                .symbolEffect(.pulse, isActive: true)

            Text("Preparing your report...")
                .font(.hermesBody)
                .foregroundStyle(.secondary)

            Text("This typically takes 20–40 seconds")
                .font(.hermesCaption)
                .foregroundStyle(.tertiary)

            Spacer()
        }
    }

    // MARK: - Error View

    private func errorView(_ error: String) -> some View {
        VStack(spacing: HermesDesign.Spacing.md) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 32))
                .foregroundStyle(.red)

            Text("Generation Failed")
                .font(.hermesSubheadline)

            Text(error)
                .font(.hermesCaption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, HermesDesign.Spacing.xxl)
        }
        .padding(.vertical, HermesDesign.Spacing.xxl)
    }
}

// MARK: - Previews

#Preview("Generating") {
    NavigationStack {
        ReportGenerationView(
            topic: "AI Regulation Landscape",
            streamedContent: "# AI Regulation Landscape\n\n## Executive Summary\nThe regulatory environment for artificial intelligence is evolving rapidly...",
            isGenerating: true,
            outputTokens: 342,
            generationError: nil,
            onCancel: {}
        )
    }
}

#Preview("Loading") {
    NavigationStack {
        ReportGenerationView(
            topic: "Semiconductor Trends",
            streamedContent: "",
            isGenerating: true,
            outputTokens: 0,
            generationError: nil,
            onCancel: {}
        )
    }
}

#Preview("Error") {
    NavigationStack {
        ReportGenerationView(
            topic: "Test Topic",
            streamedContent: "",
            isGenerating: false,
            outputTokens: 0,
            generationError: "Network connection lost. Please check your internet connection and try again.",
            onCancel: {}
        )
    }
}
