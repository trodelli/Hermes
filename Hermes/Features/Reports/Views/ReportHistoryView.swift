//
//  ReportHistoryView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Report History View

/// Displays a list of previously generated reports.
///
/// Each row shows the report title, generation date, word count,
/// and estimated reading time. Tapping navigates to `ReportResultView`
/// for the full content. Supports swipe-to-delete.
///
/// Used as both an embedded section in `ReportsView` and a
/// standalone navigable list from the "See All" action.
///
/// - SeeAlso: `ReportsView` for embedding context
/// - SeeAlso: `ReportsViewModel` for data management
struct ReportHistoryView: View {
    let reports: [Report]
    let onSelect: (Report) -> Void
    let onDelete: (Report) -> Void

    var body: some View {
        if reports.isEmpty {
            emptyState
        } else {
            reportList
        }
    }

    // MARK: - Report List

    private var reportList: some View {
        LazyVStack(spacing: HermesDesign.Spacing.sm) {
            ForEach(reports, id: \.id) { report in
                ReportHistoryRow(report: report)
                    .onTapGesture { onSelect(report) }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            onDelete(report)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: HermesDesign.Spacing.md) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 32))
                .foregroundStyle(.tertiary)

            Text("No reports yet")
                .font(.hermesBodySmall)
                .foregroundStyle(.secondary)

            Text("Enter a topic above to generate your first executive intelligence report.")
                .font(.hermesCaption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, HermesDesign.Spacing.xxxl)
    }
}

// MARK: - Report History Row

/// A single row in the report history list.
private struct ReportHistoryRow: View {
    let report: Report

    var body: some View {
        HStack(spacing: HermesDesign.Spacing.md) {
            // Icon
            Image(systemName: "doc.text.fill")
                .font(.hermesBody)
                .foregroundStyle(Color.hermesAccent)
                .frame(width: 32, height: 32)

            // Content
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                Text(report.title)
                    .font(.hermesBodySmall.weight(.medium))
                    .lineLimit(2)

                HStack(spacing: HermesDesign.Spacing.sm) {
                    Text(report.formattedDate)
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)

                    Text("·")
                        .font(.hermesCaption)
                        .foregroundStyle(.tertiary)

                    Text("\(report.wordCount) words")
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)

                    Text("·")
                        .font(.hermesCaption)
                        .foregroundStyle(.tertiary)

                    Text(report.estimatedReadTime)
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
        }
        .padding(HermesDesign.Spacing.md)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(report.title), \(report.formattedDate), \(report.wordCount) words")
    }
}

// MARK: - Previews

#Preview {
    ReportHistoryView(
        reports: MockDataProvider.reports(),
        onSelect: { _ in },
        onDelete: { _ in }
    )
    .padding()
}
