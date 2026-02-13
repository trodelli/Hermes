//
//  EnrichmentSection.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 — Replaced flat ShimmerModifier with
//  UnitPoint-based gradient sweep (ShimmerLoadingContent). Richer
//  skeleton layout mirrors actual enrichment structure. Respects
//  Reduce Motion with opacity pulse fallback.
//

import SwiftUI

// MARK: - Enrichment Section

/// Shared view that renders AI-generated `EnrichmentData` for a content item.
///
/// Adapts its depth of detail based on the user's current `DepthLevel`:
/// - **Brief** — summary only
/// - **Standard** — summary + key insight + takeaways
/// - **Deep** — everything including suggested actions and learn-more terms
///
/// Designed for inline card expansion (News view) and detail views
/// (Reports, Trends) so enrichment display stays consistent across the app.
///
/// - SeeAlso: `EnrichmentData` for the data model
/// - SeeAlso: `DepthLevel` for the depth preference
struct EnrichmentSection: View {

    // MARK: - Properties

    let enrichment: EnrichmentData
    let depth: DepthLevel

    /// Optional content item for source attribution and article link.
    /// When provided, enables the Source/Author row and Read Original link.
    var contentItem: ContentItem?

    /// Indicates whether enrichment is currently streaming from the AI service.
    /// When true, displays text with a typewriter-like animation effect.
    var isStreaming: Bool = false

    /// Callback when a Learn More term is tapped, triggering the intelligence loop.
    var onTermTapped: ((LearnMoreTerm) -> Void)?

    // MARK: - State

