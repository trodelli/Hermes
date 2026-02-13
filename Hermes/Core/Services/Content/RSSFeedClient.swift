//
//  RSSFeedClient.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import os.log

// MARK: - RSS Feed Client

/// Actor-isolated client for fetching and parsing RSS 2.0 and Atom feeds.
///
/// Supports arbitrary RSS feed URLs for supplementary content
/// ingestion. No API key required — RSS feeds are open.
/// No rate limiting applied (`.rss` provider).
///
/// Usage:
/// ```swift
/// let client = RSSFeedClient.shared
/// let items = try await client.fetchFeed(
///     url: URL(string: "https://techcrunch.com/feed/")!,
///     sourceName: "TechCrunch"
/// )
/// ```
///
/// - SeeAlso: `RSSItem` for the parsed response model
actor RSSFeedClient {

    // MARK: - Shared Instance

    static let shared = RSSFeedClient()

    // MARK: - Initialization

    private init() {}

    // MARK: - Public API

    /// Fetches and parses an RSS or Atom feed from the given URL.
    ///
    /// - Parameters:
    ///   - url: The feed URL to fetch.
    ///   - sourceName: Display name for the feed source.
    /// - Returns: Array of parsed `RSSItem` structs.
    func fetchFeed(url: URL, sourceName: String) async throws -> [RSSItem] {
        let endpoint = Endpoint(
            baseURL: url,
            path: "",
            method: .get,
            headers: [
                "Accept": "application/rss+xml, application/atom+xml, application/xml, text/xml, */*",
                "User-Agent": "Hermes/1.0 (RSS Reader; +https://theway.ink)"
            ],
            provider: .rss
        )

        let data = try await NetworkClient.shared.requestData(endpoint)

        // Detect HTML responses — some feeds redirect to HTML pages
        // when they don't receive proper RSS-client headers or when the
        // feed URL has been deprecated by the publisher.
        if let prefix = String(data: data.prefix(256), encoding: .utf8),
           prefix.lowercased().contains("<!doctype html") || prefix.lowercased().contains("<html") {
            os.Logger.content.warning("RSS feed '\(sourceName)' returned HTML instead of XML (\(data.count) bytes). Feed URL may be invalid or redirecting: \(url.absoluteString)")
            return []
        }

        let items = await RSSXMLParser.parse(data: data, sourceName: sourceName)

        if items.isEmpty {
            let preview = String(data: data.prefix(500), encoding: .utf8) ?? "(binary data)"
            os.Logger.content.warning("RSS feed '\(sourceName)' returned data (\(data.count) bytes) but 0 items. Preview: \(preview)")
        } else {
            os.Logger.content.info("RSS feed '\(sourceName)' returned \(items.count) items")
        }

        return items
    }

    /// Fetches multiple feeds concurrently and merges results.
    ///
    /// Individual feed failures are silently ignored — the method
    /// returns whatever feeds succeeded.
    ///
    /// - Parameter feeds: Array of (URL, source name) tuples.
    /// - Returns: Merged array of `RSSItem` from all successful feeds.
    func fetchFeeds(_ feeds: [(url: URL, sourceName: String)]) async -> [RSSItem] {
        await withTaskGroup(of: [RSSItem].self) { group in
            for feed in feeds {
                group.addTask { [self] in
                    let feedURL = feed.url.absoluteString

                    // Skip auto-disabled feeds
                    if await FeedHealthTracker.shared.isDisabled(feedURL: feedURL) {
                        os.Logger.content.info("RSS feed '\(feed.sourceName)' skipped (auto-disabled after repeated failures)")
                        return []
                    }

                    do {
                        let items = try await self.fetchFeed(url: feed.url, sourceName: feed.sourceName)
                        await FeedHealthTracker.shared.recordSuccess(
                            feedName: feed.sourceName,
                            feedURL: feedURL,
                            itemCount: items.count
                        )
                        return items
                    } catch {
                        os.Logger.content.warning("RSS feed '\(feed.sourceName)' failed: \(error.localizedDescription)")
                        await FeedHealthTracker.shared.recordFailure(
                            feedName: feed.sourceName,
                            feedURL: feedURL,
                            error: error.localizedDescription
                        )
                        return []
                    }
                }
            }

            var allItems: [RSSItem] = []
            for await items in group {
                allItems.append(contentsOf: items)
            }
            return allItems
        }
    }
}

// MARK: - RSS XML Parser

/// Delegate-based XML parser for RSS 2.0 and Atom feeds.
///
/// Handles both RSS 2.0 (`<item>`) and Atom (`<entry>`) formats
/// by detecting the root element and adjusting parsing accordingly.
final class RSSXMLParser: NSObject, XMLParserDelegate, @unchecked Sendable {

