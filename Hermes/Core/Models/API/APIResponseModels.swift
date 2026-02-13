//
//  APIResponseModels.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 09/02/2026 — Replaced all @preconcurrency Decodable
//  with explicit nonisolated init(from:) to prevent EXC_BREAKPOINT
//  crashes from Swift 6 runtime executor checks.
//
//  Purpose: Third-party API response DTOs with isolation-safe Decodable.
//

import Foundation

// MARK: - NewsAPI Response Models

/// Top-level response from the NewsAPI `/v2/everything` and `/v2/top-headlines` endpoints.
struct NewsAPIResponse: Decodable, Sendable {
    let status: String
    let totalResults: Int
    let articles: [NewsAPIArticle]

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decode(String.self, forKey: .status)
        totalResults = try container.decode(Int.self, forKey: .totalResults)
        articles = try container.decode([NewsAPIArticle].self, forKey: .articles)
    }

    private enum CodingKeys: String, CodingKey {
        case status, totalResults, articles
    }
}

/// A single article from NewsAPI.
struct NewsAPIArticle: Decodable, Sendable {
    let source: NewsAPISource
    let author: String?
    let title: String?
    let description: String?
    let url: String?
    let urlToImage: String?
    let publishedAt: String?
    let content: String?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        source = try container.decode(NewsAPISource.self, forKey: .source)
        author = try container.decodeIfPresent(String.self, forKey: .author)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        url = try container.decodeIfPresent(String.self, forKey: .url)
        urlToImage = try container.decodeIfPresent(String.self, forKey: .urlToImage)
        publishedAt = try container.decodeIfPresent(String.self, forKey: .publishedAt)
        content = try container.decodeIfPresent(String.self, forKey: .content)
    }

    private enum CodingKeys: String, CodingKey {
        case source, author, title, description, url, urlToImage, publishedAt, content
    }
}

/// Source attribution from NewsAPI.
struct NewsAPISource: Decodable, Sendable {
    let id: String?
    let name: String?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        name = try container.decodeIfPresent(String.self, forKey: .name)
    }

    private enum CodingKeys: String, CodingKey {
        case id, name
    }
}

// MARK: - Alpha Vantage Response Models

/// Response from Alpha Vantage `GLOBAL_QUOTE` function.
///
/// Alpha Vantage uses unusual key names like "01. symbol" and
/// "05. price" — the CodingKeys map these to clean Swift properties.
struct AlphaVantageGlobalQuoteResponse: Decodable, Sendable {
    let globalQuote: AlphaVantageQuote

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        globalQuote = try container.decode(AlphaVantageQuote.self, forKey: .globalQuote)
    }

    enum CodingKeys: String, CodingKey {
        case globalQuote = "Global Quote"
    }
}

/// A single stock quote from Alpha Vantage.
struct AlphaVantageQuote: Decodable, Sendable {
    let symbol: String
    let open: String
    let high: String
    let low: String
    let price: String
    let volume: String
    let latestTradingDay: String
    let previousClose: String
    let change: String
    let changePercent: String

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        symbol = try container.decode(String.self, forKey: .symbol)
        open = try container.decode(String.self, forKey: .open)
        high = try container.decode(String.self, forKey: .high)
        low = try container.decode(String.self, forKey: .low)
        price = try container.decode(String.self, forKey: .price)
        volume = try container.decode(String.self, forKey: .volume)
        latestTradingDay = try container.decode(String.self, forKey: .latestTradingDay)
        previousClose = try container.decode(String.self, forKey: .previousClose)
        change = try container.decode(String.self, forKey: .change)
        changePercent = try container.decode(String.self, forKey: .changePercent)
    }

    enum CodingKeys: String, CodingKey {
        case symbol = "01. symbol"
        case open = "02. open"
        case high = "03. high"
        case low = "04. low"
        case price = "05. price"
        case volume = "06. volume"
        case latestTradingDay = "07. latest trading day"
        case previousClose = "08. previous close"
        case change = "09. change"
        case changePercent = "10. change percent"
    }
}

/// Response from Alpha Vantage `TIME_SERIES_DAILY` function.
struct AlphaVantageTimeSeriesResponse: Decodable, Sendable {
    let metaData: AlphaVantageMetaData
    let timeSeries: [String: AlphaVantageDailyData]

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        metaData = try container.decode(AlphaVantageMetaData.self, forKey: .metaData)
        timeSeries = try container.decode([String: AlphaVantageDailyData].self, forKey: .timeSeries)
    }

    enum CodingKeys: String, CodingKey {
        case metaData = "Meta Data"
        case timeSeries = "Time Series (Daily)"
    }
}

/// Metadata from an Alpha Vantage time series response.
struct AlphaVantageMetaData: Decodable, Sendable {
    let symbol: String
    let lastRefreshed: String

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        symbol = try container.decode(String.self, forKey: .symbol)
        lastRefreshed = try container.decode(String.self, forKey: .lastRefreshed)
    }

    enum CodingKeys: String, CodingKey {
        case symbol = "2. Symbol"
        case lastRefreshed = "3. Last Refreshed"
    }
}

