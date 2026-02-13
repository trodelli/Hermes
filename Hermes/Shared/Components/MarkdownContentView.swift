//
//  MarkdownContentView.swift
//  Hermes
//
//  Created on 12/02/2026.
//  Updated on 12/02/2026 - Comprehensive rewrite: title dedup, compound
//  list items, reduced indentation, source reference handling, and
//  "Suggested Reading" section extraction.
//
//  Purpose: Block-level markdown renderer that converts markdown text into
//  structured SwiftUI views with proper typographic hierarchy, paragraph
//  spacing, and visual structure. Designed for report content where
//  PDF-quality formatting is expected.
//

import SwiftUI

// MARK: - Markdown Content View

/// Renders markdown text as structured SwiftUI views with full
/// typographic hierarchy and block-level formatting.
///
/// Unlike `Text(AttributedString(markdown:))` — which collapses all
/// content into a single inline text run — this view parses markdown
/// into discrete blocks (headers, paragraphs, lists, dividers) and
/// renders each as its own SwiftUI element within a `VStack`.
///
/// Features:
/// - `##` through `###` headers with distinct font sizes and section spacing
/// - Paragraphs with inter-paragraph spacing
/// - Compound numbered findings (numbered item + sub-bullets as one block)
/// - Ordered and unordered lists with tight indentation
/// - `---` horizontal rules as visual dividers
/// - Inline formatting (**bold**, *italic*, [links](url)) within blocks
/// - Automatic stripping of inline source citations `[1]`, `[Source: X]`
/// - Extraction and styled rendering of "Suggested Reading" links
///
/// Configuration:
/// - `stripFirstHeading`: When true, removes the first `# ` heading to
///   avoid duplicating a title already shown by the parent view.
///
/// Usage:
/// ```swift
/// MarkdownContentView(
///     markdown: report.content,
///     stripFirstHeading: true
/// )
/// ```
///
/// - SeeAlso: `MarkdownRenderer` for inline-only rendering (news, summaries)
/// - SeeAlso: `ReportResultView` for primary usage context
struct MarkdownContentView: View {

    let markdown: String
    var stripFirstHeading: Bool = false

    var body: some View {
        let parsed = Self.parseContent(markdown, stripFirstHeading: stripFirstHeading)

        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(parsed.blocks.enumerated()), id: \.offset) { index, block in
                renderBlock(block, isFirst: index == 0)
            }

            // Suggested Reading section — rendered separately with
            // navigable links and distinctive styling.
            if !parsed.suggestedReadings.isEmpty {
                suggestedReadingSection(parsed.suggestedReadings)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .environment(\.openURL, OpenURLAction { url in
            UIApplication.shared.open(url)
            return .handled
        })
    }

    // MARK: - Block Rendering

    @ViewBuilder
    private func renderBlock(_ block: MarkdownBlock, isFirst: Bool) -> some View {
        switch block {
        case .heading(let level, let text):
            headingView(level: level, text: text, isFirst: isFirst)

        case .paragraph(let text):
            paragraphView(text: text)

        case .compoundNumberedItem(let number, let headline, let body):
            compoundNumberedItemView(number: number, headline: headline, body: body)

        case .orderedList(let items):
            orderedListView(items: items)

        case .unorderedList(let items):
            unorderedListView(items: items)

        case .divider:
            dividerView()
        }
    }

    // MARK: - Heading

    private func headingView(level: Int, text: String, isFirst: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Extra spacing above headings for visual separation —
            // reduced for the very first block to avoid a top gap.
            if !isFirst {
                Spacer()
                    .frame(height: level <= 2 ? HermesDesign.Spacing.xxl : HermesDesign.Spacing.xl)
            }

            Text(inlineAttributed(text))
                .font(headingFont(for: level))
                .foregroundStyle(level <= 2 ? Color.primary : Color.primary.opacity(0.9))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)

