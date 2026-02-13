//
//  StreamingTextView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 - Replaced single Text(AttributedString) with
//  MarkdownContentView for structured formatting during streaming.
//

import SwiftUI

// MARK: - Streaming Text View

/// Renders progressively arriving markdown text with auto-scroll.
///
/// Designed for the report generation flow, where AI-generated
/// content streams in via `AsyncThrowingStream<StreamChunk>`. The
/// view renders markdown formatting and auto-scrolls to the bottom
/// as new content arrives, with a subtle cursor indicator.
///
/// Usage:
/// ```swift
/// StreamingTextView(
///     text: viewModel.streamedContent,
///     isStreaming: viewModel.isGenerating
/// )
/// ```
///
/// - SeeAlso: `ReportGenerationView` for usage context
/// - SeeAlso: `ReportsViewModel` for the streaming data source
struct StreamingTextView: View {
    let text: String
    let isStreaming: Bool

    @State private var scrollProxy: ScrollViewProxy?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                    // Render structured markdown content
                    MarkdownContentView(markdown: text)
                        .tint(Color.hermesAccent)

                    // Streaming cursor indicator
                    if isStreaming {
                        HStack(spacing: HermesDesign.Spacing.xs) {
                            CursorIndicator()
                        }
                        .transition(.opacity.animation(.easeInOut(duration: HermesDesign.Motion.quick)))
                    }

                    // Invisible anchor for auto-scroll
                    Color.clear
                        .frame(height: 1)
                        .id("bottom")
                }
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                .padding(.vertical, HermesDesign.Spacing.md)
            }
            .onAppear { scrollProxy = proxy }
            .onChange(of: text) {
                hermesWithAnimation(.easeOut(duration: HermesDesign.Motion.quick)) {
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }
        }
    }
}

// MARK: - Cursor Indicator

/// A blinking cursor animation shown during streaming.
private struct CursorIndicator: View {
    @State private var isVisible = true

    var body: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(Color.hermesAccent)
            .frame(width: 2, height: 18)
            .opacity(isVisible ? 1 : 0)
            .onAppear {
                hermesWithAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
                    isVisible = false
                }
            }
    }
}

// MARK: - Previews

#Preview("Streaming") {
    StreamingTextView(
        text: """
        # Executive Intelligence Report

        ## Executive Summary
        The AI industry is experiencing a significant acceleration in enterprise adoption...

        ## Key Findings

        1. **Enterprise AI spending reached $180B in 2025**
           Cloud providers reported 45% growth in AI workload revenue...
        """,
        isStreaming: true
    )
}

#Preview("Complete") {
    StreamingTextView(
        text: """
        # Complete Report

        ## Executive Summary
        This report analyzes the current state of semiconductor supply chains.

        ## Recommended Actions
        1. Diversify procurement across multiple geographies
        2. Establish strategic inventory buffers
        """,
        isStreaming: false
    )
}
