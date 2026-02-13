//
//  ArxivClient.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import os

// MARK: - arXiv Client

/// Actor-isolated client for the arXiv research paper API.
///
/// Fetches scholarly articles from `export.arxiv.org/api/query`
/// using Atom XML feed responses. No API key required — arXiv
/// is open access.
///
/// Rate limited to 1 request per 3 seconds via `RateLimiter`
/// with `.arXiv` provider (respectful crawling policy).
///
/// - SeeAlso: `AppConstants.API.ArXiv` for endpoint configuration
/// - SeeAlso: `ArxivEntry` for parsed response model
actor ArxivClient {

    // MARK: - Shared Instance

    static let shared = ArxivClient()

    // MARK: - Initialization

    private init() {}

    // MARK: - Logging

    private let logger = Logger(subsystem: "theway.ink.Hermes", category: "content")

    // MARK: - Public API

    /// Searches arXiv for papers matching the given categories and keywords.
    ///
    /// - Parameters:
    ///   - categories: arXiv category codes (e.g., `cs.AI`, `q-fin.GN`).
    ///   - keywords: Additional keyword terms to refine the search.
    ///   - maxResults: Maximum papers to return (default 20).
    ///   - sortBy: Sort order — `relevance`, `lastUpdatedDate`, or `submittedDate`.
    /// - Returns: Array of parsed `ArxivEntry` structs.
    func searchPapers(
        categories: [String],
        keywords: [String] = [],
        maxResults: Int = 20,
        sortBy: String = "submittedDate"
    ) async throws -> [ArxivEntry] {
        let searchQuery = buildSearchQuery(categories: categories, keywords: keywords)

        let endpoint = Endpoint(
            baseURL: AppConstants.API.ArXiv.baseURL,
            path: AppConstants.API.ArXiv.searchPath,
            method: .get,
            queryParameters: [
                "search_query": searchQuery,
                "start": "0",
                "max_results": String(min(maxResults, 100)),
                "sortBy": sortBy,
                "sortOrder": "descending"
            ],
            provider: .arXiv
        )

        let data = try await NetworkClient.shared.requestData(endpoint)
        let entries = await ArxivXMLParser.parse(data: data)

        logger.info("arXiv returned \(entries.count) papers for: \(searchQuery)")
        return entries
    }

    // MARK: - Query Construction

    /// Builds an arXiv API search query string.
    ///
    /// Format: `cat:cs.AI+OR+cat:q-fin.GN+AND+all:keyword`
    private func buildSearchQuery(categories: [String], keywords: [String]) -> String {
        var parts: [String] = []

        if !categories.isEmpty {
            let catQuery = categories.map { "cat:\($0)" }.joined(separator: "+OR+")
            parts.append("(\(catQuery))")
        }

        if !keywords.isEmpty {
            let kwQuery = keywords.map { "all:\($0)" }.joined(separator: "+OR+")
            parts.append("(\(kwQuery))")
        }

        return parts.isEmpty ? "cat:cs.AI" : parts.joined(separator: "+AND+")
    }
}

// MARK: - arXiv XML Parser

/// Delegate-based XML parser for arXiv Atom feed responses.
///
/// arXiv returns Atom XML, not JSON. This parser extracts
/// `<entry>` elements into `ArxivEntry` structs.
final class ArxivXMLParser: NSObject, XMLParserDelegate, @unchecked Sendable {

    // MARK: - State

    private var entries: [ArxivEntry] = []
    private var currentElement = ""
    private var currentText = ""

    // Entry fields being collected
    private var entryID = ""
    private var entryTitle = ""
    private var entrySummary = ""
    private var entryAuthors: [String] = []
    private var entryPublished: Date?
    private var entryUpdated: Date?
    private var entryCategories: [String] = []
    private var entryPrimaryCategory = ""
    private var entryLinks: [ArxivLink] = []

    // Nesting tracking
    private var insideEntry = false
    private var insideAuthor = false

    // MARK: - Date Formatter

    private static let dateFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter
    }()

    // MARK: - Parse

    /// Parses arXiv Atom XML data into an array of entries.
    ///
    /// - Parameter data: Raw XML data from the arXiv API.
    /// - Returns: Parsed entries, or empty array on parse failure.
    static func parse(data: Data) -> [ArxivEntry] {
        let parser = ArxivXMLParser()
        let xmlParser = XMLParser(data: data)
        xmlParser.delegate = parser
        xmlParser.parse()
        return parser.entries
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
        case "entry":
            insideEntry = true
            resetEntryFields()

        case "author":
            insideAuthor = true

        case "link" where insideEntry:
            let link = ArxivLink(
                href: attributeDict["href"] ?? "",
                rel: attributeDict["rel"],
                type: attributeDict["type"],
                title: attributeDict["title"]
            )
            entryLinks.append(link)

        case "category" where insideEntry:
            if let term = attributeDict["term"] {
                entryCategories.append(term)
            }

        case "arxiv:primary_category":
            if let term = attributeDict["term"] {
                entryPrimaryCategory = term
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

        switch elementName {
        case "entry":
            let entry = ArxivEntry(
                arxivID: entryID,
                title: entryTitle.replacingOccurrences(of: "\n", with: " ")
                    .trimmingCharacters(in: .whitespaces),
                summary: entrySummary.replacingOccurrences(of: "\n", with: " ")
                    .trimmingCharacters(in: .whitespaces),
                authors: entryAuthors,
                published: entryPublished ?? .now,
                updated: entryUpdated ?? .now,
                categories: entryCategories,
                primaryCategory: entryPrimaryCategory,
                links: entryLinks
            )
            entries.append(entry)
            insideEntry = false

        case "id" where insideEntry:
            entryID = trimmed

        case "title" where insideEntry:
            entryTitle = trimmed

        case "summary" where insideEntry:
            entrySummary = trimmed

        case "name" where insideAuthor:
            entryAuthors.append(trimmed)

        case "author":
            insideAuthor = false

        case "published" where insideEntry:
            entryPublished = Self.dateFormatter.date(from: trimmed)

        case "updated" where insideEntry:
            entryUpdated = Self.dateFormatter.date(from: trimmed)

        default:
            break
        }
    }

    // MARK: - Helpers

    private func resetEntryFields() {
        entryID = ""
        entryTitle = ""
        entrySummary = ""
        entryAuthors = []
        entryPublished = nil
        entryUpdated = nil
        entryCategories = []
        entryPrimaryCategory = ""
        entryLinks = []
    }
}
