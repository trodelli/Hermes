//
//  DealDetailView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI
import SwiftData

// MARK: - Deal Detail View

/// Detailed view for a single M&A deal.
///
/// Shows deal parties, value, timeline, status, and AI-generated
/// analysis contextualised to the user's industry persona.
///
/// - SeeAlso: UI/UX Design Document §12.3 — M&A Deals
/// - SeeAlso: `MADeal` for the data model
struct DealDetailView: View {

    // MARK: - Properties

    let deal: MADeal
    @State private var isLoadingAnalysis = false
    @State private var aiAnalysis: String?

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.sectionSpacing) {
                // Deal header
                dealHeader

                // Deal details grid
                detailsGrid

                // AI Analysis
                analysisSection

                Spacer()
                    .frame(height: HermesDesign.Spacing.huge)
            }
        }
        .navigationTitle("Deal Details")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadAnalysis()
        }
    }

    // MARK: - Deal Header

    private var dealHeader: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            // Acquirer → Target
            HStack(spacing: HermesDesign.Spacing.sm) {
                Text(deal.acquirerName)
                    .font(.hermesHeadline)
                    .foregroundStyle(.primary)

                Image(systemName: "arrow.right")
                    .font(.body)
                    .foregroundStyle(.secondary)

                Text(deal.targetName)
                    .font(.hermesHeadline)
                    .foregroundStyle(.primary)
            }

            // Value + Status
            HStack(spacing: HermesDesign.Spacing.md) {
                Text(deal.formattedValue)
                    .font(.system(size: 28, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)

                HStack(spacing: HermesDesign.Spacing.xxs) {
                    Image(systemName: deal.status.icon)
                    Text(deal.status.displayName)
                        .fontWeight(.semibold)
                }
                .font(.hermesBodySmall)
                .foregroundStyle(deal.status.color)
                .padding(.horizontal, HermesDesign.Spacing.sm)
                .padding(.vertical, HermesDesign.Spacing.xxs)
                .background(deal.status.color.opacity(0.12))
                .clipShape(Capsule())
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    // MARK: - Details Grid

    private var detailsGrid: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            SectionHeader(title: "Deal Information")

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: HermesDesign.Spacing.md) {
                detailCard("Announced", value: formattedDate)
                detailCard("Sector", value: deal.industrySector)
                detailCard("Relevance", value: deal.relevanceLabel)
                detailCard("Status", value: deal.status.displayName)
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    // MARK: - AI Analysis

    private var analysisSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            SectionHeader(title: "AI Analysis")

            if isLoadingAnalysis {
                VStack(spacing: HermesDesign.Spacing.md) {
                    ProgressView()
                        .tint(Color.hermesAccent)
                    Text("Analysing deal implications…")
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, HermesDesign.Spacing.xl)
                .padding(.horizontal, HermesDesign.Spacing.cardPadding)
                .background(Color.hermesAccent.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
            } else if let analysis = aiAnalysis ?? deal.aiAnalysis {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
                    Label("AI Analysis", systemImage: "sparkles")
                        .font(.hermesCaption)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.hermesAccent)

                    Text(analysis)
                        .font(.hermesBodySmall)
                        .foregroundStyle(.primary)
                }
                .padding(HermesDesign.Spacing.cardPadding)
                .background(Color.hermesAccent.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
            } else {
                Text("Analysis unavailable")
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.tertiary)
                    .padding(HermesDesign.Spacing.cardPadding)
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    // MARK: - Helpers

    private func detailCard(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
            Text(title)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.hermesBodySmall)
                .fontWeight(.medium)
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(HermesDesign.Spacing.md)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.small, style: .continuous))
    }

    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: deal.announcedDate)
    }

    private func loadAnalysis() async {
        guard deal.aiAnalysis == nil else { return }
        isLoadingAnalysis = true
        // Mock analysis — will integrate with ClaudeService in Phase 11
        try? await Task.sleep(for: .milliseconds(600))
        aiAnalysis = """
        The \(deal.formattedValue) acquisition of \(deal.targetName) by \
        \(deal.acquirerName) represents a significant move in the \
        \(deal.industrySector) sector. \
        \(deal.status == .pending ? "Regulatory approval is still pending, with an expected timeline of 3-6 months." : "The deal has been \(deal.status.displayName.lowercased()).") \
        This transaction could reshape competitive dynamics in \
        \(deal.industrySector), particularly for companies operating \
        in adjacent markets.
        """
        isLoadingAnalysis = false
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        DealDetailView(
            deal: MockDataProvider.maDeals().first!
        )
    }
}
