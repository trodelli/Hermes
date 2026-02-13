//
//  AppConstants.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation
import os.log

// MARK: - App Constants

/// Application-wide constants for Hermes.
///
/// Centralized configuration for API endpoints, rate limits, cache policies,
/// Keychain identifiers, and app metadata. All values that might vary
/// between environments or need team-wide consistency live here.
enum AppConstants {

    // MARK: - App Metadata

    enum App {
        nonisolated static let name = "Hermes"
        nonisolated static let bundleIdentifier = "theway.ink.Hermes"
        nonisolated static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        nonisolated static let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    // MARK: - API Endpoints

    enum API {
        /// Claude API (Anthropic)
        enum Claude {
            nonisolated static let baseURL = URL(string: "https://api.anthropic.com")!
            nonisolated static let messagesPath = "/v1/messages"
            nonisolated static let defaultModel = "claude-sonnet-4-20250514"
            nonisolated static let apiVersion = "2023-06-01"
            nonisolated static let maxTokensDefault = 4096
        }

        /// OpenAI API
        enum OpenAI {
            nonisolated static let baseURL = URL(string: "https://api.openai.com")!
            nonisolated static let chatPath = "/v1/chat/completions"
            nonisolated static let defaultModel = "gpt-4o"
        }

        /// Gemini API (Google)
        enum Gemini {
            nonisolated static let baseURL = URL(string: "https://generativelanguage.googleapis.com")!
            nonisolated static let defaultModel = "gemini-2.0-flash"
        }

        /// NewsAPI
        enum NewsAPI {
            nonisolated static let baseURL = URL(string: "https://newsapi.org")!
            nonisolated static let everythingPath = "/v2/everything"
            nonisolated static let topHeadlinesPath = "/v2/top-headlines"
        }

        /// arXiv
        enum ArXiv {
            nonisolated static let baseURL = URL(string: "https://export.arxiv.org")!
            nonisolated static let searchPath = "/api/query"
        }

        /// Alpha Vantage
        enum AlphaVantage {
            nonisolated static let baseURL = URL(string: "https://www.alphavantage.co")!
            nonisolated static let queryPath = "/query"
        }

        /// Finnhub
        enum Finnhub {
            nonisolated static let baseURL = URL(string: "https://finnhub.io")!
            nonisolated static let quotePath = "/api/v1/quote"
            nonisolated static let searchPath = "/api/v1/search"
            nonisolated static let profilePath = "/api/v1/stock/profile2"
        }

        /// Perigon News API
        enum Perigon {
            nonisolated static let baseURL = URL(string: "https://api.goperigon.com")!
            nonisolated static let allNewsPath = "/v1/all"
            nonisolated static let storiesPath = "/v1/stories/all"
        }

        /// Polygon.io Financial API
        enum Polygon {
            nonisolated static let baseURL = URL(string: "https://api.polygon.io")!
            nonisolated static let tickerPath = "/v2/aggs/ticker"
            nonisolated static let snapshotPath = "/v2/snapshot/locale/us/markets/stocks/tickers"
            nonisolated static let previousClosePath = "/v2/aggs/ticker"
        }

        /// YouTube Data API v3
        enum YouTube {
            nonisolated static let baseURL = URL(string: "https://www.googleapis.com")!
            nonisolated static let searchPath = "/youtube/v3/search"
            nonisolated static let videosPath = "/youtube/v3/videos"
        }
    }

    // MARK: - Rate Limits

    /// Requests per time period for each API provider.
    enum RateLimit {
        /// Claude API — per plan, but we default to conservative limits
        nonisolated static let claudeRequestsPerMinute = 50
        /// NewsAPI free tier: 100 requests per day
        nonisolated static let newsAPIRequestsPerDay = 100
        /// Alpha Vantage free tier: 25 requests per day
        nonisolated static let alphaVantageRequestsPerDay = 25
        /// Finnhub free tier: 60 calls per minute
        nonisolated static let finnhubRequestsPerMinute = 60
        /// arXiv — respectful rate: 1 request per 3 seconds
        nonisolated static let arxivMinIntervalSeconds: TimeInterval = 3.0
        /// RSS feeds — polling interval
        nonisolated static let rssPollIntervalSeconds: TimeInterval = 3600 // 1 hour
        /// Perigon — free tier: 100 requests per day
        nonisolated static let perigonRequestsPerDay = 100
        /// Polygon.io — free tier: 5 requests per minute
        nonisolated static let polygonRequestsPerMinute = 5
        /// YouTube Data API v3 — default quota: 10,000 units/day (search = 100 units)
        nonisolated static let youtubeRequestsPerDay = 100
        /// OpenAI — per-minute request limit (conservative for most tiers)
        nonisolated static let openAIRequestsPerMinute = 60
        /// Gemini — per-minute request limit (generous for Flash tier)
        nonisolated static let geminiRequestsPerMinute = 60
    }