            // Subtle underline beneath H2 for report section structure.
            // H1 is stripped (title shown in metadata header), so H2
            // becomes the primary visual section divider.
            if level == 2 {
                Rectangle()
                    .fill(Color.hermesAccent.opacity(0.15))
                    .frame(height: 1)
                    .padding(.top, HermesDesign.Spacing.xs)
            }
        }
    }

    private func headingFont(for level: Int) -> Font {
        switch level {
        case 1:  return .hermesDisplayMedium
        case 2:  return .hermesHeadline
        case 3:  return .hermesSubheadline
        default: return .hermesBody.weight(.semibold)
        }
    }

    // MARK: - Paragraph

    private func paragraphView(text: String) -> some View {
        Text(inlineAttributed(text))
            .font(.hermesBody)
            .foregroundStyle(.primary)
            .lineSpacing(4)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, HermesDesign.Spacing.md)
            .tint(Color.hermesAccent)
    }

    // MARK: - Compound Numbered Item

    /// Renders a numbered finding as a cohesive block: bold headline,
    /// body text, and optional sub-bullets — all grouped together.
    private func compoundNumberedItemView(number: Int, headline: String, body: String) -> some View {
        HStack(alignment: .top, spacing: HermesDesign.Spacing.sm) {
            // Number badge
            Text("\(number).")
                .font(.hermesBody.weight(.semibold))
                .foregroundStyle(Color.hermesAccent)
                .frame(width: 22, alignment: .trailing)

            // Content: headline + body
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                Text(inlineAttributed(headline))
                    .font(.hermesBody.weight(.semibold))
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)

                if !body.isEmpty {
                    Text(inlineAttributed(body))
                        .font(.hermesBodySmall)
                        .foregroundStyle(.secondary)
                        .lineSpacing(3)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .tint(Color.hermesAccent)
                }
            }
        }
        .padding(.top, HermesDesign.Spacing.md)
    }

    // MARK: - Ordered List

    private func orderedListView(items: [String]) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .top, spacing: HermesDesign.Spacing.sm) {
                    Text("\(index + 1).")
                        .font(.hermesBody.weight(.semibold))
                        .foregroundStyle(Color.hermesAccent)
                        .frame(width: 22, alignment: .trailing)

                    Text(inlineAttributed(item))
                        .font(.hermesBody)
                        .foregroundStyle(.primary)
                        .lineSpacing(3)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .tint(Color.hermesAccent)
                }
            }
        }
        .padding(.top, HermesDesign.Spacing.md)
    }

    // MARK: - Unordered List

    private func unorderedListView(items: [String]) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .top, spacing: HermesDesign.Spacing.sm) {
                    Circle()
                        .fill(Color.hermesAccent.opacity(0.7))
                        .frame(width: 5, height: 5)
                        .padding(.top, 8) // Align with first line of text

                    Text(inlineAttributed(item))
                        .font(.hermesBody)
                        .foregroundStyle(.primary)
                        .lineSpacing(3)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .tint(Color.hermesAccent)
                }
            }
        }
        .padding(.top, HermesDesign.Spacing.md)
    }

    // MARK: - Divider

    private func dividerView() -> some View {
        Divider()
            .padding(.vertical, HermesDesign.Spacing.lg)
    }

    // MARK: - Suggested Reading Section

    private func suggestedReadingSection(_ readings: [ReportReadingEntry]) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            // Section spacing
            Spacer()
                .frame(height: HermesDesign.Spacing.xxl)

            // Header
            HStack(spacing: HermesDesign.Spacing.sm) {
                Image(systemName: "books.vertical.fill")
                    .foregroundStyle(Color.hermesAccent)
                Text("Suggested Reading")
                    .font(.hermesSubheadline)
                    .fontWeight(.semibold)
            }

            // Reading links
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                ForEach(Array(readings.enumerated()), id: \.offset) { _, reading in
                    suggestedReadingRow(reading)
                }
            }
        }
        .padding(HermesDesign.Spacing.md)
        .background(Color.hermesAccent.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
        .padding(.top, HermesDesign.Spacing.xl)
    }

    private func suggestedReadingRow(_ reading: ReportReadingEntry) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
            if let url = reading.url {
                Link(destination: url) {
                    HStack(alignment: .top, spacing: HermesDesign.Spacing.sm) {
                        Image(systemName: "arrow.up.right.square")
                            .font(.hermesCaption)
                            .foregroundStyle(Color.hermesAccent)
                            .padding(.top, 2)

                        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                            Text(reading.title)
                                .font(.hermesBodySmall)
                                .fontWeight(.medium)
                                .foregroundStyle(Color.hermesAccent)
                                .multilineTextAlignment(.leading)

                            if !reading.annotation.isEmpty {
                                Text(reading.annotation)
                                    .font(.hermesCaption)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                    }
                }
            } else {
                HStack(alignment: .top, spacing: HermesDesign.Spacing.sm) {
                    Image(systemName: "doc.text")
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)

                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                        Text(reading.title)
                            .font(.hermesBodySmall)
                            .fontWeight(.medium)
                            .foregroundStyle(.primary)

                        if !reading.annotation.isEmpty {
                            Text(reading.annotation)
                                .font(.hermesCaption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Inline Attributed String

    /// Renders inline markdown (bold, italic, links) within a block.
    ///
    /// Strips source citation markers (`[1]`, `[Source: X]`) and converts
    /// remaining inline markdown to an `AttributedString`.
    private func inlineAttributed(_ text: String) -> AttributedString {
        let cleaned = Self.cleanInlineText(text)

        // Use inline parsing which handles bold, italic, links correctly
        if let attributed = try? AttributedString(
            markdown: cleaned,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return attributed
        }

        return AttributedString(cleaned)
    }

    /// Cleans inline text by removing source citations and reference markers.
    fileprivate static func cleanInlineText(_ text: String) -> String {
        var result = text

        // Strip [Source: X] patterns
        result = result.replacingOccurrences(
            of: #"\[Source:\s*[^\]]+\]"#,
            with: "",
            options: .regularExpression
        )

        // Strip bracketed numeric references [1], [2], [1, 3], [7]
        result = result.replacingOccurrences(
            of: #"\[[\d,\s]+\]"#,
            with: "",
            options: .regularExpression
        )

        // Clean up double spaces left by stripping
        result = result.replacingOccurrences(
            of: #"\s{2,}"#,
            with: " ",
            options: .regularExpression
        )

        return result.trimmingCharacters(in: .whitespaces)
    }
}

// MARK: - Report Reading Entry Model

/// A source reference extracted from the report's reading section.
///
/// Named `ReportReadingEntry` to avoid collision with the module-level
/// `SuggestedReading` type defined in `EnrichmentData.swift`.
fileprivate struct ReportReadingEntry {
    let title: String
    let url: URL?
    let annotation: String
}

// MARK: - Parsed Content

/// The result of parsing markdown: body blocks + extracted readings.
fileprivate struct ParsedContent {
    let blocks: [MarkdownBlock]
    let suggestedReadings: [ReportReadingEntry]
}

// MARK: - Markdown Block Model

/// Represents a discrete block-level markdown element.
///
/// The parser converts raw markdown text into an ordered array of
/// these blocks, which are then rendered as individual SwiftUI views.
fileprivate enum MarkdownBlock {
    /// A heading with level (1–6) and text content.
    case heading(level: Int, text: String)

    /// A paragraph of body text (may contain inline markdown).
    case paragraph(text: String)

    /// A compound numbered item: number + bold headline + body/sub-bullets.
    /// Used for Key Findings where each numbered item has sub-content.
    case compoundNumberedItem(number: Int, headline: String, body: String)

    /// An ordered (numbered) list.
    case orderedList(items: [String])

    /// An unordered (bullet) list.
    case unorderedList(items: [String])

    /// A horizontal rule / thematic break.
    case divider
}

// MARK: - Markdown Parser

extension MarkdownContentView {

    /// Parses raw markdown text into structured content with body blocks
    /// and extracted suggested readings.
    ///
    /// Uses a line-by-line state machine approach:
    /// 1. Optionally strip the first H1 heading (title dedup)
    /// 2. Detect and extract the "Sources & Further Reading" section
    /// 3. Parse remaining content into block types
    /// 4. Merge numbered items with their sub-bullets into compound blocks
    fileprivate static func parseContent(
        _ markdown: String,
        stripFirstHeading: Bool
    ) -> ParsedContent {

        // Split content from the sources/reading section
        let (bodyMarkdown, readings) = extractReadingSection(from: markdown)

        // Parse body into blocks
        let blocks = parseBlocks(bodyMarkdown, stripFirstHeading: stripFirstHeading)

        return ParsedContent(blocks: blocks, suggestedReadings: readings)
    }

    // MARK: - Reading Section Extraction

    /// Separates the "Sources & Further Reading" section from the body.
    ///
    /// Looks for heading patterns like:
    /// - `## Sources & Further Reading`
    /// - `## Sources`
    /// - `## Further Reading`
    /// - `## References`
    ///
    /// Everything after that heading is parsed as reading entries;
    /// everything before is returned as body markdown.
    private static func extractReadingSection(
        from markdown: String
    ) -> (body: String, readings: [ReportReadingEntry]) {

        let lines = markdown.components(separatedBy: "\n")
        var bodyLines: [String] = []
        var readingLines: [String] = []
        var inReadingSection = false

        let readingHeadingPattern = #"^#{1,3}\s+(Sources?\s*(&|and)?\s*(Further\s+)?Reading|References|Further\s+Reading|Suggested\s+Reading)"#

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if !inReadingSection {
                // Check if this line starts the reading section
                if trimmed.range(of: readingHeadingPattern, options: [.regularExpression, .caseInsensitive]) != nil {
                    inReadingSection = true
                    continue // Skip the heading itself
                }
                bodyLines.append(line)
            } else {
                // Inside reading section — check for a new non-reading heading
                // that would end the section (e.g., if there's content after sources)
                if let (level, _) = trimmed.parseHeadingHelper, level <= 2 {
                    // A major heading after sources ends the reading section
                    inReadingSection = false
                    bodyLines.append(line)
                } else {
                    readingLines.append(line)
                }
            }
        }

        let readings = parseReadingEntries(readingLines)
        return (bodyLines.joined(separator: "\n"), readings)
    }

    /// Parses reading section lines into structured `ReportReadingEntry` entries.
    ///
    /// Handles formats:
    /// - `- [Title](url) - Annotation`
    /// - `- [Title](url) — Annotation`
    /// - `- Title - annotation` (no link)
    /// - `[Title](url)`
    private static func parseReadingEntries(_ lines: [String]) -> [ReportReadingEntry] {
        var readings: [ReportReadingEntry] = []

        // Pattern for markdown links: [Title](url)
        let linkPattern = #"\[([^\]]+)\]\(([^\)]+)\)"#

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            // Skip horizontal rules and non-content
            if trimmed.matchesHorizontalRuleHelper { continue }

            // Strip bullet prefix if present
            var content = trimmed
            if let bulletRange = content.range(
                of: #"^[-*•►▸◦–]\s+"#,
                options: .regularExpression
            ) {
                content = String(content[bulletRange.upperBound...])
                    .trimmingCharacters(in: .whitespaces)
            }

            // Strip numbered prefix if present
            if let numRange = content.range(
                of: #"^\d+[\.\)]\s+"#,
                options: .regularExpression
            ) {
                content = String(content[numRange.upperBound...])
                    .trimmingCharacters(in: .whitespaces)
            }

            guard !content.isEmpty else { continue }

            // Try to extract a markdown link
            if let match = content.range(of: linkPattern, options: .regularExpression) {
                let linkText = String(content[match])

                // Extract title and URL from the link
                if let titleRange = linkText.range(of: #"\[([^\]]+)\]"#, options: .regularExpression),
                   let urlRange = linkText.range(of: #"\(([^\)]+)\)"#, options: .regularExpression) {

                    let title = String(linkText[titleRange])
                        .trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
                    let urlString = String(linkText[urlRange])
                        .trimmingCharacters(in: CharacterSet(charactersIn: "()"))

                    // Extract annotation (text after the link)
                    let afterLink = String(content[match.upperBound...])
                        .trimmingCharacters(in: .whitespaces)
                    let annotation = afterLink
                        .replacingOccurrences(of: #"^[-—–:]\s*"#, with: "", options: .regularExpression)
                        .trimmingCharacters(in: .whitespaces)

                    readings.append(ReportReadingEntry(
                        title: title,
                        url: URL(string: urlString),
                        annotation: annotation
                    ))
                    continue
                }
            }

            // No markdown link — treat as plain text reference
            let parts = content.components(separatedBy: " - ")
            if parts.count >= 2 {
                readings.append(ReportReadingEntry(
                    title: parts[0].trimmingCharacters(in: .whitespaces),
                    url: nil,
                    annotation: parts.dropFirst().joined(separator: " - ").trimmingCharacters(in: .whitespaces)
                ))
            } else if !content.isEmpty {
                readings.append(ReportReadingEntry(
                    title: content,
                    url: nil,
                    annotation: ""
                ))
            }
        }

        return readings
    }

    // MARK: - Block Parsing

    /// Parses markdown body into an array of `MarkdownBlock` elements.
    ///
    /// After initial line-by-line parsing, applies a merge pass to
    /// combine numbered items with their immediately following sub-bullets
    /// into compound blocks.
    private static func parseBlocks(
        _ markdown: String,
        stripFirstHeading: Bool
    ) -> [MarkdownBlock] {
        let lines = markdown.components(separatedBy: "\n")
        var blocks: [MarkdownBlock] = []
        var strippedFirstH1 = false

        // Accumulators for multi-line blocks
        var currentParagraph: [String] = []
        var currentOrderedList: [String] = []
        var currentUnorderedList: [String] = []

        func flushParagraph() {
            let joined = currentParagraph.joined(separator: " ")
                .trimmingCharacters(in: .whitespaces)
            if !joined.isEmpty {
                blocks.append(.paragraph(text: joined))
            }
            currentParagraph.removeAll()
        }

        func flushOrderedList() {
            if !currentOrderedList.isEmpty {
                blocks.append(.orderedList(items: currentOrderedList))
                currentOrderedList.removeAll()
            }
        }

        func flushUnorderedList() {
            if !currentUnorderedList.isEmpty {
                blocks.append(.unorderedList(items: currentUnorderedList))
                currentUnorderedList.removeAll()
            }
        }

        func flushAll() {
            flushParagraph()
            flushOrderedList()
            flushUnorderedList()
        }

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Blank line: flush paragraph, preserve lists
            if trimmed.isEmpty {
                flushParagraph()
                continue
            }

            // Horizontal rule
            if trimmed.matchesHorizontalRuleHelper {
                flushAll()
                blocks.append(.divider)
                continue
            }

            // Heading
            if let (level, text) = trimmed.parseHeadingHelper {
                flushAll()

                // Strip the first H1 if requested (title dedup)
                if stripFirstHeading && level == 1 && !strippedFirstH1 {
                    strippedFirstH1 = true
                    continue
                }

                blocks.append(.heading(level: level, text: text))
                continue
            }

            // Ordered list item
            if let itemText = trimmed.parseOrderedListItemHelper {
                flushParagraph()
                flushUnorderedList()
                currentOrderedList.append(itemText)
                continue
            }

            // Unordered list item
            if let itemText = trimmed.parseUnorderedListItemHelper {
                flushParagraph()
                flushOrderedList()
                currentUnorderedList.append(itemText)
                continue
            }

            // Continuation line for a list item
            if !currentOrderedList.isEmpty {
                let lastIndex = currentOrderedList.count - 1
                currentOrderedList[lastIndex] += " " + trimmed
                continue
            }

            if !currentUnorderedList.isEmpty {
                let lastIndex = currentUnorderedList.count - 1
                currentUnorderedList[lastIndex] += " " + trimmed
                continue
            }

            // Regular text: accumulate as paragraph
            currentParagraph.append(trimmed)
        }

        flushAll()

        // Merge pass: combine numbered items + sub-bullets into compound blocks
        return mergeCompoundItems(blocks)
    }

    // MARK: - Compound Item Merging

    /// Merges consecutive ordered list + unordered list blocks into
    /// compound numbered items when the pattern matches "Key Findings" style.
    ///
    /// Pattern detected:
    /// ```
    /// orderedList(["**Headline** — body text"])
    /// unorderedList(["sub-point 1", "sub-point 2"])
    /// ```
    /// Becomes:
    /// ```
    /// compoundNumberedItem(1, "Headline — body text", "• sub-point 1\n• sub-point 2")
    /// ```
    private static func mergeCompoundItems(_ blocks: [MarkdownBlock]) -> [MarkdownBlock] {
        var merged: [MarkdownBlock] = []
        var i = 0

        while i < blocks.count {
            let block = blocks[i]

            // Check if this is an ordered list followed by an unordered list
            if case .orderedList(let items) = block,
               i + 1 < blocks.count,
               case .unorderedList(let subItems) = blocks[i + 1] {

                // Convert each ordered item into a compound item
                // and attach the sub-bullets to the last one
                for (itemIndex, item) in items.enumerated() {
                    let (headline, body) = splitCompoundHeadline(item)

                    if itemIndex == items.count - 1 {
                        // Last item gets the sub-bullets appended
                        let subText = subItems.map { "• " + $0 }.joined(separator: "\n")
                        let fullBody = body.isEmpty ? subText : body + "\n" + subText
                        merged.append(.compoundNumberedItem(
                            number: itemIndex + 1,
                            headline: headline,
                            body: fullBody
                        ))
                    } else {
                        merged.append(.compoundNumberedItem(
                            number: itemIndex + 1,
                            headline: headline,
                            body: body
                        ))
                    }
                }

                i += 2 // Skip both the ordered and unordered list
                continue
            }

            // Check if this is an ordered list where items have bold headlines
            // (e.g., "**Headline** — body text") — render as compound items
            if case .orderedList(let items) = block {
                let hasCompoundItems = items.contains { item in
                    item.hasPrefix("**") || item.contains("** —") || item.contains("** -")
                }

                if hasCompoundItems {
                    for (itemIndex, item) in items.enumerated() {
                        let (headline, body) = splitCompoundHeadline(item)
                        merged.append(.compoundNumberedItem(
                            number: itemIndex + 1,
                            headline: headline,
                            body: body
                        ))
                    }
                    i += 1
                    continue
                }
            }

            merged.append(block)
            i += 1
        }

        return merged
    }

    /// Splits a compound list item into headline and body.
    ///
    /// Handles patterns like:
    /// - `**Bold Headline** — body text with details`
    /// - `**Bold Headline** - body text with details`
    /// - `**Bold Headline**: body text with details`
    /// - `Plain text without bold` (returned as headline with empty body)
    private static func splitCompoundHeadline(_ text: String) -> (headline: String, body: String) {
        // Pattern: **Bold text** followed by separator and body
        let boldPattern = #"^\*\*(.+?)\*\*\s*[-—–:]\s*(.*)$"#
        if let match = text.range(of: boldPattern, options: .regularExpression) {
            let fullMatch = String(text[match])

            // Extract the bold part
            if let boldRange = fullMatch.range(of: #"\*\*(.+?)\*\*"#, options: .regularExpression) {
                let headline = String(fullMatch[boldRange])
                    .replacingOccurrences(of: "**", with: "")
                    .trimmingCharacters(in: .whitespaces)

                let afterBold = String(fullMatch[boldRange.upperBound...])
                    .replacingOccurrences(of: #"^\s*[-—–:]\s*"#, with: "", options: .regularExpression)
                    .trimmingCharacters(in: .whitespaces)

                return (headline, afterBold)
            }
        }

        // No bold pattern — check for **text** without separator
        if text.hasPrefix("**"),
           let closingRange = text.range(of: "**", range: text.index(text.startIndex, offsetBy: 2)..<text.endIndex) {
            let headline = String(text[text.index(text.startIndex, offsetBy: 2)..<closingRange.lowerBound])
            let remaining = String(text[closingRange.upperBound...]).trimmingCharacters(in: .whitespaces)
            return (headline, remaining)
        }

        // Plain text — everything is the headline
        return (text, "")
    }
}

// MARK: - String Parsing Helpers

/// Parsing helpers using `fileprivate` to allow access from both
/// the `MarkdownContentView` extension and the reading entry parser.
extension String {

    fileprivate var matchesHorizontalRuleHelper: Bool {
        let pattern = #"^[-*_]{3,}$"#
        return range(of: pattern, options: .regularExpression) != nil
    }

    fileprivate var parseHeadingHelper: (level: Int, text: String)? {
        let pattern = #"^(#{1,6})\s+(.+)$"#
        guard let match = range(of: pattern, options: .regularExpression) else { return nil }

        let line = String(self[match])
        var hashCount = 0
        for char in line {
            if char == "#" { hashCount += 1 } else { break }
        }

        let text = String(line.dropFirst(hashCount)).trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return nil }
        return (level: hashCount, text: text)
    }

    fileprivate var parseOrderedListItemHelper: String? {
        let pattern = #"^\d+[\.\)]\s+(.+)$"#
        guard let match = range(of: pattern, options: .regularExpression) else { return nil }
        let line = String(self[match])
        if let dotRange = line.range(of: #"^\d+[\.\)]\s+"#, options: .regularExpression) {
            return String(line[dotRange.upperBound...]).trimmingCharacters(in: .whitespaces)
        }
        return nil
    }

    fileprivate var parseUnorderedListItemHelper: String? {
        let pattern = #"^[-*•►▸◦–]\s+(.+)$"#
        guard let match = range(of: pattern, options: .regularExpression) else { return nil }
        let line = String(self[match])
        if let bulletRange = line.range(of: #"^[-*•►▸◦–]\s+"#, options: .regularExpression) {
            return String(line[bulletRange.upperBound...]).trimmingCharacters(in: .whitespaces)
        }
        return nil
    }
}

// MARK: - Backward Compatibility

/// Preserves the old `parse(_:)` API used by `StreamingTextView`.
extension MarkdownContentView {
    fileprivate static func parse(_ markdown: String) -> [MarkdownBlock] {
        parseContent(markdown, stripFirstHeading: false).blocks
    }
}

// MARK: - Previews

#Preview("Full Report") {
    ScrollView {
        MarkdownContentView(
            markdown: """
            # AI Regulation Landscape

            ## Executive Summary
            The AI regulation landscape is rapidly evolving through military partnerships and security governance [1]. **OpenAI** launched OpenAI for Government, providing military-grade access to the **Pentagon** [3].

            ## Key Findings

            1. **Military AI Integration Accelerates Policy Frameworks** — Government adoption legitimizes enterprise AI deployment while establishing security precedents [1].
            - Supporting evidence from Pentagon partnerships
            - Strategic implication for defense sector
            2. **Enterprise AI Governance Market Consolidation** — The **Proofpoint-Acuity** acquisition signals consolidation in AI governance tools [2].
            - Market value implications
            3. **International Regulatory Harmonization Efforts** — Major AI companies including **OpenAI**, **Anthropic**, and **Google** are collaborating on standards [3, 7].

            ## Strategic Implications

            - Industry impact assessment shows sector-specific regulation emerging over broad AI restrictions
            - Competitive landscape shifts favor companies with established government relationships
            - Regulatory compliance is becoming a core infrastructure requirement

            ---

            ## Risk Assessment
            Primary downside risks include regulatory fragmentation across jurisdictions, creating compliance complexity for global AI deployments [Source: Reuters].

            ## Sources & Further Reading
            - [AI Infrastructure Market Pulse Report](https://example.com) - Comprehensive analysis of AI infrastructure convergence
            - [OpenAI Pentagon Partnership](https://example.com/openai) - Details on military-grade AI partnerships
            - [Regulatory Harmonization Initiative](https://example.com/regulation) — International standards collaboration update
            """,
            stripFirstHeading: true
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

#Preview("Short Brief") {
    ScrollView {
        MarkdownContentView(
            markdown: """
            # Quick Brief

            ## Summary
            This is a focused brief based on limited sources.

            ## Key Findings
            - Finding one with some **bold** detail
            - Finding two referencing [a source](https://example.com)

            ## What We Don't Know Yet
            Additional intelligence gathering is recommended.

            ## Sources
            - [Primary Source](https://example.com) - The main reference
            """,
            stripFirstHeading: true
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
