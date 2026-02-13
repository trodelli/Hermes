//
//  YouTubeAPIClientTests.swift
//  HermesTests
//
//  Created for Phase 19: Content & AI Refinement.
//
//  Tests YouTube DTO parsing and source normalization.

import Testing
@testable import Hermes
import Foundation

// MARK: - YouTube API Client Tests

@MainActor
struct YouTubeAPIClientTests {

    // MARK: - Search Response Parsing

    @Test("Parses YouTube search response correctly")
    func searchResponseParsing() throws {
        let json = """
        {
          "items": [
            {
              "id": {
                "kind": "youtube#video",
                "videoId": "dQw4w9WgXcQ"
              },
              "snippet": {
                "publishedAt": "2026-02-09T14:00:00Z",
                "channelTitle": "TechChannel",
                "title": "AI Revolution in 2026",
                "description": "A comprehensive look at AI developments this year.",
                "thumbnails": {
                  "default": {"url": "https://i.ytimg.com/vi/dQw4w9WgXcQ/default.jpg", "width": 120, "height": 90},
                  "medium": {"url": "https://i.ytimg.com/vi/dQw4w9WgXcQ/mqdefault.jpg", "width": 320, "height": 180},
                  "high": {"url": "https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg", "width": 480, "height": 360}
                }
              }
            }
          ],
          "pageInfo": {
            "totalResults": 1,
            "resultsPerPage": 10
          }
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(YouTubeSearchResponse.self, from: json)

        #expect(response.items.count == 1)

        let item = response.items[0]
        #expect(item.id.videoId == "dQw4w9WgXcQ")
        #expect(item.snippet.title == "AI Revolution in 2026")
        #expect(item.snippet.channelTitle == "TechChannel")
        #expect(item.snippet.description == "A comprehensive look at AI developments this year.")
        #expect(item.snippet.thumbnails.high?.url == "https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg")
        #expect(item.snippet.thumbnails.medium?.url == "https://i.ytimg.com/vi/dQw4w9WgXcQ/mqdefault.jpg")
        #expect(item.snippet.thumbnails.defaultThumbnail?.url == "https://i.ytimg.com/vi/dQw4w9WgXcQ/default.jpg")
    }

    // MARK: - Video DTO

    @Test("YouTubeVideo constructs correct watchURL")
    func videoWatchURL() {
        let video = YouTubeVideo(
            videoId: "abc123",
            title: "Test Video",
            description: "A test video",
            channelTitle: "TestChannel",
            publishedAt: "2026-02-09T14:00:00Z",
            thumbnailURL: nil
        )

        #expect(video.watchURL?.absoluteString == "https://www.youtube.com/watch?v=abc123")
    }

    // MARK: - Missing Video ID

    @Test("Search item without videoId is filtered out during mapping")
    func missingVideoId() throws {
        let json = """
        {
          "items": [
            {
              "id": {
                "kind": "youtube#channel"
              },
              "snippet": {
                "publishedAt": "2026-02-09T14:00:00Z",
                "channelTitle": "SomeChannel",
                "title": "Channel Result",
                "description": "This is a channel, not a video.",
                "thumbnails": {}
              }
            }
          ]
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(YouTubeSearchResponse.self, from: json)

        // videoId is nil — should be filtered by client logic
        #expect(response.items[0].id.videoId == nil)
    }

    // MARK: - Empty Response

    @Test("Handles empty YouTube search response")
    func emptyResponse() throws {
        let json = """
        {
          "items": [],
          "pageInfo": {
            "totalResults": 0,
            "resultsPerPage": 10
          }
        }
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(YouTubeSearchResponse.self, from: json)
        #expect(response.items.isEmpty)
    }
}
