//
//  ReportsViewModel.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 - Fixed double finalization risk, empty content
//  guard, and premature modelContext release. Added report bookmark toggle.
//

import Foundation
import SwiftData
import UIKit
import CoreText
import os.log

// MARK: - Reports View Model

/// Orchestrates the Reports feature: topic suggestions, streaming
/// report generation via Claude, history management, and export.
///
/// Follows the `@Observable @MainActor` pattern established by
/// `MarketsViewModel` and other Hermes ViewModels. Manages the
/// full lifecycle from topic input through generation to persistence.
///
/// Key flows:
/// 1. **Browse** — Shows suggested topics and report history
/// 2. **Scope Preview** — Confirms topic before generation
/// 3. **Generate** — Streams content via `ClaudeService`
/// 4. **Review** — Displays completed report with export options
///
/// - SeeAlso: `ReportsView` for the presentation layer
/// - SeeAlso: `ReportPrompt` for the RAG prompt template
/// - SeeAlso: `AIServiceProtocol` for the streaming interface
@Observable
@MainActor
final class ReportsViewModel {

    // MARK: - State — Topic Input

    /// The current topic text entered by the user.
    var topicText: String = ""

    /// Suggested topics derived from persona interests.
    var suggestedTopics: [String] = []

    // MARK: - State — Report History

    /// Previously generated reports, sorted newest-first.
    var reports: [Report] = []

    // MARK: - State — Generation Flow

    /// Whether the scope preview sheet is visible.
    var showScopePreview: Bool = false

    /// Whether a report is actively being generated.
    var isGenerating: Bool = false

    /// Streamed markdown content accumulated during generation.
    var streamedContent: String = ""

    /// The completed report after generation finishes.
    var completedReport: Report?

    /// Error encountered during generation, if any.
    var generationError: String?

    /// Total output tokens consumed during current generation.
    var outputTokens: Int = 0

    // MARK: - State — Loading

    /// Whether initial data is being loaded.
    var isLoading: Bool = false

    // MARK: - Navigation

    /// Whether to navigate to the generation view.
    var showGeneration: Bool = false

    /// Whether to navigate to the result view.
    var showResult: Bool = false

    // MARK: - Private

    /// Active generation task handle for cancellation.
    private var generationTask: Task<Void, Never>?

    /// Reference to the model context for persistence.
    private var modelContext: ModelContext?

    // MARK: - Initialization

    init() {
        buildSuggestedTopics()
    }

    /// Loads report history from SwiftData.
    ///
    /// Called from the view's `.task` modifier on first appearance.
    /// Falls back to mock data when no persisted reports exist (Tier 0 only).
    func loadReports(modelContext: ModelContext, appState: AppState) {
        self.modelContext = modelContext
        isLoading = true

        do {
            var descriptor = FetchDescriptor<Report>(
                predicate: #Predicate { $0.statusRaw == "completed" },
                sortBy: [SortDescriptor(\.generatedAt, order: .reverse)]
            )
            descriptor.fetchLimit = 20

            let fetched = try modelContext.fetch(descriptor)

            if fetched.isEmpty {
                if appState.currentTier == .tier0 {
                    // Seed with mock data for Tier 0 preview experience
                    let mockReports = MockDataProvider.reports()
                    for report in mockReports {
                        modelContext.insert(report)
                    }
                    reports = mockReports
                    Logger.persistence.debug("Seeded \(mockReports.count) mock reports for Tier 0 preview")
                } else {
                    reports = []
                    // Empty state handled by the view — shows "Generate your first report" prompt
                }
            } else {
                reports = fetched
            }
        } catch {
            Logger.persistence.error("Failed to fetch reports: \(error.localizedDescription)")
            if appState.currentTier == .tier0 {
                reports = MockDataProvider.reports()
            } else {
                reports = []
            }
        }

        isLoading = false
    }

    // MARK: - Suggested Topics

    /// Builds persona-driven topic suggestions.
    ///
    /// These represent common executive intelligence queries
    /// relevant to the user's configured industry and interests.
    private func buildSuggestedTopics() {
        suggestedTopics = [
            "AI Regulation Landscape",
            "Enterprise SaaS Trends",
            "Semiconductor Supply Chain",
            "Cybersecurity Threat Intelligence",
            "Federal Reserve Policy Impact",
            "M&A Activity in Tech Sector",
            "Cloud Infrastructure Market",
            "ESG Investing Trends"
        ]
    }

    /// Sets the topic field to a suggested topic.
    func selectSuggestion(_ topic: String) {
        topicText = topic
        HermesDesign.Haptic.light()
    }

    // MARK: - Scope Preview