    @State private var displayedCharCount = 0

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xl) {
            // AI badge header
            Label("AI Analysis", systemImage: "sparkles")
                .font(.hermesCaption)
                .fontWeight(.semibold)
                .foregroundStyle(Color.hermesAccent)

            // Summary (always shown)
            if let summary = enrichment.summary, !summary.isEmpty {
                let cleanedSummary = Self.sanitizeSummary(summary)
                if isStreaming {
                    // Streaming display with typewriter effect
                    streamingSummaryView(cleanedSummary)
                        .transition(.opacity)
                } else {
                    // Cached display (instant)
                    Text(MarkdownRenderer.inline(cleanedSummary))
                        .font(.hermesBodySmall)
                        .foregroundStyle(.primary)
                }
            }

            // Key Insight (standard+)
            if depth != .brief, let keyInsight = enrichment.keyInsight, !keyInsight.isEmpty {
                keyInsightView(keyInsight)
            }

            // Takeaways (standard+)
            if depth != .brief, !enrichment.keyTakeaways.isEmpty {
                takeawaysView
            }

            // Suggested Actions (deep only)
            if depth == .deep, !enrichment.suggestedActions.isEmpty {
                actionsView
            }

            // Source + Author (standard+ when contentItem provided)
            if depth != .brief, let item = contentItem {
                sourceAttributionView(item)
            }

            // Read Original Article (standard+ when contentItem has URL)
            if depth != .brief, let item = contentItem {
                readOriginalView(item)
            }

            // Why This Matters (deep, research/commentary only)
            if depth == .deep, let item = contentItem,
               item.contentType == .research || item.contentType == .commentary {
                whyThisMattersView
            }

            // Suggested Reading (deep only, when links available)
            if depth == .deep, !enrichment.suggestedReading.isEmpty {
                suggestedReadingView
            }

            // Learn More Terms (deep only)
            if depth == .deep, !enrichment.learnMoreTerms.isEmpty {
                learnMoreView
            }
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(Color.hermesAccent.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
    }

    // MARK: - Streaming Display

    /// Renders summary text with a typewriter-like animation effect.
    ///
    /// Progressively reveals text character by character to create
    /// a streaming appearance while enrichment is being loaded.
    @ViewBuilder
    private func streamingSummaryView(_ summary: String) -> some View {
        let visibleText = String(summary.prefix(displayedCharCount))

        VStack(alignment: .leading, spacing: 0) {
            Text(MarkdownRenderer.inline(visibleText))
                .font(.hermesBodySmall)
                .foregroundStyle(.primary)
                .lineLimit(.max)

            // Blinking cursor indicator
            if displayedCharCount < summary.count {
                Text("|")
                    .font(.hermesBodySmall)
                    .foregroundStyle(Color.hermesAccent)
                    .opacity(0.6)
                    .animation(
                        Animation.easeInOut(duration: 0.5).repeatForever(autoreverses: true),
                        value: displayedCharCount
                    )
            }
        }
        .onAppear {
            startStreamingAnimation(for: summary)
        }
    }

    /// Animates the progressive character reveal for streaming text.
    private func startStreamingAnimation(for text: String) {
        let textLength = text.count
        let characterInterval: TimeInterval = 0.02 // 20ms per character

        for index in 0...textLength {
            DispatchQueue.main.asyncAfter(
                deadline: .now() + (Double(index) * characterInterval)
            ) {
                displayedCharCount = index
            }
        }
    }

    // MARK: - Key Insight

    @ViewBuilder
    private func keyInsightView(_ insight: String) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            Text("Key Insight")
                .font(.hermesCaptionSmall)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            Text(MarkdownRenderer.inline(insight))
                .font(.hermesBodySmall)
                .foregroundStyle(.primary)
                .fontWeight(.medium)
        }
    }

    // MARK: - Takeaways

    private var takeawaysView: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            Text("Takeaways")
                .font(.hermesCaptionSmall)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            ForEach(Array(enrichment.keyTakeaways.enumerated()), id: \.offset) { _, takeaway in
                HStack(alignment: .firstTextBaseline, spacing: HermesDesign.Spacing.sm) {
                    Circle()
                        .fill(Color.hermesAccent)
                        .frame(width: 5, height: 5)
                        .padding(.top, 4)

                    Text(MarkdownRenderer.inline(Self.stripNumberedPrefix(takeaway)))
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.primary)
                }
            }
        }
    }

    // MARK: - Actions

    private var actionsView: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            Text("Suggested Actions")
                .font(.hermesCaptionSmall)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            ForEach(Array(enrichment.suggestedActions.enumerated()), id: \.offset) { _, action in
                HStack(alignment: .firstTextBaseline, spacing: HermesDesign.Spacing.sm) {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.caption2)
                        .foregroundStyle(Color.hermesAccent)

                    Text(MarkdownRenderer.inline(Self.stripNumberedPrefix(action)))
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.primary)
                }
            }
        }
    }

    // MARK: - Learn More

    private var learnMoreView: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            Label("Learn More", systemImage: "sparkle")
                .font(.hermesCaptionSmall)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            FlowLayout(spacing: HermesDesign.Spacing.sm) {
                ForEach(enrichment.learnMoreTerms, id: \.term) { term in
                    Button {
                        onTermTapped?(term)
                    } label: {
                        Text(term.term)
                            .font(.hermesCaptionSmall)
                            .fontWeight(.medium)
                            .foregroundStyle(Color.hermesAccent)
                            .padding(.horizontal, HermesDesign.Spacing.md)
                            .padding(.vertical, HermesDesign.Spacing.xs)
                            .background(Color.hermesAccent.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .buttonStyle(TermChipButtonStyle())
                }
            }
        }
    }

    // MARK: - Source Attribution

    /// Displays the source badge and author name for content provenance.
    @ViewBuilder
    private func sourceAttributionView(_ item: ContentItem) -> some View {
        HStack(spacing: HermesDesign.Spacing.sm) {
            SourceBadge(
                sourceName: item.sourceName,
                tier: item.sourceTier
            )

            Text(item.author ?? "Staff Report")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.secondary)

            Spacer()

            Text(item.ageDescription)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
        }
    }

    // MARK: - Read Original

    /// "Read Original Article" link that opens the source in Safari.
    @ViewBuilder
    private func readOriginalView(_ item: ContentItem) -> some View {
        let url = item.sourceURL
        if url.scheme == "http" || url.scheme == "https" {
            Link(destination: url) {
                HStack(spacing: HermesDesign.Spacing.sm) {
                    Image(systemName: "safari")
                        .font(.caption)
                        .foregroundStyle(Color.hermesAccent)
                    Text("Read Original Article")
                        .font(.hermesCaptionSmall)
                        .fontWeight(.medium)
                        .foregroundStyle(Color.hermesAccent)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    // MARK: - Why This Matters

    /// Special section for scholarly / commentary content translating
    /// technical findings into business impact language.
    private var whyThisMattersView: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            Label("Why This Matters", systemImage: "lightbulb.fill")
                .font(.hermesCaptionSmall)
                .fontWeight(.semibold)
                .foregroundStyle(Color.hermesAccent)
                .textCase(.uppercase)

            // Use suggestedActions as the "Why This Matters" content
            // when available, since the prompt templates generate
            // business-impact context in this field for research content.
            if !enrichment.suggestedActions.isEmpty {
                ForEach(enrichment.suggestedActions, id: \.self) { action in
                    HStack(alignment: .firstTextBaseline, spacing: HermesDesign.Spacing.sm) {
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(Color.hermesAccent)
                        Text(MarkdownRenderer.inline(Self.stripNumberedPrefix(action)))
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.primary)
                    }
                }
            } else if let insight = enrichment.keyInsight, !insight.isEmpty {
                Text(MarkdownRenderer.inline(insight))
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.primary)
            }
        }
        .padding(HermesDesign.Spacing.md)
        .background(Color.hermesAccent.opacity(0.08))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.small, style: .continuous))
    }

    // MARK: - Suggested Reading

    /// List of related links suggested by the AI for further exploration.
    private var suggestedReadingView: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            Text("Suggested Reading")
                .font(.hermesCaptionSmall)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            ForEach(enrichment.suggestedReading, id: \.url) { reading in
                if let url = URL(string: reading.url),
                   url.scheme == "http" || url.scheme == "https" {
                    Link(destination: url) {
                        HStack(spacing: HermesDesign.Spacing.sm) {
                            Image(systemName: "book")
                                .font(.caption2)
                                .foregroundStyle(Color.hermesAccent)
                            Text(reading.title)
                                .font(.hermesCaptionSmall)
                                .foregroundStyle(Color.hermesAccent)
                                .lineLimit(2)
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Text Sanitization

    /// Strips numbered prefixes like "Takeaway 1:", "Action 2:", etc.
    /// from cached AI responses that were generated before the prompt
    /// was updated to omit these labels.
    static func stripNumberedPrefix(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        // Matches patterns like "Takeaway 1:", "Action 2:", "Takeaway 3 :", etc.
        if let range = trimmed.range(
            of: #"^(?:Takeaway|Action)\s*\d+\s*:\s*"#,
            options: .regularExpression
        ) {
            return String(trimmed[range.upperBound...])
        }
        return trimmed
    }

    /// Sanitizes the enrichment summary to remove JSON artifacts.
    ///
    /// Handles edge cases where the AI response was partially parsed
    /// or where the summary field contains embedded JSON syntax
    /// (e.g., `{ "summary": "...", "keyInsight": "..." }`).
    static func sanitizeSummary(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)

        // If it looks like raw JSON, try to extract the summary value
        if trimmed.hasPrefix("{") || trimmed.hasPrefix("[") {
            if let data = trimmed.data(using: .utf8),
               let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let summary = json["summary"] as? String {
                return summary
            }
        }

        // Check for partial JSON patterns at the start
        // e.g., `{ "summary": "Some text...`
        if trimmed.hasPrefix("{") {
            // Try to extract any quoted string value after "summary":
            if let range = trimmed.range(
                of: "\"summary\"\\s*:\\s*\"([^\"]+)",
                options: .regularExpression
            ) {
                let match = String(trimmed[range])
                // Extract just the value portion after the colon and quote
                if let colonQuoteRange = match.range(of: ":\\s*\"", options: .regularExpression) {
                    return String(match[colonQuoteRange.upperBound...])
                }
            }
        }

        return trimmed
    }
}

// MARK: - Enrichment State View

/// State-machine wrapper that renders the appropriate enrichment UI
/// based on the current loading/error/configuration state.
///
/// States:
/// - **Loading**: Shimmer skeleton animation while enrichment is in progress
/// - **No AI Key**: Informational CTA directing user to Settings
/// - **Error / Partial**: Retry prompt with error context
/// - **Success**: Delegates to `EnrichmentSection` for full rendering
///
/// Usage:
/// ```swift
/// EnrichmentStateView(
///     enrichment: item.enrichment,
///     isLoading: viewModel.isEnriching,
///     hasAIProvider: appState.hasActiveAIProvider,
///     depth: appState.currentDepthLevel,
///     onRetry: { await viewModel.retryEnrichment(for: item) }
/// )
/// ```
struct EnrichmentStateView: View {

    let enrichment: EnrichmentData?
    let isLoading: Bool
    let hasAIProvider: Bool
    let depth: DepthLevel

    /// Optional content item for source attribution passthrough.
    /// When provided, `EnrichmentSection` renders source badge,
    /// author, and "Read Original Article" link.
    var contentItem: ContentItem? = nil
    var onRetry: (() async -> Void)?
    var onTermTapped: ((LearnMoreTerm) -> Void)?

    var body: some View {
        Group {
            if isLoading {
                loadingState
            } else if let enrichment {
                if enrichment.isPartialResult {
                    partialResultState(enrichment)
                } else {
                    EnrichmentSection(
                        enrichment: enrichment,
                        depth: depth,
                        contentItem: contentItem,
                        onTermTapped: onTermTapped
                    )
                }
            } else if !hasAIProvider {
                noKeyState
            } else {
                // Has provider but no enrichment yet — prompt to expand
                EmptyView()
            }
        }
    }

    // MARK: - Loading State

    private var loadingState: some View {
        ShimmerLoadingContent()
    }

    // MARK: - No AI Key State

    private var noKeyState: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            Label("AI Analysis", systemImage: "sparkles")
                .font(.hermesCaption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            Text("Connect an AI provider in Settings to unlock intelligent analysis, key insights, and suggested actions.")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.secondary)

            HStack(spacing: HermesDesign.Spacing.sm) {
                Image(systemName: "gearshape")
                    .font(.caption)
                    .foregroundStyle(Color.hermesAccent)
                Text("Settings → AI Providers")
                    .font(.hermesCaptionSmall)
                    .fontWeight(.medium)
                    .foregroundStyle(Color.hermesAccent)
            }
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
    }

    // MARK: - Partial / Error State

    private func partialResultState(_ enrichment: EnrichmentData) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            Label("AI Analysis", systemImage: "sparkles")
                .font(.hermesCaption)
                .fontWeight(.semibold)
                .foregroundStyle(.orange)

            if let summary = enrichment.summary, !summary.isEmpty {
                Text(MarkdownRenderer.inline(summary))
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)
            }

            if let onRetry {
                Button {
                    Task { await onRetry() }
                } label: {
                    Label("Tap to retry analysis", systemImage: "arrow.clockwise")
                        .font(.hermesCaptionSmall)
                        .fontWeight(.medium)
                        .foregroundStyle(Color.hermesAccent)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(Color.orange.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
    }
}

// MARK: - Shimmer Loading Content

/// Self-contained shimmer skeleton for the enrichment loading state.
///
/// Uses the proven `UnitPoint`-based gradient animation technique:
/// a `LinearGradient` highlight band sweeps continuously left-to-right
/// across every skeleton bar. The gradient endpoints are driven by a
/// single animated phase value (`-1.0 → 2.0`), creating a visible
/// traveling glint that feels alive and responsive.
///
/// The skeleton layout mirrors the real `EnrichmentSection` structure:
/// - "AI Analysis" header badge (real label, not a placeholder)
/// - Summary block (3 lines, last line shorter)
/// - Key Insight section header + line
/// - Key Takeaways section header + 3 bullet rows
///
/// This richer layout gives users a clear preview of the content
/// structure they're about to receive, reducing perceived wait time.
///
/// Accessibility: respects `accessibilityReduceMotion` by switching
/// to a gentle opacity pulse instead of the gradient sweep.
private struct ShimmerLoadingContent: View {

    @State private var shimmerPhase: CGFloat = -1.0
    @State private var pulseOpacity: Double = 0.3
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            // Real "AI Analysis" header — not a skeleton bar
            Label("AI Analysis", systemImage: "sparkles")
                .font(.hermesCaption)
                .fontWeight(.semibold)
                .foregroundStyle(Color.hermesAccent)

            // Summary block — 3 lines mimicking the summary paragraph
            shimmerBar(widthFraction: 1.0, height: 12)
            shimmerBar(widthFraction: 1.0, height: 12)
            shimmerBar(widthFraction: 0.55, height: 12)

            // Key Insight section
            shimmerBar(widthFraction: 0.28, height: 10)
                .padding(.top, HermesDesign.Spacing.xs)
            shimmerBar(widthFraction: 0.85, height: 12)

            // Key Takeaways section
            shimmerBar(widthFraction: 0.32, height: 10)
                .padding(.top, HermesDesign.Spacing.xs)
            ForEach(0..<3, id: \.self) { _ in
                HStack(spacing: HermesDesign.Spacing.sm) {
                    shimmerCircle(size: 10)
                    shimmerBar(widthFraction: 1.0, height: 10)
                }
            }
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(Color.hermesAccent.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
        .onAppear { startAnimation() }
    }

    // MARK: - Skeleton Primitives

    /// Rounded bar placeholder filled with the animated gradient.
    private func shimmerBar(widthFraction: CGFloat, height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(shimmerFill)
            .frame(maxWidth: widthFraction == 1.0 ? .infinity : nil)
            .frame(width: widthFraction < 1.0 ? widthFraction * 260 : nil, height: height)
    }

    /// Circular placeholder for bullet indicators.
    private func shimmerCircle(size: CGFloat) -> some View {
        Circle()
            .fill(shimmerFill)
            .frame(width: size, height: size)
    }

    // MARK: - Animated Fill

    /// Gradient sweep or static pulse depending on accessibility.
    ///
    /// Normal mode: `LinearGradient` with a highlight band at `shimmerPhase`.
    /// The band travels from `UnitPoint(x: phase - 0.3)` to `UnitPoint(x: phase + 0.3)`,
    /// sweeping a 0.6-wide highlight across the bar's width.
    ///
    /// Reduce Motion: static `opacity` pulse between 0.15 and 0.35.
    private var shimmerFill: some ShapeStyle {
        if reduceMotion {
            return AnyShapeStyle(Color.hermesAccent.opacity(pulseOpacity))
        } else {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [
                        Color.hermesAccent.opacity(0.08),
                        Color.hermesAccent.opacity(0.22),
                        Color.hermesAccent.opacity(0.08)
                    ],
                    startPoint: UnitPoint(x: shimmerPhase - 0.3, y: 0.5),
                    endPoint: UnitPoint(x: shimmerPhase + 0.3, y: 0.5)
                )
            )
        }
    }

    // MARK: - Animation Control

    private func startAnimation() {
        if reduceMotion {
            withAnimation(
                .easeInOut(duration: 1.2)
                .repeatForever(autoreverses: true)
            ) {
                pulseOpacity = 0.35
            }
        } else {
            withAnimation(
                .linear(duration: 1.5)
                .repeatForever(autoreverses: false)
            ) {
                shimmerPhase = 2.0
            }
        }
    }
}

