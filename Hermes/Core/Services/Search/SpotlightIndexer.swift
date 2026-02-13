//
//  SpotlightIndexer.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import CoreSpotlight
import os.log

// MARK: - Spotlight Indexer

/// Manages Spotlight search indexing for Hermes content.
///
/// Indexes saved `ContentItem`s, `Report`s, and `ContentCollection`s to make
/// them discoverable via system-wide Spotlight search. Each indexed item
/// uses its UUID as the `uniqueIdentifier`, enabling deep-link routing
/// when the user selects a Spotlight result.
///
/// ## Indexing Strategy
///
/// - **Batch index** on app launch — re-indexes all saved/bookmarked content
/// - **Incremental index** when content is saved or bookmarked
/// - **Incremental deindex** when content is unsaved or deleted
///
/// ## Deep Linking
///
/// Spotlight results trigger `NSUserActivity` with `CSSearchableItemActionType`.
/// The activity's `userInfo[CSSearchableItemActivityIdentifier]` contains the
/// content UUID string, which `AppState` routes to the correct view.
///
/// - SeeAlso: PRD REQ-APL-005
/// - SeeAlso: Foundation Vision §15.2 — Spotlight Integration
@MainActor
final class SpotlightIndexer {

    // MARK: - Properties

    private let index: CSSearchableIndex
    private let domainIdentifier = "com.hermes.content"

    // MARK: - Initialization

    init(index: CSSearchableIndex = .default()) {
        self.index = index
    }

    // MARK: - Index Content Items

    /// Indexes an array of content items for Spotlight search.
    ///
    /// Each item is indexed with its title, summary, source name,
    /// and content type as searchable attributes. Previously indexed
    /// items with the same identifier are automatically updated.
    ///
    /// - Parameter items: The content items to index.
    func indexContentItems(_ items: [ContentItem]) async {
        let searchableItems = items.map { item in
            let attributes = CSSearchableItemAttributeSet(contentType: .text)
            attributes.title = item.title
            attributes.contentDescription = item.rawExcerpt
            attributes.keywords = [item.sourceName, item.contentTypeRaw]
            attributes.lastUsedDate = item.publishedAt
            attributes.creator = item.sourceName
            attributes.contentCreationDate = item.publishedAt

            return CSSearchableItem(
                uniqueIdentifier: item.id.uuidString,
                domainIdentifier: domainIdentifier,
                attributeSet: attributes
            )
        }

        do {
            try await index.indexSearchableItems(searchableItems)
            Logger.notifications.info("Indexed \(items.count) content items for Spotlight")
        } catch {
            Logger.notifications.error("Spotlight indexing failed: \(error.localizedDescription)")
        }
    }

    /// Indexes a single content item — called when user bookmarks/saves.
    ///
    /// - Parameter item: The content item to index.
    func indexContentItem(_ item: ContentItem) async {
        await indexContentItems([item])
    }

    // MARK: - Index Reports

    /// Indexes completed reports for Spotlight search.
    ///
    /// Reports are indexed with their topic, generated content preview,
    /// and creation date.
    ///
    /// - Parameter reports: The reports to index.
    func indexReports(_ reports: [Report]) async {
        let searchableItems = reports.map { report in
            let attributes = CSSearchableItemAttributeSet(contentType: .text)
            attributes.title = "Report: \(report.topic)"
            attributes.contentDescription = String(report.content.prefix(200))
            attributes.keywords = ["report", report.topic]
            attributes.contentCreationDate = report.generatedAt

            return CSSearchableItem(
                uniqueIdentifier: report.id.uuidString,
                domainIdentifier: "\(domainIdentifier).reports",
                attributeSet: attributes
            )
        }

        do {
            try await index.indexSearchableItems(searchableItems)
            Logger.notifications.info("Indexed \(reports.count) reports for Spotlight")
        } catch {
            Logger.notifications.error("Spotlight report indexing failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Index Collections

    /// Indexes user collections for Spotlight search.
    ///
    /// - Parameter collections: The collections to index.
    func indexCollections(_ collections: [ContentCollection]) async {
        let searchableItems = collections.map { collection in
            let attributes = CSSearchableItemAttributeSet(contentType: .text)
            attributes.title = collection.name
            attributes.contentDescription = "\(collection.name) — \(collection.itemCount) items"
            attributes.keywords = ["collection", collection.name]
            attributes.contentCreationDate = collection.createdAt

            return CSSearchableItem(
                uniqueIdentifier: collection.id.uuidString,
                domainIdentifier: "\(domainIdentifier).collections",
                attributeSet: attributes
            )
        }

        do {
            try await index.indexSearchableItems(searchableItems)
            Logger.notifications.info("Indexed \(collections.count) collections for Spotlight")
        } catch {
            Logger.notifications.error("Spotlight collection indexing failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Remove from Index

    /// Removes a specific item from the Spotlight index.
    ///
    /// Called when a user removes a bookmark or deletes content.
    ///
    /// - Parameter identifier: The UUID string of the item to deindex.
    func removeItem(withIdentifier identifier: String) async {
        do {
            try await index.deleteSearchableItems(withIdentifiers: [identifier])
            Logger.notifications.debug("Removed Spotlight item: \(identifier)")
        } catch {
            Logger.notifications.error("Spotlight removal failed: \(error.localizedDescription)")
        }
    }

    /// Removes all Hermes items from the Spotlight index.
    ///
    /// Used during data reset or app cleanup.
    func removeAllItems() async {
        do {
            try await index.deleteSearchableItems(withDomainIdentifiers: [
                domainIdentifier,
                "\(domainIdentifier).reports",
                "\(domainIdentifier).collections"
            ])
            Logger.notifications.info("Cleared all Spotlight items")
        } catch {
            Logger.notifications.error("Spotlight clear failed: \(error.localizedDescription)")
        }
    }
}
