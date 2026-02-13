//
//  String+Extensions.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension String {

    // MARK: - HTML Stripping

    /// Removes HTML tags from the string, returning plain text.
    ///
    /// Used when processing raw API responses that may contain HTML markup
    /// (e.g., RSS feed descriptions, NewsAPI content).
    var strippingHTML: String {
        guard contains("<") else { return self }

        guard let data = data(using: .utf8),
              let attributedString = try? NSAttributedString(
                  data: data,
                  options: [
                      .documentType: NSAttributedString.DocumentType.html,
                      .characterEncoding: String.Encoding.utf8.rawValue
                  ],
                  documentAttributes: nil
              ) else {
            // Fallback: simple regex-based stripping
            return replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        }

        return attributedString.string
    }

    // MARK: - HTML Entity Decoding

    /// Decodes HTML entities in a string without using `NSAttributedString`.
    ///
    /// This method is **thread-safe** — unlike `strippingHTML` which relies
    /// on `NSAttributedString` and must be called on the main thread — making
    /// it safe for use in background `TaskGroup` contexts (e.g., RSS parsing).
    ///
    /// Handles three categories of HTML entities:
    /// - **Numeric decimal:** `&#8217;` → `'`
    /// - **Numeric hex:** `&#x27;` → `'`
    /// - **Named:** `&amp;` → `&`, `&rsquo;` → `'`, etc.
    ///
    /// - SeeAlso: `RSSXMLParser` in `RSSFeedClient.swift`
    var htmlEntityDecoded: String {
        guard contains("&") else { return self }

        var result = self

        // 1. Decode numeric decimal entities: &#8217; → Unicode scalar
        if let regex = try? NSRegularExpression(pattern: "&#(\\d+);") {
            let nsRange = NSRange(result.startIndex..., in: result)
            let matches = regex.matches(in: result, range: nsRange)
            // Process matches in reverse to preserve indices
            for match in matches.reversed() {
                guard let digitRange = Range(match.range(at: 1), in: result),
                      let codePoint = UInt32(result[digitRange]),
                      let scalar = Unicode.Scalar(codePoint) else { continue }
                let charRange = Range(match.range(at: 0), in: result)!
                result.replaceSubrange(charRange, with: String(scalar))
            }
        }

        // 2. Decode numeric hex entities: &#x27; → Unicode scalar
        if let regex = try? NSRegularExpression(pattern: "&#[xX]([0-9a-fA-F]+);") {
            let nsRange = NSRange(result.startIndex..., in: result)
            let matches = regex.matches(in: result, range: nsRange)
            for match in matches.reversed() {
                guard let hexRange = Range(match.range(at: 1), in: result),
                      let codePoint = UInt32(result[hexRange], radix: 16),
                      let scalar = Unicode.Scalar(codePoint) else { continue }
                let charRange = Range(match.range(at: 0), in: result)!
                result.replaceSubrange(charRange, with: String(scalar))
            }
        }

        // 3. Named entities — the most common 15
        let namedEntities: [(String, String)] = [
            ("&amp;", "&"),
            ("&lt;", "<"),
            ("&gt;", ">"),
            ("&quot;", "\""),
            ("&apos;", "'"),
            ("&nbsp;", "\u{00A0}"),
            ("&ndash;", "–"),
            ("&mdash;", "—"),
            ("&lsquo;", "\u{2018}"),
            ("&rsquo;", "\u{2019}"),
            ("&ldquo;", "\u{201C}"),
            ("&rdquo;", "\u{201D}"),
            ("&hellip;", "…"),
            ("&bull;", "•"),
            ("&copy;", "©"),
        ]

        for (entity, replacement) in namedEntities {
            result = result.replacingOccurrences(of: entity, with: replacement)
        }

        return result
    }

    // MARK: - Smart Truncation

    /// Truncates the string to a maximum length with an ellipsis,
    /// breaking at a word boundary.
    ///
    /// - Parameter length: Maximum character count.
    /// - Returns: Truncated string, or the original if already short enough.
    func truncated(to length: Int) -> String {
        guard count > length else { return self }

        let truncated = prefix(length)
        // Find the last space to break at a word boundary
        if let lastSpace = truncated.lastIndex(of: " ") {
            return String(truncated[...lastSpace].dropLast()) + "…"
        }
        return String(truncated) + "…"
    }

    // MARK: - Whitespace Normalization

    /// Collapses consecutive whitespace characters into single spaces
    /// and trims leading/trailing whitespace.
    var normalizedWhitespace: String {
        components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    // MARK: - Reading Time Estimation

    /// Estimates reading time in minutes based on average reading speed.
    ///
    /// Uses 250 words per minute (average adult reading speed).
    var estimatedReadingMinutes: Int {
        let wordCount = components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .count
        let minutes = max(1, Int(ceil(Double(wordCount) / 250.0)))
        return minutes
    }

    // MARK: - Validation

    /// Whether the string appears to be a valid URL.
    var isValidURL: Bool {
        URL(string: self) != nil && (hasPrefix("http://") || hasPrefix("https://"))
    }

    /// Whether the string is not empty after trimming whitespace.
    var isNotBlank: Bool {
        !trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
