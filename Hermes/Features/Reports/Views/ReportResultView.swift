//
//  ReportResultView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 - Comprehensive improvements: title dedup via
//  stripFirstHeading, Key Takeaways bold/citation cleanup, source
//  reference stripping. Restructured toolbar: Listen + Share in top bar,
//  Bookmark in bottom action bar. Removed broken Export PDF action.
//

import SwiftUI

// MARK: - Report Result View

/// Full display of a completed executive intelligence report.
///
/// Shows the rendered markdown content with a metadata header
/// (topic, date, word count, reading time). Key Takeaways are
/// extracted from numbered/bulleted items.
///
/// **Toolbar** (top-right): Listen, Share, More menu (Copy, Delete).
/// **Action bar** (bottom): Bookmark — consistent with the
/// `ContentActionBar` pattern used across Home, News, and Trends.
///
/// The first `# ` heading in the markdown is stripped via
/// `stripFirstHeading` to avoid duplicating the title already
/// shown in the metadata header.
///
/// - SeeAlso: `ReportsViewModel` for generation and bookmark logic
/// - SeeAlso: `MarkdownContentView` for content rendering
/// - SeeAlso: `Report` for the data model
struct ReportResultView: View {
    let report: Report
    let onDelete: (Report) -> Void
    let onToggleSaved: (Report) -> Void

