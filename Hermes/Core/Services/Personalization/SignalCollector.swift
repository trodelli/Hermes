//
//  SignalCollector.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import SwiftData
import os.log

// MARK: - Signal Collector

/// Lightweight service for creating and persisting `InteractionSignal` records.
///
/// All methods are static, `@MainActor` functions that write directly
/// to the provided `ModelContext`. Signals are append-only — they are
/// never modified after creation.
///
/// Topic keywords are extracted from the content item's title for
/// downstream affinity bucketing in the personalization engine.
///
/// - SeeAlso: `InteractionSignal` for the data model
/// - SeeAlso: `TopicAffinity` for aggregated weights
@MainActor
enum SignalCollector {

    // MARK: - Signal Recording

    /// Records a "viewed" signal when the user opens or scrolls past content.
    static func recordView(item: ContentItem, modelContext: ModelContext) {
        let signal = InteractionSignal(
            contentItemId: item.id,
            signalType: .viewed,
            contentType: item.contentType,
            topicKeywords: extractKeywords(from: item)
        )
        modelContext.insert(signal)
        Logger.personalization.debug("Signal: viewed \(item.title)")
    }

    /// Records an "expanded" signal when the user taps to expand a content card.
    static func recordExpand(item: ContentItem, modelContext: ModelContext) {
        let signal = InteractionSignal(
            contentItemId: item.id,
            signalType: .expanded,
            contentType: item.contentType,
            topicKeywords: extractKeywords(from: item)
        )
        modelContext.insert(signal)
        Logger.personalization.debug("Signal: expanded \(item.title)")
    }

    /// Records a "saved" signal when the user saves content to a collection.
    static func recordSave(item: ContentItem, modelContext: ModelContext) {
        let signal = InteractionSignal(
            contentItemId: item.id,
            signalType: .saved,
            contentType: item.contentType,
            topicKeywords: extractKeywords(from: item)
        )
        modelContext.insert(signal)
        Logger.personalization.debug("Signal: saved \(item.title)")
    }

    /// Records a "shared" signal when the user shares content.
    static func recordShare(item: ContentItem, modelContext: ModelContext) {
        let signal = InteractionSignal(
            contentItemId: item.id,
            signalType: .shared,
            contentType: item.contentType,
            topicKeywords: extractKeywords(from: item)
        )
        modelContext.insert(signal)
        Logger.personalization.debug("Signal: shared \(item.title)")
    }

    /// Records a dwell-time signal (duration in seconds).
    static func recordDwellTime(item: ContentItem, seconds: Double, modelContext: ModelContext) {
        guard seconds > 2 else { return } // Ignore sub-2s glimpses
        let signal = InteractionSignal(
            contentItemId: item.id,
            signalType: .dwellTime,
            value: seconds,
            contentType: item.contentType,
            topicKeywords: extractKeywords(from: item)
        )
        modelContext.insert(signal)
        Logger.personalization.debug("Signal: dwell \(Int(seconds))s on \(item.title)")
    }

    // MARK: - Keyword Extraction

    /// Extracts simple topic keywords from the item's title.
    ///
    /// Uses a naive approach: splits on whitespace, filters short words
    /// and common stop words, lowercases, and returns up to 5 keywords.
    /// A more sophisticated NLP approach can replace this later.
    private static func extractKeywords(from item: ContentItem) -> [String] {
        let stopWords: Set<String> = [
            "the", "a", "an", "is", "are", "was", "were", "be", "been",
            "being", "have", "has", "had", "do", "does", "did", "will",
            "would", "could", "should", "may", "might", "shall", "can",
            "for", "and", "nor", "but", "or", "yet", "so", "at", "by",
            "in", "of", "on", "to", "up", "it", "its", "as", "if",
            "with", "from", "into", "about", "that", "this", "than",
            "not", "no", "new", "how", "what", "why", "who", "all"
        ]

        let words = item.title
            .lowercased()
            .components(separatedBy: .alphanumerics.inverted)
            .filter { $0.count > 2 && !stopWords.contains($0) }

        return Array(words.prefix(5))
    }
}