    /// Validates the topic and shows the scope preview sheet.
    func prepareGeneration() {
        guard !topicText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }
        showScopePreview = true
    }

    // MARK: - Report Generation

    /// Begins streaming report generation via Claude.
    ///
    /// Builds a RAG prompt with the user's topic, constructs
    /// the streaming call through `PromptManager` → `ClaudeService`,
    /// and accumulates chunks into `streamedContent` in real time.
    func startGeneration() {
        let topic = topicText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !topic.isEmpty else { return }

        showScopePreview = false
        isGenerating = true
        streamedContent = ""
        generationError = nil
        outputTokens = 0
        showGeneration = true

        generationTask = Task { [weak self] in
            guard let self else { return }

            do {
                // Gather context articles from cached content
                var contextArticles: [BriefingArticle] = []
                if let modelContext {
                    let cachedItems = self.gatherReportContext(topic: topic, modelContext: modelContext)
                    contextArticles = cachedItems.map { item in
                        BriefingArticle(
                            title: item.title,
                            sourceName: item.sourceName,
                            excerpt: item.rawExcerpt,
                            publishedAt: item.publishedAt
                        )
                    }
                    Logger.ai.debug("Gathered \(contextArticles.count) context articles for report on '\(topic)'")
                }

                // Build the report prompt
                let prompt = PromptManager.shared.buildPrompt(
                    template: .report(topic: topic, articles: contextArticles, marketSnapshot: nil),
                    depth: .standard
                )

                // Stream the response
                let stream = await ClaudeService.shared.stream(prompt: prompt)

                for try await chunk in stream {
                    guard !Task.isCancelled else { break }

                    streamedContent += chunk.text

                    if let usage = chunk.usage {
                        outputTokens = usage.outputTokens
                    }
                }

                // Finalize once after the stream completes (whether via
                // messageStop or natural end). The `isGenerating` guard
                // prevents duplicate finalization.
                if !Task.isCancelled && isGenerating {
                    finalizeReport(topic: topic)
                }
            } catch {
                if !Task.isCancelled {
                    generationError = error.localizedDescription
                    isGenerating = false
                    Logger.ai.error("Report generation failed: \(error.localizedDescription)")
                }
            }
        }
    }

    /// Cancels an in-progress report generation.
    func cancelGeneration() {
        generationTask?.cancel()
        generationTask = nil
        isGenerating = false
        showGeneration = false
        streamedContent = ""
        // Note: modelContext is NOT released here — it is owned by the
        // view's lifecycle and needed for subsequent operations (delete,
        // history fetch). It will be refreshed on next loadReports() call.
        HermesDesign.Haptic.medium()
        Logger.ai.info("Report generation cancelled by user")
    }

    /// Gathers context articles from cached ContentItems relevant to the report topic.
    ///
    /// Uses a multi-signal scoring approach:
    /// 1. **Full topic match** in title/excerpt (highest relevance)
    /// 2. **Keyword matches** in title (3 pts), excerpt (2 pts), content (1 pt)
    /// 3. **Fallback** to most recent items when no keyword matches found
    ///
    /// - Parameters:
    ///   - topic: The report topic to search for.
    ///   - modelContext: The SwiftData model context for querying cached content.
    /// - Returns: Up to 15 relevant ContentItem objects, scored and sorted.
    private func gatherReportContext(topic: String, modelContext: ModelContext) -> [ContentItem] {
        // Fetch a broad pool of recent content
        var descriptor = FetchDescriptor<ContentItem>(
            sortBy: [SortDescriptor(\.publishedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 200

        let allItems = (try? modelContext.fetch(descriptor)) ?? []
        guard !allItems.isEmpty else {
            Logger.ai.warning("No cached content items for report context")
            return []
        }

        // Extract keywords — keep 2+ character words to capture "AI", "M&A", "ESG"
        let topicLower = topic.lowercased()
        let stopWords: Set<String> = [
            "the", "a", "an", "and", "or", "but", "in", "on", "at", "to",
            "for", "of", "is", "by", "as", "it", "its", "no"
        ]
        let keywords = topicLower
            .components(separatedBy: .alphanumerics.inverted)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { $0.count >= 2 && !stopWords.contains($0) }

        // Score each item for relevance
        var scoredItems: [(item: ContentItem, score: Int)] = []

        for item in allItems {
            var score = 0
            let titleLower = item.title.lowercased()
            let excerptLower = item.rawExcerpt.lowercased()
            let contentLower = (item.rawContent ?? "").lowercased()

            // Full topic match — strongest signal
            if titleLower.contains(topicLower) {
                score += 10
            } else if excerptLower.contains(topicLower) {
                score += 5
            }

            // Keyword matches — title is most valuable
            for keyword in keywords {
                if titleLower.contains(keyword) {
                    score += 3
                }
                if excerptLower.contains(keyword) {
                    score += 2
                }
                if contentLower.contains(keyword) {
                    score += 1
                }
            }

            if score > 0 {
                scoredItems.append((item, score))
            }
        }

        // Sort by score (descending), then by date (newest first)
        let sorted = scoredItems
            .sorted { lhs, rhs in
                if lhs.score != rhs.score { return lhs.score > rhs.score }
                return lhs.item.publishedAt > rhs.item.publishedAt
            }
            .prefix(15)
            .map(\.item)

        // Fallback: if no matches, return the most recent items
        // so the report prompt has some grounding context
        if sorted.isEmpty {
            Logger.ai.info("No keyword matches for '\(topic)' — using \(min(10, allItems.count)) most recent items as fallback")
            return Array(allItems.prefix(10))
        }

        Logger.ai.info("Gathered \(sorted.count) scored context articles for report on '\(topic)'")
        return Array(sorted)
    }

    // MARK: - Finalization

    /// Persists the completed report and transitions to the result view.
    ///
    /// Guards against empty content — if the stream produced nothing,
    /// surfaces an error instead of persisting a blank report.
    private func finalizeReport(topic: String) {
        // Guard: don't persist a blank report
        guard !streamedContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            generationError = "Report generation completed but produced no content. Please try again."
            isGenerating = false
            Logger.ai.warning("Finalization aborted — streamedContent is empty for topic '\(topic)'")
            return
        }

        let report = Report(
            topic: topic,
            content: streamedContent,
            wordCount: streamedContent.split { $0.isWhitespace || $0.isNewline }.count,
            status: .completed,
            tokenUsage: outputTokens
        )

        // Persist to SwiftData
        if let modelContext {
            modelContext.insert(report)
            do {
                try modelContext.save()
                Logger.persistence.info("Report persisted: \(report.title)")
            } catch {
                Logger.persistence.error("Failed to persist report: \(error.localizedDescription)")
            }
        }

        // Update state
        completedReport = report
        reports.insert(report, at: 0)
        isGenerating = false
        showGeneration = false
        showResult = true
        topicText = ""

        HermesDesign.Haptic.success()
    }

    // MARK: - Report Management

    /// Deletes a report from history.
    func deleteReport(_ report: Report) {
        if let modelContext {
            modelContext.delete(report)
            do {
                try modelContext.save()
            } catch {
                Logger.persistence.error("Failed to delete report: \(error.localizedDescription)")
            }
        }
        reports.removeAll { $0.id == report.id }
        HermesDesign.Haptic.light()
    }

    /// Selects a report from history for viewing.
    func selectReport(_ report: Report) {
        completedReport = report
        showResult = true
    }

    /// Toggles the saved/bookmarked state of a report.
    func toggleSaved(_ report: Report) {
        report.isSaved.toggle()
        if let modelContext {
            do {
                try modelContext.save()
                Logger.persistence.info("Report '\(report.title)' \(report.isSaved ? "saved" : "unsaved")")
            } catch {
                Logger.persistence.error("Failed to toggle report saved state: \(error.localizedDescription)")
            }
        }
        HermesDesign.Haptic.light()
    }

    // MARK: - Export

    /// Generates PDF data from a report's markdown content.
    ///
    /// Renders an `NSAttributedString` from the markdown content
    /// into a paginated PDF document using Core Graphics.
    ///
    /// - Parameter report: The report to export.
    /// - Returns: The PDF file data.
    func exportPDF(for report: Report) -> Data {
        let pageWidth: CGFloat = 612   // US Letter
        let pageHeight: CGFloat = 792
        let margin: CGFloat = 54       // 0.75 inch margins

        let printableWidth = pageWidth - (margin * 2)
        let printableHeight = pageHeight - (margin * 2)

        // Build attributed string from markdown
        let attributedString: NSAttributedString
        if let attrStr = try? NSAttributedString(
            markdown: report.content,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            attributedString = attrStr
        } else {
            attributedString = NSAttributedString(string: report.content)
        }

        // Guard against empty content — produce a single-page PDF with placeholder
        guard attributedString.length > 0 else {
            Logger.ai.warning("PDF export attempted with empty report content")
            let renderer = UIGraphicsPDFRenderer(
                bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
            )
            return renderer.pdfData { context in
                context.beginPage()
                let placeholder = NSAttributedString(
                    string: "No content available.",
                    attributes: [.font: UIFont.systemFont(ofSize: 14)]
                )
                placeholder.draw(at: CGPoint(x: margin, y: margin))
            }
        }

        let renderer = UIGraphicsPDFRenderer(
            bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight)
        )

        let data = renderer.pdfData { context in
            let framesetter = CTFramesetterCreateWithAttributedString(attributedString as CFAttributedString)
            let textLength = CFIndex(attributedString.length)
            var currentIndex: CFIndex = 0
            let maxPages = 100  // Safety cap to prevent runaway rendering

            var pageCount = 0
            while currentIndex < textLength, pageCount < maxPages {
                context.beginPage()
                pageCount += 1

                let framePath = CGPath(
                    rect: CGRect(x: margin, y: margin, width: printableWidth, height: printableHeight),
                    transform: nil
                )

                let frameRange = CFRangeMake(currentIndex, 0) // 0 = typeset as much as fits
                let frame = CTFramesetterCreateFrame(framesetter, frameRange, framePath, nil)

                // Flip coordinate system for Core Text
                let cgContext = context.cgContext
                cgContext.saveGState()
                cgContext.translateBy(x: 0, y: pageHeight)
                cgContext.scaleBy(x: 1.0, y: -1.0)

                CTFrameDraw(frame, cgContext)
                cgContext.restoreGState()

                // Advance past the text that was actually drawn
                let visibleRange = CTFrameGetVisibleStringRange(frame)
                currentIndex += visibleRange.length

                if visibleRange.length == 0 {
                    break // Safety valve — avoid infinite loop
                }
            }
        }

        return data
    }
}
