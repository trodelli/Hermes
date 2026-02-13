//
//  ReportScopePreview.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 - Improved vertical spacing: scope items use
//  tighter layout so the content list is fully visible at .medium detent.
//  Bottom actions use safeAreaInset to guarantee they stay pinned without
//  stealing scroll space.
//

import SwiftUI

// MARK: - Report Scope Preview

/// Pre-generation confirmation sheet showing the report scope.
///
/// Presented as a `.medium` / `.large` detent sheet before generation begins.
/// Shows the topic, expected report sections, estimated length,
/// and provides Generate/Modify actions pinned at the bottom.
///
/// The bottom actions use `safeAreaInset` so they sit outside the
/// `ScrollView`'s layout, giving the scope content list maximum
/// vertical space even at the `.medium` detent.
///
/// - SeeAlso: `ReportsView` for sheet presentation
/// - SeeAlso: `ReportsViewModel.startGeneration()` for the generate action
struct ReportScopePreview: View {
    let topic: String
    let onGenerate: () -> Void
    let onModify: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {

                    // MARK: Topic Header
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                        Text("Report Topic")
                            .font(.hermesCaption)
                            .foregroundStyle(.secondary)

                        Text(topic)
                            .font(.hermesHeadline)
                    }

                    Divider()

                    // MARK: Scope Details
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                        Text("This report will cover:")
                            .font(.hermesBodySmall)
                            .foregroundStyle(.secondary)

                        ScopeItem(icon: "doc.text", label: "Executive Summary")
                        ScopeItem(icon: "chart.bar.xaxis", label: "Key Findings with source citations")
                        ScopeItem(icon: "chart.line.uptrend.xyaxis", label: "Market Correlation analysis")
                        ScopeItem(icon: "exclamationmark.shield", label: "Risk Assessment")
                        ScopeItem(icon: "checklist", label: "Recommended Actions")
                    }

                    // MARK: Estimates
                    HStack(spacing: HermesDesign.Spacing.xl) {
                        EstimateLabel(icon: "text.word.spacing", value: "1,200–2,000 words")
                        EstimateLabel(icon: "clock", value: "~30 seconds")
                    }
                    .padding(.top, HermesDesign.Spacing.xs)
                }
                .padding(.horizontal, HermesDesign.Spacing.xl)
                .padding(.top, HermesDesign.Spacing.lg)
                .padding(.bottom, HermesDesign.Spacing.md)
            }
            // Pinned bottom actions — outside the scroll area so they
            // don't compress the content list at .medium detent.
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: HermesDesign.Spacing.sm) {
                    Divider()

                    Button(action: onGenerate) {
                        Label("Generate Report", systemImage: "sparkles")
                            .font(.hermesBody.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, HermesDesign.Spacing.md)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Color.hermesAccent)

                    Button(action: onModify) {
                        Text("Modify Topic")
                            .font(.hermesBodySmall)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, HermesDesign.Spacing.xl)
                .padding(.bottom, HermesDesign.Spacing.md)
                .background(.regularMaterial)
            }
            .navigationTitle("Report Preview")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - Scope Item

/// A single scope line with an icon and label.
private struct ScopeItem: View {
    let icon: String
    let label: String

    var body: some View {
        HStack(spacing: HermesDesign.Spacing.md) {
            Image(systemName: icon)
                .font(.hermesCaption)
                .foregroundStyle(Color.hermesAccent)
                .frame(width: 20, alignment: .center)

            Text(label)
                .font(.hermesBodySmall)
        }
    }
}

// MARK: - Estimate Label

/// A compact estimate display (word count, time).
private struct EstimateLabel: View {
    let icon: String
    let value: String

    var body: some View {
        HStack(spacing: HermesDesign.Spacing.xs) {
            Image(systemName: icon)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)

            Text(value)
                .font(.hermesCaption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Previews

#Preview {
    Text("Background")
        .sheet(isPresented: .constant(true)) {
            ReportScopePreview(
                topic: "AI Regulation Landscape in 2026",
                onGenerate: {},
                onModify: {}
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
}
