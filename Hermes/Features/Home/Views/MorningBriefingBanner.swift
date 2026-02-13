//
//  MorningBriefingBanner.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Morning Briefing Data

/// Structured data for the morning briefing banner.
///
/// Populated from the Claude-generated briefing response.
/// All fields are plain strings to decouple the view from
/// the raw API response format.
struct MorningBriefing: Sendable {
    let greeting: String
    let date: String
    let executiveSummary: String
    let themes: [Theme]
    let strategicOutlook: String

    struct Theme: Identifiable, Sendable {
        let id = UUID()
        let name: String
        let summary: String
        let sentiment: String
    }
}

// MARK: - Morning Briefing Banner

/// Animated banner displaying the personalized morning briefing.
///
/// Supports two states:
/// - **Collapsed:** Greeting, date, and a one-line summary teaser.
/// - **Expanded:** Full executive summary, themed breakdowns, and outlook.
///
/// Uses spring animation for expand/collapse transitions and a
/// gradient background featuring the HermesAmber accent.
///
/// - SeeAlso: UI/UX Design Document §9.1 — Morning Briefing
/// - SeeAlso: `BriefingPrompt` for the AI generation template
struct MorningBriefingBanner: View {

    // MARK: - Properties

    let briefing: MorningBriefing?
    let isLoading: Bool

    /// Callback when the user taps the "Listen" button.
    var onListen: ((MorningBriefing) -> Void)?

    // MARK: - State

    @State private var isExpanded = false

    // MARK: - Body

    var body: some View {
        if isLoading {
            loadingState
        } else if let briefing {
            briefingContent(briefing)
        }
    }

    // MARK: - Briefing Content

    @ViewBuilder
    private func briefingContent(_ briefing: MorningBriefing) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Collapsed: always visible
            collapsedHeader(briefing)