/// A single day's OHLCV data from Alpha Vantage.
struct AlphaVantageDailyData: Decodable, Sendable {
    let open: String
    let high: String
    let low: String
    let close: String
    let volume: String

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        open = try container.decode(String.self, forKey: .open)
        high = try container.decode(String.self, forKey: .high)
        low = try container.decode(String.self, forKey: .low)
        close = try container.decode(String.self, forKey: .close)
        volume = try container.decode(String.self, forKey: .volume)
    }

    enum CodingKeys: String, CodingKey {
        case open = "1. open"
        case high = "2. high"
        case low = "3. low"
        case close = "4. close"
        case volume = "5. volume"
    }
}

// MARK: - Finnhub Response Models

/// Real-time stock quote from Finnhub `/api/v1/quote`.
struct FinnhubQuote: Decodable, Sendable {
    /// Current price
    let c: Double
    /// Change
    let d: Double?
    /// Percent change
    let dp: Double?
    /// High price of the day
    let h: Double
    /// Low price of the day
    let l: Double
    /// Open price of the day
    let o: Double
    /// Previous close price
    let pc: Double
    /// Timestamp
    let t: Int?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        c = try container.decode(Double.self, forKey: .c)
        d = try container.decodeIfPresent(Double.self, forKey: .d)
        dp = try container.decodeIfPresent(Double.self, forKey: .dp)
        h = try container.decode(Double.self, forKey: .h)
        l = try container.decode(Double.self, forKey: .l)
        o = try container.decode(Double.self, forKey: .o)
        pc = try container.decode(Double.self, forKey: .pc)
        t = try container.decodeIfPresent(Int.self, forKey: .t)
    }

    private enum CodingKeys: String, CodingKey {
        case c, d, dp, h, l, o, pc, t
    }
}

/// Company profile from Finnhub `/api/v1/stock/profile2`.
struct FinnhubCompanyProfile: Decodable, Sendable {
    let country: String?
    let currency: String?
    let exchange: String?
    let finnhubIndustry: String?
    let ipo: String?
    let logo: String?
    let marketCapitalization: Double?
    let name: String?
    let phone: String?
    let shareOutstanding: Double?
    let ticker: String?
    let weburl: String?

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        country = try container.decodeIfPresent(String.self, forKey: .country)
        currency = try container.decodeIfPresent(String.self, forKey: .currency)
        exchange = try container.decodeIfPresent(String.self, forKey: .exchange)
        finnhubIndustry = try container.decodeIfPresent(String.self, forKey: .finnhubIndustry)
        ipo = try container.decodeIfPresent(String.self, forKey: .ipo)
        logo = try container.decodeIfPresent(String.self, forKey: .logo)
        marketCapitalization = try container.decodeIfPresent(Double.self, forKey: .marketCapitalization)
        name = try container.decodeIfPresent(String.self, forKey: .name)
        phone = try container.decodeIfPresent(String.self, forKey: .phone)
        shareOutstanding = try container.decodeIfPresent(Double.self, forKey: .shareOutstanding)
        ticker = try container.decodeIfPresent(String.self, forKey: .ticker)
        weburl = try container.decodeIfPresent(String.self, forKey: .weburl)
    }

    private enum CodingKeys: String, CodingKey {
        case country, currency, exchange, finnhubIndustry, ipo, logo
        case marketCapitalization, name, phone, shareOutstanding, ticker, weburl
    }
}

/// Symbol search response from Finnhub `/api/v1/search`.
struct FinnhubSearchResponse: Decodable, Sendable {
    let count: Int
    let result: [FinnhubSearchResult]

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        count = try container.decode(Int.self, forKey: .count)
        result = try container.decode([FinnhubSearchResult].self, forKey: .result)
    }

    private enum CodingKeys: String, CodingKey {
        case count, result
    }
}

/// A single search result from Finnhub.
struct FinnhubSearchResult: Decodable, Sendable {
    let description: String
    let displaySymbol: String
    let symbol: String
    let type: String

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        description = try container.decode(String.self, forKey: .description)
        displaySymbol = try container.decode(String.self, forKey: .displaySymbol)
        symbol = try container.decode(String.self, forKey: .symbol)
        type = try container.decode(String.self, forKey: .type)
    }

    private enum CodingKeys: String, CodingKey {
        case description, displaySymbol, symbol, type
    }
}

// MARK: - arXiv Response Models (XML-parsed)

/// A parsed arXiv paper entry from the Atom XML feed.
///
/// Not `Decodable` — populated by `ArxivXMLParser` using `XMLParser`.
struct ArxivEntry: Sendable {
    let arxivID: String
    let title: String
    let summary: String
    let authors: [String]
    let published: Date
    let updated: Date
    let categories: [String]
    let primaryCategory: String
    let links: [ArxivLink]

    /// The abstract URL for this paper.
    var abstractURL: URL? {
        links.first(where: { $0.rel == "alternate" }).flatMap { URL(string: $0.href) }
    }

    /// The PDF URL for this paper.
    var pdfURL: URL? {
        links.first(where: { $0.title == "pdf" }).flatMap { URL(string: $0.href) }
    }
}

/// A link from an arXiv Atom entry.
struct ArxivLink: Sendable {
    let href: String
    let rel: String?
    let type: String?
    let title: String?
}

// MARK: - RSS Feed Models (XML-parsed)

/// A parsed RSS item from an RSS 2.0 or Atom feed.
///
/// Not `Decodable` — populated by `RSSXMLParser` using `XMLParser`.
struct RSSItem: Sendable {
    let title: String
    let link: String
    let description: String
    let author: String?
    let pubDate: Date?
    let guid: String?
    let imageURL: String?
    let categories: [String]
    let sourceName: String
}