// MARK: - Term Chip Button Style

/// Provides pressed-state scale animation for Learn More term chips.
private struct TermChipButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1.0)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
    }
}


// MARK: - Previews

#Preview("Standard Depth") {
    ScrollView {
        EnrichmentSection(
            enrichment: EnrichmentData(
                summary: "NVIDIA's latest earnings beat analyst expectations, driven by unprecedented demand for AI training chips.",
                keyInsight: "Data center revenue now accounts for 80% of NVIDIA's total revenue, a structural shift from gaming.",
                keyTakeaways: [
                    "Revenue grew 122% year-over-year",
                    "H100 supply constraints are easing",
                    "B200 pre-orders exceed H100 launch levels"
                ],
                suggestedActions: [
                    "Review portfolio AI chip exposure",
                    "Monitor AMD MI300X competitive response"
                ],
                learnMoreTerms: [
                    LearnMoreTerm(term: "H100", definition: "NVIDIA's data center GPU", context: "AI training"),
                    LearnMoreTerm(term: "B200", definition: "Next-gen NVIDIA GPU", context: "Successor to H100")
                ]
            ),
            depth: .standard
        )
        .padding()
    }
}

#Preview("Brief Depth") {
    ScrollView {
        EnrichmentSection(
            enrichment: EnrichmentData(
                summary: "NVIDIA's latest earnings beat analyst expectations, driven by unprecedented demand for AI training chips.",
                keyInsight: "Data center revenue now accounts for 80% of NVIDIA's total revenue, a structural shift from gaming.",
                keyTakeaways: [
                    "Revenue grew 122% year-over-year",
                    "H100 supply constraints are easing",
                    "B200 pre-orders exceed H100 launch levels"
                ],
                suggestedActions: [
                    "Review portfolio AI chip exposure",
                    "Monitor AMD MI300X competitive response"
                ],
                learnMoreTerms: [
                    LearnMoreTerm(term: "H100", definition: "NVIDIA's data center GPU", context: "AI training"),
                    LearnMoreTerm(term: "B200", definition: "Next-gen NVIDIA GPU", context: "Successor to H100")
                ]
            ),
            depth: .brief
        )
        .padding()
    }
}

#Preview("Deep Depth") {
    ScrollView {
        EnrichmentSection(
            enrichment: EnrichmentData(
                summary: "NVIDIA's latest earnings beat analyst expectations, driven by unprecedented demand for AI training chips.",
                keyInsight: "Data center revenue now accounts for 80% of NVIDIA's total revenue, a structural shift from gaming.",
                keyTakeaways: [
                    "Revenue grew 122% year-over-year",
                    "H100 supply constraints are easing",
                    "B200 pre-orders exceed H100 launch levels"
                ],
                suggestedActions: [
                    "Review portfolio AI chip exposure",
                    "Monitor AMD MI300X competitive response"
                ],
                learnMoreTerms: [
                    LearnMoreTerm(term: "H100", definition: "NVIDIA's data center GPU", context: "AI training"),
                    LearnMoreTerm(term: "B200", definition: "Next-gen NVIDIA GPU", context: "Successor to H100")
                ]
            ),
            depth: .deep
        )
        .padding()
    }
}
