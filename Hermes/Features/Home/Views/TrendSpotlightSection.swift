//
//  TrendSpotlightSection.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Trend Spotlight Section

/// Horizontal scrolling collection of expandable trend topic cards.
///
/// Each card displays a topic name, brief explainer, article count,
/// and sentiment indicator. Tapping a card expands it to reveal
/// associated articles. Tapping an article navigates to the Trends view.
///
/// - SeeAlso: UI/UX Design Document §9.1.5 — Trend Spotlight
/// - SeeAlso: `TrendTopic` for the lightweight data model
struct TrendSpotlightSection: View {

    // MARK: - Properties

    let topics: [TrendTopic]
    var onSeeAll: (() -> Void)? = nil
    var onTrendTapped: ((TrendTopic) -> Void)? = nil
    var onArticleTapped: ((UUID) -> Void)? = nil

    // MARK: - State

    @State private var expandedTopicID: UUID? = nil

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            SectionHeader(
                title: "Trend Spotlight",
                subtitle: "Emerging themes",
                action: onSeeAll
            )

            if topics.isEmpty {
                emptyState
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: HermesDesign.Spacing.cardGap) {
                        ForEach(topics) { topic in
                            trendCard(topic)
                        }
                    }
                    .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                }
            }
        }
        .accessibilityIdentifier(AccessibilityID.Home.trendSpotlightSection)
    }

    // MARK: - Trend Card

    @ViewBuilder
    private func trendCard(_ topic: TrendTopic) -> some View {
        let isExpanded = expandedTopicID == topic.id

        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            // Top row: Category badge + sentiment
            HStack {
                // Category badge
                Text(topic.category)
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(sentimentColor(topic.sentiment))
                    .padding(.horizontal, HermesDesign.Spacing.xs)
                    .padding(.vertical, 2)
                    .background(
                        Capsule().fill(sentimentColor(topic.sentiment).opacity(0.12))
                    )

                Spacer()

                sentimentBadge(topic.sentiment)
            }

            // Topic name + icon
            HStack(spacing: HermesDesign.Spacing.xs) {
                Image(systemName: topic.icon)
                    .font(.caption)
                    .foregroundStyle(sentimentColor(topic.sentiment))

                Text(topic.name)
                    .font(.hermesCaption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
            }

            // Description / explainer — always visible
            if let description = topic.description, !description.isEmpty {
                Text(description)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 2)
                    .fixedSize(horizontal: false, vertical: isExpanded)
            } else if let summary = topic.aiSummary, !summary.isEmpty {
                Text(summary)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 2)
            }

            // Expanded: associated articles list
            if isExpanded, !topic.associatedArticles.isEmpty {
                Divider()
                    .padding(.vertical, HermesDesign.Spacing.xxs)

                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    Text("Related Articles")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.tertiary)
                        .textCase(.uppercase)
                        .tracking(0.5)

                    ForEach(topic.associatedArticles) { article in
                        Button {
                            HermesDesign.Haptic.light()
                            onArticleTapped?(article.id)
                        } label: {
                            HStack(spacing: HermesDesign.Spacing.xs) {
                                Image(systemName: "doc.text")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.tertiary)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(article.title)
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(.primary)
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)

                                    Text("\(article.sourceName) · \(article.ageDescription)")
                                        .font(.system(size: 9))
                                        .foregroundStyle(.tertiary)
                                }

                                Spacer(minLength: 0)

                                Image(systemName: "chevron.right")
                                    .font(.system(size: 8, weight: .semibold))
                                    .foregroundStyle(.quaternary)
                            }
                            .padding(.vertical, HermesDesign.Spacing.xxs)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Spacer(minLength: 0)

            // Footer: article count + expand/collapse chevron
            HStack {
                Text("\(topic.articleCount) articles")
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.tertiary)

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: sentimentArrow(topic.sentiment))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(sentimentColor(topic.sentiment))

                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
            }
        }
        .frame(width: isExpanded ? 260 : 180)
        .frame(minHeight: 150)
        .padding(HermesDesign.Spacing.md)
        .background {
            RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        }
        .overlay(alignment: .bottom) {
            RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [.clear, sentimentColor(topic.sentiment).opacity(0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .allowsHitTesting(false)
        }
        .overlay(
            RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous)
                .stroke(isExpanded ? sentimentColor(topic.sentiment).opacity(0.25) : .clear, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
        .hermesShadow(isExpanded ? HermesDesign.Elevation.cardHover : HermesDesign.Elevation.card)
        .contentShape(Rectangle())
        .onTapGesture {
            HermesDesign.Haptic.hermesTap()
            hermesWithAnimation(HermesDesign.Motion.spring) {
                if expandedTopicID == topic.id {
                    expandedTopicID = nil
                } else {
                    expandedTopicID = topic.id
                }
            }
        }
        .animation(HermesDesign.Motion.spring, value: isExpanded)
        .hermesAccessibleCard(
            AccessibilityID.Trends.trendCard(topic.name),
            label: "\(topic.name), \(topic.articleCount) articles, \(topic.category)",
            value: topic.sentiment,
            hint: isExpanded ? "Tap to collapse" : "Tap to expand and see related articles"
        )
    }

    // MARK: - Sentiment Badge

    @ViewBuilder
    private func sentimentBadge(_ sentiment: String) -> some View {
        Text(sentiment)
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(sentimentColor(sentiment))
            .padding(.horizontal, HermesDesign.Spacing.xs)
            .padding(.vertical, 2)
            .background(sentimentColor(sentiment).opacity(0.12))
            .clipShape(Capsule())
    }

    // MARK: - Helpers

    private func sentimentColor(_ sentiment: String) -> Color {
        switch sentiment.lowercased() {
        case "bullish": .green
        case "bearish": .red
        case "volatile": .orange
        default: .secondary
        }
    }

    private func sentimentArrow(_ sentiment: String) -> String {
        switch sentiment.lowercased() {
        case "bullish": "arrow.up.right"
        case "bearish": "arrow.down.right"
        case "volatile": "arrow.up.arrow.down"
        default: "arrow.right"
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: HermesDesign.Spacing.md) {
            Image(systemName: "sparkles")
                .font(.title)
                .foregroundStyle(.quaternary)

            Text("No trending topics yet")
                .font(.hermesCaption)
                .foregroundStyle(.secondary)

            Text("Trends will emerge as content is analyzed.")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, HermesDesign.Spacing.xxl)
        .hermesCard()
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }
}

// MARK: - Previews

#Preview("With Topics") {
    ScrollView {
        TrendSpotlightSection(topics: [
            TrendTopic(
                name: "AI Regulation",
                articleCount: 12,
                sentiment: "Volatile",
                icon: "exclamationmark.triangle",
                description: "Governments worldwide are racing to establish AI governance frameworks as capabilities advance rapidly.",
                associatedArticles: [
                    TrendArticleRef(id: UUID(), title: "EU AI Act Enforcement Begins", sourceName: "Reuters", ageDescription: "2h ago"),
                    TrendArticleRef(id: UUID(), title: "US Senate Proposes New AI Safety Bill", sourceName: "TechCrunch", ageDescription: "4h ago"),
                ]
            ),
            TrendTopic(
                name: "Rate Decisions",
                articleCount: 8,
                sentiment: "Bearish",
                icon: "chart.line.downtrend.xyaxis",
                description: "Central banks signal cautious approach to rate cuts amid persistent inflation concerns."
            ),
            TrendTopic(
                name: "Enterprise AI",
                articleCount: 22,
                sentiment: "Bullish",
                icon: "sparkles",
                description: "Enterprise adoption of AI agents accelerates as companies report measurable productivity gains."
            ),
        ])
    }
}

#Preview("Empty") {
    ScrollView {
        TrendSpotlightSection(topics: [])
    }
}
