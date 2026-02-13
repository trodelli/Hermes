//
//  CompanyDiscoveryService.swift
//  Hermes
//
//  Created on 09/02/2026.
//
//  Purpose: Dynamic AI company detection from news pipeline.
//  Maintains a seed list and discovers new companies from content.
//

import Foundation
import os.log

// MARK: - Company Segment

enum CompanySegment: String, Codable, CaseIterable {
    case foundationModels = "Foundation Models"
    case aiInfrastructure = "AI Infrastructure"
    case semiconductors = "Semiconductors"
    case aiApplications = "AI Applications"
    case defenseAI = "Defense & Security AI"
    case aiETFs = "AI ETFs & Indexes"
    case cloudPlatforms = "Cloud Platforms"
}

// MARK: - Tracked Company

struct TrackedCompany: Identifiable, Codable {
    let id: String // ticker symbol
    let name: String
    let segment: CompanySegment
    let ticker: String
    var isUserAdded: Bool = false
}

// MARK: - Company Discovery Service

actor CompanyDiscoveryService {
    static let shared = CompanyDiscoveryService()

    /// Seed list of major AI companies.
    let seedCompanies: [TrackedCompany] = [
        // Foundation Models
        TrackedCompany(id: "MSFT", name: "Microsoft", segment: .foundationModels, ticker: "MSFT"),
        TrackedCompany(id: "GOOGL", name: "Alphabet (Google)", segment: .foundationModels, ticker: "GOOGL"),
        TrackedCompany(id: "META", name: "Meta Platforms", segment: .foundationModels, ticker: "META"),
        TrackedCompany(id: "AMZN", name: "Amazon", segment: .foundationModels, ticker: "AMZN"),
        TrackedCompany(id: "AAPL", name: "Apple", segment: .foundationModels, ticker: "AAPL"),

        // AI Infrastructure
        TrackedCompany(id: "SNOW", name: "Snowflake", segment: .aiInfrastructure, ticker: "SNOW"),
        TrackedCompany(id: "DDOG", name: "Datadog", segment: .aiInfrastructure, ticker: "DDOG"),
        TrackedCompany(id: "MDB", name: "MongoDB", segment: .aiInfrastructure, ticker: "MDB"),
        TrackedCompany(id: "PLTR", name: "Palantir", segment: .aiInfrastructure, ticker: "PLTR"),

        // Semiconductors
        TrackedCompany(id: "NVDA", name: "NVIDIA", segment: .semiconductors, ticker: "NVDA"),
        TrackedCompany(id: "AMD", name: "AMD", segment: .semiconductors, ticker: "AMD"),
        TrackedCompany(id: "TSM", name: "TSMC", segment: .semiconductors, ticker: "TSM"),
        TrackedCompany(id: "AVGO", name: "Broadcom", segment: .semiconductors, ticker: "AVGO"),
        TrackedCompany(id: "INTC", name: "Intel", segment: .semiconductors, ticker: "INTC"),
        TrackedCompany(id: "ARM", name: "ARM Holdings", segment: .semiconductors, ticker: "ARM"),
        TrackedCompany(id: "MRVL", name: "Marvell", segment: .semiconductors, ticker: "MRVL"),

        // AI Applications
        TrackedCompany(id: "CRM", name: "Salesforce", segment: .aiApplications, ticker: "CRM"),
        TrackedCompany(id: "ADBE", name: "Adobe", segment: .aiApplications, ticker: "ADBE"),
        TrackedCompany(id: "NOW", name: "ServiceNow", segment: .aiApplications, ticker: "NOW"),
        TrackedCompany(id: "PANW", name: "Palo Alto Networks", segment: .aiApplications, ticker: "PANW"),
        TrackedCompany(id: "UBER", name: "Uber", segment: .aiApplications, ticker: "UBER"),

        // Defense & Security AI
        TrackedCompany(id: "LMT", name: "Lockheed Martin", segment: .defenseAI, ticker: "LMT"),
        TrackedCompany(id: "RTX", name: "RTX (Raytheon)", segment: .defenseAI, ticker: "RTX"),
        TrackedCompany(id: "NOC", name: "Northrop Grumman", segment: .defenseAI, ticker: "NOC"),

        // Cloud Platforms
        TrackedCompany(id: "ORCL", name: "Oracle", segment: .cloudPlatforms, ticker: "ORCL"),
        TrackedCompany(id: "IBM", name: "IBM", segment: .cloudPlatforms, ticker: "IBM"),

        // AI ETFs
        TrackedCompany(id: "BOTZ", name: "Global X Robotics & AI ETF", segment: .aiETFs, ticker: "BOTZ"),
        TrackedCompany(id: "AIQ", name: "Global X AI & Technology ETF", segment: .aiETFs, ticker: "AIQ"),
    ]

    /// Discovers company mentions in content items.
    ///
    /// Scans for funding and M&A signals that indicate new companies
    /// worth tracking. Extracts company names from context surrounding
    /// the trigger keywords rather than inserting the entire headline.
    func discoverCompanies(from items: [ContentItem]) -> [String] {
        var discovered: Set<String> = []

        // Patterns that extract the company name before the keyword
        // e.g., "Acme Corp raises $50M" → "Acme Corp"
        let extractionPatterns: [(pattern: String, groupIndex: Int)] = [
            (#"([A-Z][A-Za-z\s&\.]+?)\s+(?:raises?|raised)\s+\$"#, 1),
            (#"([A-Z][A-Za-z\s&\.]+?)\s+(?:series [a-f])"#, 1),
            (#"([A-Z][A-Za-z\s&\.]+?)\s+(?:files?|filed)\s+(?:for\s+)?ipo"#, 1),
            (#"([A-Z][A-Za-z\s&\.]+?)\s+(?:acquires?|acquired)"#, 1),
            (#"([A-Z][A-Za-z\s&\.]+?)\s+(?:to merge|merger with)"#, 1),
            (#"acquired by\s+([A-Z][A-Za-z\s&\.]+)"#, 1),
        ]

        for item in items {
            let text = item.title + " " + item.rawExcerpt

            for (pattern, groupIndex) in extractionPatterns {
                guard let regex = try? NSRegularExpression(
                    pattern: pattern,
                    options: .caseInsensitive
                ) else { continue }

                let range = NSRange(text.startIndex..., in: text)
                let matches = regex.matches(in: text, range: range)

                for match in matches {
                    guard match.numberOfRanges > groupIndex,
                          let captureRange = Range(match.range(at: groupIndex), in: text) else {
                        continue
                    }

                    let name = String(text[captureRange])
                        .trimmingCharacters(in: .whitespaces)

                    // Skip very short matches (likely false positives)
                    // and known seed companies
                    guard name.count >= 3,
                          !seedCompanies.contains(where: {
                              $0.name.localizedCaseInsensitiveContains(name)
                          }) else {
                        continue
                    }

                    discovered.insert(name)
                }
            }
        }

        Logger.content.debug("CompanyDiscoveryService: discovered \(discovered.count) potential company mentions")
        return Array(discovered)
    }

    /// Returns companies grouped by segment.
    func companiesBySegment() -> [CompanySegment: [TrackedCompany]] {
        Dictionary(grouping: seedCompanies, by: \.segment)
    }

    /// Returns all companies as a flat list.
    func allCompanies() -> [TrackedCompany] {
        seedCompanies
    }

    /// Searches for a company by ticker or name.
    func search(_ query: String) -> [TrackedCompany] {
        let lowercased = query.lowercased()
        return seedCompanies.filter { company in
            company.ticker.lowercased().contains(lowercased) ||
            company.name.lowercased().contains(lowercased)
        }
    }
}