    // MARK: - Cache Configuration

    enum Cache {
        /// Maximum cache size in bytes (500 MB)
        nonisolated static let maxSizeBytes = 500 * 1024 * 1024
        /// Content item retention period (30 days)
        nonisolated static let contentRetentionDays = 30
        /// Market data refresh interval (1 hour)
        nonisolated static let marketDataRefreshSeconds: TimeInterval = 3600
        /// Morning briefing retention count
        nonisolated static let morningBriefingRetentionCount = 7
        /// Enrichment cache lifetime (7 days)
        nonisolated static let enrichmentRetentionDays = 7
        /// Interaction signal retention period (90 days)
        nonisolated static let signalRetentionDays = 90
    }

    // MARK: - Keychain Keys

    enum Keychain {
        nonisolated static let claudeAPIKey = "hermes.claude-api-key"
        nonisolated static let newsAPIKey = "hermes.newsapi-api-key"
        nonisolated static let alphaVantageAPIKey = "hermes.alphavantage-api-key"
        nonisolated static let finnhubAPIKey = "hermes.finnhub-api-key"
        nonisolated static let perigonAPIKey = "hermes.perigon-api-key"
        nonisolated static let polygonAPIKey = "hermes.polygon-api-key"
        nonisolated static let youtubeAPIKey = "hermes.youtube-api-key"
        nonisolated static let serviceName = "theway.ink.Hermes"
    }

    // MARK: - Networking

    enum Network {
        /// Default request timeout (30 seconds)
        nonisolated static let defaultTimeoutSeconds: TimeInterval = 30
        /// Streaming request timeout (120 seconds)
        nonisolated static let streamingTimeoutSeconds: TimeInterval = 120
        /// Maximum retry attempts
        nonisolated static let maxRetryAttempts = 3
        /// Base delay for exponential backoff (1 second)
        nonisolated static let retryBaseDelaySeconds: TimeInterval = 1.0
        /// Maximum delay for exponential backoff (30 seconds)
        nonisolated static let retryMaxDelaySeconds: TimeInterval = 30.0
        /// Backoff multiplier
        nonisolated static let retryBackoffMultiplier: Double = 2.0
        /// HTTP status codes that are retryable
        nonisolated static let retryableStatusCodes: Set<Int> = [429, 500, 502, 503, 504]
    }

    // MARK: - Content Pipeline

    enum Pipeline {
        /// Maximum content items to fetch per source per refresh
        nonisolated static let maxItemsPerSource = 50
        /// Diversity floor — minimum percentage of non-primary-industry content
        nonisolated static let diversityFloorPercent = 15
        /// Maximum enrichment queue size
        nonisolated static let maxEnrichmentQueueSize = 10
        /// Minimum AI relevance score for podcast episodes to be included in the feed.
        /// More lenient than the main news gate to allow broader podcast content through.
        nonisolated static let podcastRelevanceThreshold = 30
        /// Minimum AI relevance score for news/article content to pass the pipeline gate.
        /// Lowered from 60 to 40 to match the scoring algorithm's real output distribution.
        nonisolated static let newsRelevanceThreshold = 40
        /// Base relevance score for content items with no keyword match (0.0–1.0).
        nonisolated static let unmatchedBaseRelevance: Double = 0.15
    }

    // MARK: - Offline Queue

    /// Configuration for the offline action queue and sync system.
    enum OfflineQueue {
        /// Maximum number of actions in the queue before pruning.
        nonisolated static let maxQueueSize = 1000
        /// Maximum retry attempts per action before permanent failure.
        nonisolated static let maxRetryAttempts = 3
        /// Hours after which an action is considered stale.
        nonisolated static let staleActionThresholdHours = 24
        /// Maximum offline content cache size in megabytes.
        nonisolated static let offlineCacheSizeMB = 100
    }