    @State private var showDeleteConfirmation = false
    @Environment(\.dismiss) private var dismiss
    @Environment(VoiceBriefingService.self) private var voiceService

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xl) {

                // MARK: Metadata Header
                metadataHeader

                Divider()

                // MARK: Key Takeaways
                if !keyTakeaways.isEmpty {
                    keyTakeawaysSection
                    Divider()
                }

                // MARK: Report Content
                reportContent

                // MARK: Action Bar — Bookmark
                reportActionBar
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            .padding(.vertical, HermesDesign.Spacing.lg)
        }
        .navigationTitle("Report")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarActions }
        .confirmationDialog(
            "Delete Report",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                onDelete(report)
                dismiss()
            }
        } message: {
            Text("This report will be permanently deleted. This action cannot be undone.")
        }
    }

    // MARK: - Metadata Header

    private var metadataHeader: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            Text(report.topic)
                .font(.hermesCaption)
                .foregroundStyle(Color.hermesAccent)
                .textCase(.uppercase)

            Text(report.title)
                .font(.hermesDisplayMedium)

            HStack(spacing: HermesDesign.Spacing.md) {
                Label(report.formattedDate, systemImage: "calendar")
                Label("\(report.wordCount) words", systemImage: "text.word.spacing")
                Label(report.estimatedReadTime, systemImage: "clock")
            }
            .font(.hermesCaption)
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Report Content

    /// Renders the report body with `stripFirstHeading: true` to avoid
    /// duplicating the title already shown in the metadata header.
    private var reportContent: some View {
        MarkdownContentView(
            markdown: report.content,
            stripFirstHeading: true
        )
        .tint(Color.hermesAccent)
    }

    // MARK: - Key Takeaways

    /// Extracts the first 5 substantive bullet/numbered items as key takeaways.
    ///
    /// Handles: `- `, `• `, `* `, `► `, `1. `, `1) ` prefixes.
    /// Strips bold markers, source citations `[Source: X]`, and
    /// bracketed references `[1]`, `[3, 7]`.
    private var keyTakeaways: [String] {
        let bulletPattern = #/^(\d+[\.\)]\s+|[-•*►▸◦–]\s+)/#

        let lines = report.content.components(separatedBy: "\n")
        var takeaways: [String] = []

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Only lines that start with a bullet/number pattern
            guard trimmed.contains(bulletPattern) else { continue }

            // Strip the bullet prefix
            var cleaned = trimmed.replacing(bulletPattern, with: "")
                .trimmingCharacters(in: .whitespaces)

            // Strip ALL bold markers: **text** → text
            cleaned = cleaned.replacingOccurrences(
                of: #"\*\*(.+?)\*\*"#,
                with: "$1",
                options: .regularExpression
            )

            // Strip [Source: X] citations
            cleaned = cleaned.replacingOccurrences(
                of: #"\[Source:\s*[^\]]+\]"#,
                with: "",
                options: .regularExpression
            )

            // Strip bracketed numeric references [1], [2, 3]
            cleaned = cleaned.replacingOccurrences(
                of: #"\[[\d,\s]+\]"#,
                with: "",
                options: .regularExpression
            )

            // Clean up double spaces
            cleaned = cleaned.replacingOccurrences(
                of: #"\s{2,}"#,
                with: " ",
                options: .regularExpression
            )
            .trimmingCharacters(in: .whitespaces)

            if !cleaned.isEmpty && cleaned.count > 10 {
                takeaways.append(cleaned)
            }
            if takeaways.count >= 5 { break }
        }
        return takeaways
    }

    private var keyTakeawaysSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            HStack(spacing: HermesDesign.Spacing.sm) {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(.yellow)
                Text("Key Takeaways")
                    .font(.hermesSubheadline)
                    .fontWeight(.semibold)
            }

            VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                ForEach(keyTakeaways, id: \.self) { takeaway in
                    HStack(alignment: .top, spacing: HermesDesign.Spacing.sm) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(Color.hermesAccent)
                            .padding(.top, 2)

                        Text(takeaway)
                            .font(.hermesBodySmall)
                            .foregroundStyle(.primary)
                    }
                }
            }
        }
        .padding(HermesDesign.Spacing.md)
        .background(Color.hermesAccent.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
    }

    // MARK: - Report Action Bar — Bookmark

    /// Bottom action bar with a single Bookmark action, consistent with the
    /// `ContentActionBar` pattern. Reports don't have external URLs, so
    /// Open/Share/Listen are handled in the toolbar instead.
    private var reportActionBar: some View {
        VStack(spacing: 0) {
            Divider()
                .padding(.bottom, HermesDesign.Spacing.md)

            HStack(spacing: HermesDesign.Spacing.sm) {
                Button {
                    HermesDesign.Haptic.light()
                    onToggleSaved(report)
                } label: {
                    HStack(spacing: HermesDesign.Spacing.xs) {
                        Image(systemName: report.isSaved ? "bookmark.fill" : "bookmark")
                            .font(.hermesCaption)
                        Text("Save")
                            .font(.hermesCaption)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, HermesDesign.Spacing.sm)
                    .foregroundStyle(
                        report.isSaved
                            ? AnyShapeStyle(Color.hermesAccent)
                            : AnyShapeStyle(.secondary)
                    )
                    .contentShape(Rectangle())
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.top, HermesDesign.Spacing.lg)
    }

    // MARK: - Toolbar

    /// Whether this report is currently being spoken.
    private var isPlayingThisReport: Bool {
        voiceService.currentContentTitle == report.title
            && (voiceService.isPlaying || voiceService.isPaused)
    }

    @ToolbarContentBuilder
    private var toolbarActions: some ToolbarContent {
        ToolbarItemGroup(placement: .primaryAction) {
            // Listen / Pause
            Button {
                HermesDesign.Haptic.light()
                if isPlayingThisReport {
                    if voiceService.isPlaying {
                        voiceService.pause()
                    } else {
                        voiceService.resume()
                    }
                } else {
                    let plainContent = MarkdownRenderer.plainText(report.content)
                    voiceService.speakText(plainContent, title: report.title)
                }
            } label: {
                Image(systemName: isPlayingThisReport && voiceService.isPlaying
                    ? "pause.circle.fill" : "speaker.wave.2.fill")
            }
            .accessibilityLabel(isPlayingThisReport ? "Pause" : "Listen")

            // Share — standard iOS share using ShareLink
            ShareLink(
                item: report.content,
                subject: Text(report.title),
                message: Text("Executive Intelligence Report: \(report.topic)")
            ) {
                Image(systemName: "square.and.arrow.up")
            }
            .accessibilityLabel("Share Report")

            // More Menu
            Menu {
                Button {
                    UIPasteboard.general.string = report.content
                    HermesDesign.Haptic.success()
                } label: {
                    Label("Copy Text", systemImage: "doc.on.doc")
                }

                Divider()

                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Label("Delete Report", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
    }
}


// MARK: - Previews

#Preview {
    NavigationStack {
        ReportResultView(
            report: MockDataProvider.reports()[0],
            onDelete: { _ in },
            onToggleSaved: { _ in }
        )
    }
    .environment(VoiceBriefingService())
}