    // MARK: - State

    private var items: [RSSItem] = []
    private var currentElement = ""
    private var currentText = ""
    private var sourceName: String

    // Item fields being collected
    private var itemTitle = ""
    private var itemLink = ""
    private var itemDescription = ""
    private var itemAuthor: String?
    private var itemPubDate: Date?
    private var itemGuid: String?
    private var itemImageURL: String?
    private var itemCategories: [String] = []

    // Nesting tracking
    private var insideItem = false
    private var isAtomFeed = false

    // MARK: - Date Formatters

    /// RFC 822 date formatter used by RSS 2.0.
    private static let rfc822Formatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
        return formatter
    }()

    /// Alternate RFC 822 format without day name.
    private static let rfc822AltFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "dd MMM yyyy HH:mm:ss Z"
        return formatter
    }()

    /// ISO 8601 formatter for Atom feeds.
    private static let iso8601Formatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    // MARK: - Initialization

    private init(sourceName: String) {
        self.sourceName = sourceName
        super.init()
    }

    // MARK: - Parse

    /// Parses RSS/Atom XML data into an array of items.
    ///
    /// - Parameters:
    ///   - data: Raw XML data from the feed.
    ///   - sourceName: Display name for the feed source.
    /// - Returns: Parsed items, or empty array on parse failure.
    static func parse(data: Data, sourceName: String) -> [RSSItem] {
        let parser = RSSXMLParser(sourceName: sourceName)
        let xmlParser = XMLParser(data: data)
        xmlParser.delegate = parser
        xmlParser.parse()
        return parser.items
    }

    // MARK: - XMLParserDelegate

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        currentElement = elementName
        currentText = ""

        switch elementName {
        case "feed":
            isAtomFeed = true

        case "item", "entry":
            insideItem = true
            resetItemFields()

        case "enclosure" where insideItem:
            // RSS media enclosure (images, audio)
            if let url = attributeDict["url"],
               let type = attributeDict["type"],
               type.hasPrefix("image/") {
                itemImageURL = url
            }

        case "media:thumbnail" where insideItem, "media:content" where insideItem:
            if let url = attributeDict["url"] {
                itemImageURL = url
            }

        case "link" where insideItem && isAtomFeed:
            // Atom feeds put the link in an href attribute
            if let href = attributeDict["href"],
               attributeDict["rel"] == nil || attributeDict["rel"] == "alternate" {
                itemLink = href
            }

        default:
            break
        }
    }

    func parser(
        _ parser: XMLParser,
        foundCharacters string: String
    ) {
        currentText += string
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)

        if elementName == "item" || elementName == "entry" {
            let item = RSSItem(
                title: itemTitle,
                link: itemLink,
                description: stripHTMLTags(from: itemDescription),
                author: itemAuthor,
                pubDate: itemPubDate,
                guid: itemGuid ?? itemLink,
                imageURL: itemImageURL,
                categories: itemCategories,
                sourceName: sourceName
            )
            items.append(item)
            insideItem = false
            return
        }

        guard insideItem else { return }

        switch elementName {
        case "title":
            itemTitle = trimmed.htmlEntityDecoded

        case "link" where !isAtomFeed:
            itemLink = trimmed

        case "description", "summary", "content":
            if itemDescription.isEmpty {
                itemDescription = trimmed
            }

        case "dc:creator", "author", "name":
            if itemAuthor == nil {
                itemAuthor = trimmed
            }

        case "pubDate":
            itemPubDate = Self.rfc822Formatter.date(from: trimmed)
                ?? Self.rfc822AltFormatter.date(from: trimmed)

        case "published", "updated":
            if itemPubDate == nil {
                itemPubDate = Self.iso8601Formatter.date(from: trimmed)
            }

        case "guid", "id":
            itemGuid = trimmed

        case "category":
            if !trimmed.isEmpty {
                itemCategories.append(trimmed)
            }

        default:
            break
        }
    }

    // MARK: - Helpers

    private func resetItemFields() {
        itemTitle = ""
        itemLink = ""
        itemDescription = ""
        itemAuthor = nil
        itemPubDate = nil
        itemGuid = nil
        itemImageURL = nil
        itemCategories = []
    }

    /// Strips HTML tags from a string and decodes entities for plain-text display.
    private func stripHTMLTags(from string: String) -> String {
        string.replacingOccurrences(
            of: "<[^>]+>",
            with: "",
            options: .regularExpression
        )
        .htmlEntityDecoded
        .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