    // MARK: - Background Tasks

    enum BackgroundTask {
        nonisolated static let contentRefresh = "theway.ink.Hermes.content-refresh"
        nonisolated static let morningBriefing = "theway.ink.Hermes.morning-briefing"
        nonisolated static let cacheMaintenance = "theway.ink.Hermes.cache-maintenance"
        nonisolated static let feedHealthCheck = "theway.ink.Hermes.feed-health-check"
        nonisolated static let personalizationRecalculation = "theway.ink.Hermes.personalization-recalculation"
    }

    // MARK: - Notification Identifiers

    /// Constants for the notification scheduling system.
    ///
    /// Identifiers follow a reverse-DNS pattern matching the app's
    /// bundle identifier. Categories define the notification actions
    /// available to the user; thread identifiers group related
    /// notifications in Notification Center.
    ///
    /// - SeeAlso: Foundation Vision §16
    enum Notification {
        /// Notification category identifiers — determine available actions.
        enum Category {
            nonisolated static let morningBrief = "hermes.notification.category.morning-brief"
            nonisolated static let middayUpdate = "hermes.notification.category.midday-update"
            nonisolated static let eveningHorizon = "hermes.notification.category.evening-horizon"
            nonisolated static let breakingNews = "hermes.notification.category.breaking-news"
        }

        /// Request identifiers for scheduled notifications.
        enum Request {
            nonisolated static let morningBrief = "hermes.notification.request.morning-brief"
            nonisolated static let middayUpdate = "hermes.notification.request.midday-update"
            nonisolated static let eveningHorizon = "hermes.notification.request.evening-horizon"
        }

        /// Thread identifiers for grouping in Notification Center.
        enum Thread {
            nonisolated static let dailyBriefing = "hermes.notification.thread.daily-briefing"
            nonisolated static let breakingNews = "hermes.notification.thread.breaking-news"
        }

        /// Custom action identifiers attached to notification categories.
        enum Action {
            nonisolated static let readMore = "hermes.notification.action.read-more"
            nonisolated static let dismiss = "hermes.notification.action.dismiss"
            nonisolated static let openMarkets = "hermes.notification.action.open-markets"
        }

        /// UserInfo dictionary keys for deep-link routing.
        enum UserInfoKey {
            nonisolated static let touchpointType = "hermes.touchpoint-type"
            nonisolated static let contentId = "hermes.content-id"
            nonisolated static let targetTab = "hermes.target-tab"
        }
    }
}

// MARK: - Logger Categories

extension Logger {
    private nonisolated static let subsystem = "theway.ink.Hermes"

    /// App lifecycle events (launch, background, foreground)
    nonisolated static let app = Logger(subsystem: subsystem, category: "app")
    /// Networking and API communication
    nonisolated static let network = Logger(subsystem: subsystem, category: "network")
    /// AI service interactions (Claude API calls, prompt construction)
    nonisolated static let ai = Logger(subsystem: subsystem, category: "ai")
    /// Content pipeline (ingestion, curation, enrichment)
    nonisolated static let content = Logger(subsystem: subsystem, category: "content")
    /// Data persistence (SwiftData operations, cache)
    nonisolated static let persistence = Logger(subsystem: subsystem, category: "persistence")
    /// Personalization engine (signals, affinity, ranking)
    nonisolated static let personalization = Logger(subsystem: subsystem, category: "personalization")
    /// Security operations (Keychain access)
    nonisolated static let security = Logger(subsystem: subsystem, category: "security")
    /// Market data operations
    nonisolated static let market = Logger(subsystem: subsystem, category: "market")
    /// UI events and navigation
    nonisolated static let ui = Logger(subsystem: subsystem, category: "ui")
    /// Onboarding flow
    nonisolated static let onboarding = Logger(subsystem: subsystem, category: "onboarding")
    /// Notification scheduling and delivery
    nonisolated static let notifications = Logger(subsystem: subsystem, category: "notifications")
    /// Offline sync and action queue
    nonisolated static let sync = Logger(subsystem: subsystem, category: "sync")
}
