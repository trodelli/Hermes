//
//  ReadingTimeLabel.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Reading Time Label

/// Displays estimated reading time based on word count.
///
/// Uses a standard adult reading speed of ~200 words per minute.
/// Output format: "2 min read" or "< 1 min read" for very short content.
///
/// When `wordCount` is nil or zero, the view renders nothing
/// to avoid showing "0 min read" for content without body text.
struct ReadingTimeLabel: View {

    // MARK: - Properties

    /// Total word count of the content. Pass nil for unknown.
    let wordCount: Int?

    // MARK: - Constants

    private static let wordsPerMinute: Double = 200

    // MARK: - Body

    var body: some View {
        if let minutes = estimatedMinutes {
            Label(minutes == 0 ? "< 1 min read" : "\(minutes) min read", systemImage: "clock")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
                .accessibilityIdentifier(AccessibilityID.Shared.readingTimeLabel)
                .accessibilityLabel(minutes == 0 ? "Less than 1 minute read" : "\(minutes) minute read")
        }
    }

    // MARK: - Private

    private var estimatedMinutes: Int? {
        guard let count = wordCount, count > 0 else { return nil }
        return max(0, Int(ceil(Double(count) / Self.wordsPerMinute)))
    }
}

// MARK: - String Convenience

extension ReadingTimeLabel {
    /// Creates a reading time label from a text string.
    init(text: String?) {
        let count = text?.split(separator: " ").count
        self.wordCount = count
    }
}

// MARK: - Previews

#Preview {
    VStack(spacing: 12) {
        ReadingTimeLabel(wordCount: 400)
        ReadingTimeLabel(wordCount: 100)
        ReadingTimeLabel(wordCount: 50)
        ReadingTimeLabel(wordCount: nil)
    }
    .padding()
}
