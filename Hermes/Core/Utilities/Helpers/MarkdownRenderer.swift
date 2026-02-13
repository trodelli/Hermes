//
//  MarkdownRenderer.swift
//  Hermes
//
//  Created on 09/02/2026.
//  Updated on 09/02/2026 - Initial implementation for shared markdown rendering.
//
//  Purpose: Shared markdown-to-AttributedString converter with inline and block
//  rendering modes. Eliminates raw markdown artifacts in AI-generated content.
//

import Foundation
import SwiftUI

// MARK: - Markdown Renderer

/// Shared utility for converting markdown text to `AttributedString`.
///
/// Provides two rendering modes:
/// - **Inline**: For news enrichment — handles bold, italic, links.
///   Strips block-level syntax (headers, code blocks) and source citations.
/// - **Block**: For reports — full markdown rendering including headers,
///   lists, code blocks, and links.
///
/// All surfaces displaying AI-generated text should route through this utility
/// to ensure consistent, clean rendering without raw markdown artifacts.
enum MarkdownRenderer {

    // MARK: - Inline Mode

    /// Renders markdown for inline display (news enrichment, summaries).
    ///
    /// Handles: **bold**, *italic*, [links](url)
    /// Strips: ## headers, ``` code blocks, - lists, [Source: X] citations
    ///
    /// - Parameter text: Raw text potentially containing markdown.
    /// - Returns: An `AttributedString` suitable for inline display.
    static func inline(_ text: String) -> AttributedString {
        let cleaned = cleanForInline(text)

        // Try AttributedString with inline-only parsing
        if let attributed = try? AttributedString(
            markdown: cleaned,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return attributed
        }

        // Fallback: return plain text as AttributedString
        return AttributedString(cleaned)
    }

    // MARK: - Block Mode

    /// Renders markdown for block-level display (reports, detail views).
    ///
    /// Handles: Headers, lists, bold, italic, code blocks, links.
    /// Falls back to inline mode, then plain text on failure.
    ///
    /// - Parameter text: Raw text potentially containing markdown.
    /// - Returns: An `AttributedString` with full markdown formatting.
    static func block(_ text: String) -> AttributedString {
        let cleaned = cleanSourceCitations(text)

        // Try full markdown parsing
        if let attributed = try? AttributedString(
            markdown: cleaned,
            options: .init(interpretedSyntax: .full)
        ) {
            return attributed
        }

        // Fallback to inline parsing
        if let attributed = try? AttributedString(
            markdown: cleaned,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return attributed
        }

        // Final fallback: plain text
        return AttributedString(cleaned)
    }

    // MARK: - Cleaning Utilities

    /// Pre-processes text for inline display by stripping block-level markdown.
    private static func cleanForInline(_ text: String) -> String {
        var result = text

        // Strip [Source: X] citations — the source badge already shows this
        result = stripSourceCitations(result)

        // Strip markdown header prefixes (## Header → Header)
        result = stripHeaderPrefixes(result)

        // Strip code block fences
        result = stripCodeFences(result)

        // Strip list markers (- item, * item, 1. item → item)
        result = stripListMarkers(result)

        // Strip horizontal rules
        result = result.replacingOccurrences(
            of: #"\n---\n"#,
            with: "\n",
            options: .regularExpression
        )

        // Clean up excessive whitespace
        result = collapseWhitespace(result)

        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Removes [Source: X] patterns from text.
    private static func stripSourceCitations(_ text: String) -> String {
        text.replacingOccurrences(
            of: #"\[Source:\s*[^\]]+\]"#,
            with: "",
            options: .regularExpression
        )
    }

    /// Removes ## header prefixes, preserving the header text.
    private static func stripHeaderPrefixes(_ text: String) -> String {
        text.replacingOccurrences(
            of: #"(?m)^#{1,6}\s+"#,
            with: "",
            options: .regularExpression
        )
    }

    /// Removes ``` code fence markers.
    private static func stripCodeFences(_ text: String) -> String {
        text.replacingOccurrences(
            of: #"```[\w]*\n?"#,
            with: "",
            options: .regularExpression
        )
    }

    /// Removes markdown list markers (`-`, `*`, `1.`, `2.`, etc.)
    /// while preserving the list item text.
    private static func stripListMarkers(_ text: String) -> String {
        text.replacingOccurrences(
            of: #"(?m)^\s*[-*]\s+"#,
            with: "",
            options: .regularExpression
        ).replacingOccurrences(
            of: #"(?m)^\s*\d+\.\s+"#,
            with: "",
            options: .regularExpression
        )
    }

    /// Cleans source citations from block text (less aggressive than inline).
    private static func cleanSourceCitations(_ text: String) -> String {
        stripSourceCitations(text)
    }

    /// Collapses multiple consecutive blank lines into a single blank line.
    private static func collapseWhitespace(_ text: String) -> String {
        text.replacingOccurrences(
            of: #"\n{3,}"#,
            with: "\n\n",
            options: .regularExpression
        )
    }

    // MARK: - Plain Text

    /// Returns clean plain text stripped of all markdown syntax.
    ///
    /// Use for accessibility labels, Spotlight indexing, search text,
    /// and any context where formatted text is inappropriate.
    ///
    /// - Parameter text: Raw text potentially containing markdown.
    /// - Returns: Plain text with all markdown syntax removed.
    static func plainText(_ text: String) -> String {
        var result = text

        // Strip source citations
        result = stripSourceCitations(result)

        // Strip headers
        result = stripHeaderPrefixes(result)

        // Strip code fences
        result = stripCodeFences(result)

        // Strip list markers
        result = stripListMarkers(result)

        // Strip bold/italic markers
        result = result.replacingOccurrences(
            of: #"\*{1,3}([^*]+)\*{1,3}"#,
            with: "$1",
            options: .regularExpression
        )

        // Strip inline code
        result = result.replacingOccurrences(
            of: #"`([^`]+)`"#,
            with: "$1",
            options: .regularExpression
        )

        // Strip link syntax [text](url) → text
        result = result.replacingOccurrences(
            of: #"\[([^\]]+)\]\([^\)]+\)"#,
            with: "$1",
            options: .regularExpression
        )

        // Strip horizontal rules
        result = result.replacingOccurrences(
            of: #"(?m)^---+$"#,
            with: "",
            options: .regularExpression
        )

        // Clean up whitespace
        result = collapseWhitespace(result)

        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
