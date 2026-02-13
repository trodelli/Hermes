//
//  EndpointTests.swift
//  HermesTests
//
//  Created for Phase 2: Data Source Reliability — Task 2.8.
//
//  Verifies that the Endpoint URL construction does not add
//  trailing slashes when `path` is empty. This is critical for
//  servers like Simplecast that treat `url/` as a different
//  resource than `url`.
//

import XCTest
@testable import Hermes

final class EndpointTests: XCTestCase {

    // MARK: - Trailing Slash Tests

    /// Confirms that an Endpoint with an empty path preserves the base URL exactly.
    ///
    /// Regression test for the trailing slash bug where
    /// `URL.appendingPathComponent("")` silently appended `/`,
    /// causing Simplecast (and similar servers) to return 404.
    func testEmptyPathPreservesBaseURL() throws {
        let baseURL = URL(string: "https://feeds.simplecast.com/l2i9YnTd")!

        let endpoint = Endpoint(
            baseURL: baseURL,
            path: "",
            method: .get,
            provider: .rss
        )

        let request = endpoint.urlRequest

        // The request URL must not have a trailing slash
        XCTAssertEqual(request.url?.absoluteString, "https://feeds.simplecast.com/l2i9YnTd")
        XCTAssertFalse(request.url!.absoluteString.hasSuffix("/l2i9YnTd/"),
                       "Empty path must not add a trailing slash")
    }

    /// Confirms that an Endpoint with a non-empty path appends it correctly.
    func testNonEmptyPathAppendsCorrectly() throws {
        let baseURL = URL(string: "https://api.example.com")!

        let endpoint = Endpoint(
            baseURL: baseURL,
            path: "v2/articles",
            method: .get,
            provider: .rss
        )

        let request = endpoint.urlRequest

        XCTAssertTrue(request.url!.absoluteString.contains("v2/articles"),
                      "Non-empty path should be appended to the base URL")
    }

    /// Confirms that feed URLs are preserved exactly as configured.
    func testFeedURLsPreservedWithoutModification() throws {
        let feedURLs = [
            "https://feeds.simplecast.com/l2i9YnTd",
            "https://feeds.bbci.co.uk/news/business/rss.xml",
            "https://www.wired.com/feed/rss",
        ]

        for urlString in feedURLs {
            let baseURL = URL(string: urlString)!
            let endpoint = Endpoint(
                baseURL: baseURL,
                path: "",
                method: .get,
                provider: .rss
            )
            let request = endpoint.urlRequest

            XCTAssertEqual(request.url?.absoluteString, urlString,
                           "Feed URL '\(urlString)' should be used without modification")
        }
    }

    /// Confirms that query parameters do not add a trailing slash to the base.
    func testQueryParametersDoNotAddTrailingSlash() throws {
        let baseURL = URL(string: "https://newsapi.org/v2/everything")!

        let endpoint = Endpoint(
            baseURL: baseURL,
            path: "",
            method: .get,
            queryParameters: ["q": "AI", "pageSize": "25"],
            provider: .newsAPI
        )

        let request = endpoint.urlRequest
        let urlString = request.url!.absoluteString

        // Should start with the base URL (no trailing slash before ?)
        XCTAssertTrue(urlString.hasPrefix("https://newsapi.org/v2/everything?"),
                      "Query parameters should follow the base URL directly, not after a trailing slash")
    }
}
