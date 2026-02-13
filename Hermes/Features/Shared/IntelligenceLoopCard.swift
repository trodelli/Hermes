//
//  IntelligenceLoopCard.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Intelligence Loop Card

/// Overlay card displaying an AI-generated term explanation.
///
/// Part of the "Learn More" intelligence loop — appears when a
/// user taps a highlighted term in enriched content. Supports
/// nested exploration of related terms up to 3 levels deep.
///
/// Visual design:
/// - Rounded card with accent border and overlay shadow
/// - Spring animation on appearance
/// - Level indicator showing exploration depth
/// - Related terms as tappable chips for nested exploration
///
/// - SeeAlso: `IntelligenceLoopViewModel` for state management
/// - SeeAlso: `EnrichmentSection` for the triggering interaction
/// - SeeAlso: UI/UX Design Document §16.2
struct IntelligenceLoopCard: View {

    // MARK: - Properties

    @Bindable var viewModel: IntelligenceLoopViewModel

    /// The article context passed through for nested exploration.
    let articleContext: String

    // MARK: - State

    @State private var appeared = false

    // MARK: - Body

    var body: some View {
        if viewModel.isActive || viewModel.isLoading {
            ZStack {
                // Dimming background
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                    .onTapGesture {
                        hermesWithAnimation(HermesDesign.Motion.spring) {
                            viewModel.dismiss()
                        }
                    }

                // Card content
                cardContent
                    .padding(.horizontal, HermesDesign.Spacing.lg)
                    .scaleEffect(appeared ? 1.0 : 0.9)
                    .opacity(appeared ? 1.0 : 0)
            }
            .transition(.opacity)
            .onAppear {
                hermesWithAnimation(HermesDesign.Motion.spring) {
                    appeared = true
                }
            }
            .onDisappear {
                appeared = false
            }
        }
    }

    // MARK: - Card Content

    @ViewBuilder
    private var cardContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            cardHeader

            Divider()
                .padding(.horizontal, HermesDesign.Spacing.cardPadding)

            if viewModel.isLoading {
                loadingContent
            } else if let entry = viewModel.currentEntry {
                explainerContent(entry)
            } else if let error = viewModel.errorMessage {
                errorContent(error)
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.large, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: HermesDesign.Radius.large, style: .continuous)
                .strokeBorder(Color.hermesAccent.opacity(0.4), lineWidth: 1)
        )
        .hermesShadow(HermesDesign.Elevation.overlay)
    }

    // MARK: - Card Header

    private var cardHeader: some View {
        HStack {
            // Back button (when nested)
            if viewModel.currentLevel > 1 {
                Button {
                    hermesWithAnimation(HermesDesign.Motion.spring) {
                        viewModel.goBack()
                    }
                } label: {
                    Image(systemName: "chevron.left.circle.fill")
                        .font(.title3)
                        .foregroundStyle(Color.hermesAccent)
                }
            }

            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                // Term name
                Text(viewModel.currentEntry?.term.term ?? "Loading…")
                    .font(.hermesSubheadline)
                    .foregroundStyle(.primary)

                // Level indicator
                Text(levelLabel)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Close button
            Button {
                hermesWithAnimation(HermesDesign.Motion.spring) {
                    viewModel.dismiss()
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(HermesDesign.Spacing.cardPadding)
    }

    // MARK: - Level Label

    private var levelLabel: String {
        let level = viewModel.currentLevel
        let maxLevel = 3
        return "Exploration \(level) of \(maxLevel)"
    }

    // MARK: - Explainer Content

    @ViewBuilder
    private func explainerContent(_ entry: ExplainerEntry) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
                // Explanation
                sectionView(
                    title: "Explanation",
                    icon: "lightbulb.fill",
                    content: entry.result.explanation
                )

                // Relevance
                sectionView(
                    title: "Relevance",
                    icon: "link",
                    content: entry.result.relevance
                )

                // Industry Implication
                if let implication = entry.result.industryImplication, !implication.isEmpty {
                    sectionView(
                        title: "Industry Implication",
                        icon: "building.2.fill",
                        content: implication
                    )
                }

                // Related Terms
                if !entry.result.relatedTerms.isEmpty && viewModel.canGoDeeper {
                    relatedTermsSection(entry.result.relatedTerms)
                }
            }
            .padding(HermesDesign.Spacing.cardPadding)
        }
        .frame(maxHeight: 400)
    }

    // MARK: - Section View

    @ViewBuilder
    private func sectionView(title: String, icon: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            Label(title, systemImage: icon)
                .font(.hermesCaptionSmall)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            Text(content)
                .font(.hermesBodySmall)
                .foregroundStyle(.primary)
        }
    }

    // MARK: - Related Terms

    @ViewBuilder
    private func relatedTermsSection(_ terms: [String]) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            Label("Explore Further", systemImage: "arrow.triangle.branch")
                .font(.hermesCaptionSmall)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            FlowLayout(spacing: HermesDesign.Spacing.xs) {
                ForEach(terms, id: \.self) { term in
                    Button {
                        Task {
                            await viewModel.exploreRelatedTerm(term)
                        }
                    } label: {
                        HStack(spacing: HermesDesign.Spacing.xxs) {
                            Image(systemName: "sparkle")
                                .font(.caption2)
                            Text(term)
                                .font(.hermesCaptionSmall)
                                .fontWeight(.medium)
                        }
                        .foregroundStyle(Color.hermesAccent)
                        .padding(.horizontal, HermesDesign.Spacing.sm)
                        .padding(.vertical, HermesDesign.Spacing.xs)
                        .background(Color.hermesAccent.opacity(0.12))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Loading Content

    private var loadingContent: some View {
        VStack(spacing: HermesDesign.Spacing.md) {
            ProgressView()
                .controlSize(.regular)

            Text("Hermes is generating an explanation…")
                .font(.hermesCaption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(HermesDesign.Spacing.xxl)
    }

    // MARK: - Error Content

    @ViewBuilder
    private func errorContent(_ message: String) -> some View {
        VStack(spacing: HermesDesign.Spacing.md) {
            Image(systemName: "exclamationmark.triangle")
                .font(.title2)
                .foregroundStyle(.orange)

            Text(message)
                .font(.hermesBodySmall)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(HermesDesign.Spacing.xxl)
    }
}

// MARK: - Previews

#Preview("With Explainer") {
    IntelligenceLoopCard(
        viewModel: {
            let vm = IntelligenceLoopViewModel()
            return vm
        }(),
        articleContext: "NVIDIA reported record earnings..."
    )
}
