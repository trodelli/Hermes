//
//  Report.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 - Added isSaved property for report bookmarking.
//  Updated on 12/02/2026 — Added schema-level defaults for migration safety.
//
//

import Foundation
import SwiftData

// MARK: - Report Status

/// The lifecycle state of a generated report.
enum ReportStatus: String, Codable, Sendable {
    case generating
    case completed
    case failed
    case cancelled
}

// MARK: - Report

/// A persisted AI-generated executive intelligence report.
///
/// Reports are created on-demand by the user, generated via
/// Claude streaming API, and stored permanently in SwiftData.
/// Unlike cached content, reports are never auto-evicted —
/// the user manages their report library directly.
///
/// The `content` field stores the full report as Markdown,
/// which is rendered in `ReportResultView` and exported as PDF.
///
/// - SeeAlso: `ReportsViewModel` for generation orchestration
/// - SeeAlso: `ReportPrompt` for the RAG prompt template
/// - SeeAlso: Technical Architecture Document §5, §9.3
@Model
final class Report {

    // MARK: Identity

    @Attribute(.unique) var id: UUID = UUID()
    var topic: String = ""

    // MARK: Content

    /// Full Markdown content of the generated report.
    var content: String = ""

    /// Total word count of the generated content.
    var wordCount: Int = 0

    // MARK: Metadata

    /// When the report was generated.
    var generatedAt: Date = Date.now

    /// Report lifecycle status.
    var statusRaw: String = "generating"

    /// Output tokens consumed during generation.
    var tokenUsage: Int = 0

    /// Claude model version used for generation.
    var modelVersion: String = "claude-sonnet-4-20250514"

    // MARK: User State

    /// Whether the user has bookmarked this report.
    var isSaved: Bool = false

    // MARK: Initialization

    init(
        id: UUID = UUID(),
        topic: String,
        content: String = "",
        wordCount: Int = 0,
        generatedAt: Date = .now,
        status: ReportStatus = .generating,
        tokenUsage: Int = 0,
        modelVersion: String = "claude-sonnet-4-20250514",
        isSaved: Bool = false
    ) {
        self.id = id
        self.topic = topic
        self.content = content
        self.wordCount = wordCount
        self.generatedAt = generatedAt
        self.statusRaw = status.rawValue
        self.tokenUsage = tokenUsage
        self.modelVersion = modelVersion
        self.isSaved = isSaved
    }
}

// MARK: - Computed Properties

extension Report {

    /// Typed status from raw storage.
    nonisolated var status: ReportStatus {
        ReportStatus(rawValue: statusRaw) ?? .generating
    }

    /// Formatted generation date for display.
    nonisolated var formattedDate: String {
        generatedAt.formatted(date: .abbreviated, time: .omitted)
    }

    /// Estimated reading time based on word count (200 wpm average).
    nonisolated var estimatedReadTime: String {
        let minutes = max(1, wordCount / 200)
        return "\(minutes) min read"
    }

    /// Report title extracted from the first Markdown heading.
    /// Falls back to the topic if no heading is found.
    nonisolated var title: String {
        if let firstLine = content.split(separator: "\n", maxSplits: 1).first,
           firstLine.hasPrefix("# ") {
            return String(firstLine.dropFirst(2))
        }
        return topic
    }

    /// Whether the report has completed generation successfully.
    nonisolated var isCompleted: Bool {
        status == .completed
    }

    /// Calculates word count from the current content.
    nonisolated var calculatedWordCount: Int {
        content.split { $0.isWhitespace || $0.isNewline }.count
    }
}