            // Expanded: animated reveal
            if isExpanded {
                expandedContent(briefing)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(briefingGradient)
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.large, style: .continuous))
        .hermesShadow(HermesDesign.Elevation.cardHover)
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        .contentShape(Rectangle())
        .onTapGesture {
            hermesWithAnimation(HermesDesign.Motion.spring) {
                isExpanded.toggle()
            }
            HermesDesign.Haptic.light()
        }
        .accessibilityIdentifier(AccessibilityID.Home.morningBriefingBanner)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Morning Briefing: \(briefing.greeting), \(briefing.date)")
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
        .accessibilityHint(isExpanded ? "Tap to collapse" : "Tap to expand briefing")
        .accessibilityAddTraits(.isButton)
    }

    // MARK: - Collapsed Header

    @ViewBuilder
    private func collapsedHeader(_ briefing: MorningBriefing) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            HStack {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                    Text(briefing.greeting)
                        .font(.hermesHeadline)
                        .foregroundStyle(.white)

                    Text(briefing.date)
                        .font(.hermesCaption)
                        .foregroundStyle(.white.opacity(0.7))
                }

                Spacer()

                // Listen button
                if let onListen, let briefing = self.briefing {
                    Button {
                        onListen(briefing)
                    } label: {
                        HStack(spacing: HermesDesign.Spacing.xxs) {
                            Image(systemName: "headphones")
                                .font(.caption)
                            Text("Listen")
                                .font(.hermesCaptionSmall)
                                .fontWeight(.medium)
                        }
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, HermesDesign.Spacing.sm)
                        .padding(.vertical, HermesDesign.Spacing.xs)
                        .background(.white.opacity(0.2))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .hermesAccessibleButton(
                        "home_briefing_listen_button",
                        label: "Listen to briefing",
                        hint: "Plays an audio version of the morning briefing"
                    )
                }

                Image(systemName: isExpanded ? "chevron.up.circle.fill" : "chevron.down.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.8))
                    .contentTransition(.symbolEffect(.replace))
            }

            Text(cleanMarkdown(briefing.executiveSummary))
                .font(.hermesBodySmall)
                .foregroundStyle(.white.opacity(0.9))
                .lineLimit(isExpanded ? nil : 2)
        }
    }

    // MARK: - Expanded Content

    @ViewBuilder
    private func expandedContent(_ briefing: MorningBriefing) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            Divider()
                .background(.white.opacity(0.3))
                .padding(.vertical, HermesDesign.Spacing.sm)

            // Themes
            if !briefing.themes.isEmpty {
                Text("Key Themes")
                    .font(.hermesCaptionSmall)
                    .textCase(.uppercase)
                    .foregroundStyle(.white.opacity(0.6))
                    .tracking(1)

                ForEach(briefing.themes) { theme in
                    themeRow(theme)
                }
            }

            // Strategic Outlook
            if !briefing.strategicOutlook.isEmpty {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    Text("Strategic Outlook")
                        .font(.hermesCaptionSmall)
                        .textCase(.uppercase)
                        .foregroundStyle(.white.opacity(0.6))
                        .tracking(1)

                    Text(cleanMarkdown(briefing.strategicOutlook))
                        .font(.hermesCaption)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
        }
    }

    // MARK: - Theme Row

    @ViewBuilder
    private func themeRow(_ theme: MorningBriefing.Theme) -> some View {
        HStack(alignment: .top, spacing: HermesDesign.Spacing.sm) {
            sentimentIndicator(theme.sentiment)

            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                Text(cleanMarkdown(theme.name))
                    .font(.hermesCaption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)

                Text(cleanMarkdown(theme.summary))
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(2)
            }
        }
    }

    // MARK: - Sentiment Indicator

    @ViewBuilder
    private func sentimentIndicator(_ sentiment: String) -> some View {
        let (icon, color) = sentimentVisual(sentiment)
        Image(systemName: icon)
            .font(.caption)
            .foregroundStyle(color)
            .frame(width: 16, height: 16)
    }

    private func sentimentVisual(_ sentiment: String) -> (String, Color) {
        switch sentiment.lowercased() {
        case "bullish": ("arrow.up.right", .green)
        case "bearish": ("arrow.down.right", .red)
        case "volatile": ("bolt.fill", .orange)
        default: ("minus", .white.opacity(0.6))
        }
    }

    // MARK: - Gradient

    private var briefingGradient: some ShapeStyle {
        LinearGradient(
            colors: [
                Color("HermesAmber").opacity(0.85),
                Color("HermesAmber").opacity(0.6),
                Color(.systemBackground).opacity(0.1)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // MARK: - Markdown Cleaning

    /// Converts a markdown string to an `AttributedString` for SwiftUI `Text`.
    ///
    /// Handles bold (`**text**`) and italic (`*text*`) markers from
    /// Claude-generated content. Falls back to a plain-text version
    /// with markdown markers stripped if parsing fails.
    private func cleanMarkdown(_ raw: String) -> AttributedString {
        // Try SwiftUI's native markdown parsing first
        if let attributed = try? AttributedString(markdown: raw, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)) {
            return attributed
        }
        // Fallback: strip common markdown markers
        let cleaned = raw
            .replacingOccurrences(of: "**", with: "")
            .replacingOccurrences(of: "__", with: "")
            .replacingOccurrences(of: "~~", with: "")
        return AttributedString(cleaned)
    }

    // MARK: - Loading State

    private var loadingState: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            HStack {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.secondary.opacity(0.2))
                        .frame(width: 200, height: 20)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.secondary.opacity(0.15))
                        .frame(width: 120, height: 14)
                }
                Spacer()
            }

            RoundedRectangle(cornerRadius: 4)
                .fill(Color.secondary.opacity(0.15))
                .frame(height: 14)
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.secondary.opacity(0.12))
                .frame(width: 240, height: 14)
        }
        .hermesCard()
        .hermesRedacted(true)
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }
}

// MARK: - Previews

#Preview("Collapsed") {
    MorningBriefingBanner(
        briefing: .preview,
        isLoading: false
    )
}

#Preview("Loading") {
    MorningBriefingBanner(
        briefing: nil,
        isLoading: true
    )
}

// MARK: - Preview Data

extension MorningBriefing {
    /// Whether this briefing is the static preview/mock data.
    ///
    /// Used by `HomeViewModel` to detect stale Tier 0 preview briefings
    /// that should be replaced when the tier upgrades above 0.
    var isPreview: Bool {
        executiveSummary.hasPrefix("Markets are poised for a volatile week ahead")
    }

    static var preview: MorningBriefing {
        MorningBriefing(
            greeting: BriefingSession.current.greeting,
            date: Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day().year()),
            executiveSummary: "Markets are poised for a volatile week ahead as the Federal Reserve signals potential rate adjustments. AI sector momentum continues with NVIDIA earnings exceeding expectations.",
            themes: [
                Theme(
                    name: "Fed Policy Shift",
                    summary: "Mixed economic data creates uncertainty around the March rate decision.",
                    sentiment: "Volatile"
                ),
                Theme(
                    name: "AI Capex Acceleration",
                    summary: "Enterprise AI spending entering operational phase, driving data center demand.",
                    sentiment: "Bullish"
                ),
                Theme(
                    name: "EU Regulatory Pressure",
                    summary: "New antitrust investigations targeting tech platform AI integrations.",
                    sentiment: "Bearish"
                )
            ],
            strategicOutlook: "Watch for Fed commentary mid-week. AI infrastructure plays remain strong; regulatory risk is a medium-term concern for platform companies."
        )
    }
}
