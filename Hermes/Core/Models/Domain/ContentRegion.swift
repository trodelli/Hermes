//
//  ContentRegion.swift
//  Hermes
//
//  Created on 09/02/2026.
//
//  Purpose: Region classification for content geographic filtering.
//

import Foundation

// MARK: - Content Region

/// Geographic regions for content filtering.
///
/// Used as a filter dimension in Home, News, and Markets views
/// to allow users to focus on specific geographic areas.
enum ContentRegion: String, Codable, CaseIterable, Sendable {
    case americas = "Americas"
    case europe = "Europe"
    case middleEast = "Middle East"
    case africa = "Africa"
    case asiaPacific = "Asia Pacific"
    case global = "Global"

    /// SF Symbol for the region.
    var icon: String {
        switch self {
        case .americas: return "globe.americas"
        case .europe: return "globe.europe.africa"
        case .middleEast: return "globe.europe.africa"
        case .africa: return "globe.europe.africa"
        case .asiaPacific: return "globe.asia.australia"
        case .global: return "globe"
        }
    }

    /// Keywords used to classify content into this region.
    var keywords: Set<String> {
        switch self {
        case .americas:
            return ["united states", "u.s.", "us ", "usa", "canada", "brazil", "mexico",
                    "silicon valley", "wall street", "washington", "new york", "san francisco",
                    "seattle", "austin", "boston", "latin america", "south america",
                    "american", "canadian", "brazilian"]
        case .europe:
            return ["europe", "european", "eu ", "uk ", "britain", "british", "germany", "german",
                    "france", "french", "london", "berlin", "paris", "brussels",
                    "sweden", "finland", "netherlands", "switzerland", "ireland",
                    "spain", "italy", "poland", "norway", "denmark", "gdpr"]
        case .middleEast:
            return ["middle east", "saudi", "uae", "dubai", "abu dhabi", "qatar",
                    "israel", "tel aviv", "turkish", "turkey", "iran", "iraq",
                    "kuwait", "bahrain", "oman", "jordan", "lebanon", "neom"]
        case .africa:
            return ["africa", "african", "nigeria", "kenya", "south africa",
                    "egypt", "cairo", "lagos", "nairobi", "cape town",
                    "ethiopia", "ghana", "morocco", "rwanda", "tanzania"]
        case .asiaPacific:
            return ["china", "chinese", "japan", "japanese", "korea", "korean",
                    "india", "indian", "singapore", "taiwan", "tsmc", "alibaba",
                    "tencent", "baidu", "bytedance", "sony", "samsung",
                    "australia", "australian", "sydney", "tokyo", "beijing",
                    "shanghai", "bangalore", "hong kong", "southeast asia",
                    "vietnam", "indonesia", "thailand", "asean"]
        case .global:
            return []
        }
    }

    /// Classifies content into a region based on title and excerpt text.
    static func classify(title: String, excerpt: String, source: String) -> ContentRegion {
        let combined = (title + " " + excerpt + " " + source).lowercased()

        var bestMatch: ContentRegion = .global
        var bestScore = 0

        for region in ContentRegion.allCases where region != .global {
            let score = region.keywords.filter { combined.contains($0) }.count
            if score > bestScore {
                bestScore = score
                bestMatch = region
            }
        }

        return bestScore > 0 ? bestMatch : .global
    }
}
