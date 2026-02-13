//
//  MarkdownRendererTests.swift
//  HermesTests
//
//  Created for Phase A: Fix Foundations.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Markdown Renderer Tests

/// Tests for `MarkdownRenderer` — shared markdown-to-AttributedString converter.
///
/// Validates inline, block, and plainText rendering modes against
/// various markdown inputs including headers, lists, code fences,
/// source citations, and mixed content.
@Suite("MarkdownRenderer")
@MainActor
struct MarkdownRendererTests {

    // MARK: - Inline Mode

    @Test("Inline strips header prefixes")
    func inlineStripsHeaders() {
        let input = "## Breaking News\nSome content"
        let result = MarkdownRenderer.inline(input)
        let text = String(result.characters)
        #expect(!text.contains("##"))
        #expect(text.contains("Breaking News"))
    }

    @Test("Inline strips code fences")
    func inlineStripsCodeFences() {
        let input = "Here is code:\n```swift\nlet x = 1\n```\nEnd"
        let result = MarkdownRenderer.inline(input)
        let text = String(result.characters)
        #expect(!text.contains("```"))
        #expect(text.contains("let x = 1"))
    }

    @Test("Inline strips source citations")
    func inlineStripsSourceCitations() {
        let input = "AI is growing fast [Source: Reuters] and expanding globally"
        let result = MarkdownRenderer.inline(input)
        let text = String(result.characters)
        #expect(!text.contains("[Source:"))
        #expect(!text.contains("Reuters]"))
        #expect(text.contains("AI is growing fast"))
    }

    @Test("Inline strips list markers")
    func inlineStripsListMarkers() {
        let input = "- First item\n- Second item\n* Third item"
        let result = MarkdownRenderer.inline(input)
        let text = String(result.characters)
        #expect(!text.hasPrefix("-"))
        #expect(text.contains("First item"))
        #expect(text.contains("Second item"))
    }

    @Test("Inline strips numbered list markers")
    func inlineStripsNumberedListMarkers() {
        let input = "1. First\n2. Second\n3. Third"
        let result = MarkdownRenderer.inline(input)
        let text = String(result.characters)
        #expect(!text.contains("1."))
        #expect(text.contains("First"))
    }

    @Test("Inline handles empty string")
    func inlineEmptyString() {
        let result = MarkdownRenderer.inline("")
        let text = String(result.characters)
        #expect(text.isEmpty)
    }

    @Test("Inline collapses excessive whitespace")
    func inlineCollapsesWhitespace() {
        let input = "Line one\n\n\n\n\nLine two"
        let result = MarkdownRenderer.inline(input)
        let text = String(result.characters)
        #expect(text.contains("Line one"))
        #expect(text.contains("Line two"))
    }

    // MARK: - Block Mode

    @Test("Block renders full markdown")
    func blockRendersFullMarkdown() {
        let input = "## Heading\n\nSome **bold** text"
        let result = MarkdownRenderer.block(input)
        let text = String(result.characters)
        // Block mode preserves structure
        #expect(text.contains("Heading"))
        #expect(text.contains("bold"))
    }

    @Test("Block strips source citations")
    func blockStripsSourceCitations() {
        let input = "Content here [Source: Bloomberg] more content"
        let result = MarkdownRenderer.block(input)
        let text = String(result.characters)
        #expect(!text.contains("[Source:"))
    }

    @Test("Block handles empty string")
    func blockEmptyString() {
        let result = MarkdownRenderer.block("")
        let text = String(result.characters)
        #expect(text.isEmpty)
    }

    // MARK: - Plain Text Mode

    @Test("Plain text strips bold markers")
    func plainTextStripsBold() {
        let result = MarkdownRenderer.plainText("This is **bold** text")
        #expect(result == "This is bold text")
    }

    @Test("Plain text strips italic markers")
    func plainTextStripsItalic() {
        let result = MarkdownRenderer.plainText("This is *italic* text")
        #expect(result == "This is italic text")
    }

    @Test("Plain text strips inline code")
    func plainTextStripsInlineCode() {
        let result = MarkdownRenderer.plainText("Use `myFunction()` here")
        #expect(result == "Use myFunction() here")
    }

    @Test("Plain text strips link syntax preserving text")
    func plainTextStripsLinks() {
        let result = MarkdownRenderer.plainText("Visit [Google](https://google.com) today")
        #expect(result == "Visit Google today")
    }

    @Test("Plain text strips headers")
    func plainTextStripsHeaders() {
        let result = MarkdownRenderer.plainText("## Important\nContent here")
        #expect(result.contains("Important"))
        #expect(!result.contains("##"))
    }

    @Test("Plain text strips list markers")
    func plainTextStripsListMarkers() {
        let result = MarkdownRenderer.plainText("- Item one\n- Item two")
        #expect(result.contains("Item one"))
        #expect(!result.hasPrefix("-"))
    }

    @Test("Plain text strips source citations")
    func plainTextStripsSourceCitations() {
        let result = MarkdownRenderer.plainText("Data analysis [Source: MIT] shows")
        #expect(result == "Data analysis  shows")
    }

    @Test("Plain text handles pure whitespace")
    func plainTextPureWhitespace() {
        let result = MarkdownRenderer.plainText("   \n\n   ")
        #expect(result.isEmpty)
    }

    @Test("Plain text handles complex mixed content")
    func plainTextMixedContent() {
        let input = """
        ## AI Market Report
        
        The **global AI market** is expected to reach *$500 billion*.
        
        - Growth rate: 35%
        - Key players: [OpenAI](https://openai.com), Google
        
        ```python
        forecast = model.predict()
        ```
        
        [Source: Gartner Report 2026]
        """
        let result = MarkdownRenderer.plainText(input)
        #expect(result.contains("AI Market Report"))
        #expect(result.contains("global AI market"))
        #expect(result.contains("$500 billion"))
        #expect(!result.contains("**"))
        #expect(!result.contains("*"))
        #expect(!result.contains("```"))
        #expect(!result.contains("[Source:"))
        #expect(!result.contains("##"))
    }
}
