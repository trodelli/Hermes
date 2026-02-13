# Hermes — API Integration Specification

**Document Type:** Technical Specification & Implementation Guide
**Version:** 1.0
**Date:** February 2026
**Status:** Draft — Ready for Implementation
**Parent Document:** HERMES_FOUNDATION_VISION.md, HERMES_CONTENT_STRATEGY.md
**Classification:** Technical Reference — Concrete integration details for all external data sources

---

> *"The quality of integration is measured by invisibility — when APIs work perfectly, the user sees only the intelligence, never the machinery behind it."*

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [API Integration Philosophy](#2-api-integration-philosophy)
3. [Provider Abstraction Layer](#3-provider-abstraction-layer)
4. [Anthropic Claude API Integration](#4-anthropic-claude-api-integration)
5. [NewsAPI Integration](#5-newsapi-integration)
6. [arXiv API Integration](#6-arxiv-api-integration)
7. [Alpha Vantage Integration](#7-alpha-vantage-integration)
8. [Finnhub Integration](#8-finnhub-integration)
9. [Product Hunt API Integration](#9-product-hunt-api-integration)
10. [YouTube Data API Integration](#10-youtube-data-api-integration)
11. [Apple Framework Integrations](#11-apple-framework-integrations)
12. [RSS Feed Integration](#12-rss-feed-integration)
13. [Mock Data Strategy](#13-mock-data-strategy)
14. [Error Handling Matrix](#14-error-handling-matrix)
15. [Rate Limit Orchestration](#15-rate-limit-orchestration)
16. [API Health & Monitoring Dashboard](#16-api-health--monitoring-dashboard)
17. [Appendix A: Response Schema Examples](#appendix-a-response-schema-examples)
18. [Appendix B: Request/Response Flow Diagrams](#appendix-b-requestresponse-flow-diagrams)
19. [Appendix C: Authentication Setup Guide](#appendix-c-authentication-setup-guide)

---

## 1. Purpose & Scope

### 1.1 Document Purpose

This document provides the concrete, implementation-ready specification for integrating all external data sources into Hermes. It covers authentication, endpoints, request/response formats, rate limiting, error handling, cost management, and provides complete example payloads for every integration point.

This is the bridge between architecture and implementation — the detailed blueprint that developers use to build the data ingestion and enrichment layer.

### 1.2 Scope

This specification covers:

- Authentication strategies for all API providers
- Complete endpoint specifications with parameters
- Request and response formats with real examples
- Rate limiting and quota management
- Error codes and recovery strategies
- Cost estimation and optimization
- Data mapping to Hermes content models
- Mock provider implementation for development
- Health monitoring and alerting

### 1.3 Relationship to Other Documents

| Document | Relationship |
|----------|-------------|
| Foundation Vision (Section 14) | Source of API strategy principles — this document implements them |
| Content Strategy | Defines what content comes from which sources — this document handles the technical how |
| Technical Architecture | System design that these APIs feed into |
| Data & AI Pipeline | Processes content delivered by these APIs |

---

## 2. API Integration Philosophy

### 2.1 Core Principles

**Lean Integration Surface**

Hermes uses one to two APIs per content category. This principle prevents sprawl and ensures deep integration rather than shallow support for many providers.

**No User-Incurred Costs Beyond Claude**

All data sources use free tiers or cost-absorbed integrations. The only user-facing cost is Anthropic Claude API usage. This simplifies pricing and ensures transparency.

**Free First**

When free sources provide adequate quality, use them. This applies to market data (Alpha Vantage free tier), news (NewsAPI free tier for development), and research (arXiv completely free).

**Graceful Degradation**

If an API fails, Hermes continues functioning using cached content. The user never sees a blank view due to API failure.

**Cost Optimization**

Every API call is optimized for token efficiency and minimal cost. Batch requests where possible, cache aggressively, and use lazy enrichment (generate content only when accessed).

### 2.2 Cost Structure

| Component | Cost Model | V1 Budget |
|-----------|-----------|-----------|
| Claude API | Usage-based (tokens) | ~$0.50-2.00 per active user per day (varies by feature usage) |
| NewsAPI | Free tier (100 req/day) or paid for production | Covered by free tier for initial launch |
| arXiv | Completely free | No cost |
| Alpha Vantage | Free tier (25 req/day) or paid for production | Covered by free tier, upgrade as needed |
| Finnhub | Free tier (60 calls/min) | Covered by free tier |
| Product Hunt | Free API | No cost |
| YouTube Data API | Free tier (10,000 units/day) | Covered by free tier |
| Apple Frameworks | Included with Apple Developer membership | No additional cost |

---

## 3. Provider Abstraction Layer

### 3.1 Protocol Abstraction

All external data providers are accessed through a unified abstraction layer. This enables swapping implementations without changing consuming code.

### 3.2 Content Provider Protocol

```swift
protocol ContentProvider {
  associatedtype Item

  func fetch(query: FetchQuery) async throws -> [Item]
  func healthStatus() async throws -> HealthStatus
}

protocol NewsProvider: ContentProvider where Item == NewsItem {
  func search(keywords: [String], category: String?) async throws -> [NewsItem]
  func trendingTopics() async throws -> [NewsItem]
}

protocol FinancialProvider: ContentProvider where Item == StockData {
  func getQuote(symbol: String) async throws -> StockData
  func getCompanyProfile(symbol: String) async throws -> CompanyProfile
  func getEconomicIndicators() async throws -> [EconomicIndicator]
}

protocol ResearchProvider: ContentProvider where Item == ResearchPaper {
  func search(query: String, categories: [String]) async throws -> [ResearchPaper]
}

protocol TrendsProvider: ContentProvider where Item == TrendItem {
  func getTrending() async throws -> [TrendItem]
  func search(query: String) async throws -> [TrendItem]
}
```

### 3.3 Concrete Implementations

Each API provider implements the appropriate protocol(s):

- **NewsAPIProvider**: NewsProvider
- **arXivProvider**: ResearchProvider
- **AlphaVantageProvider**: FinancialProvider
- **FinnhubProvider**: FinancialProvider
- **ProductHuntProvider**: TrendsProvider
- **YouTubeProvider**: TrendsProvider
- **RSSFeedProvider**: NewsProvider
- **MockProvider**: All protocols (for development/testing)

---

## 4. Anthropic Claude API Integration

### 4.1 Overview

Claude is not simply an API among equals — it is the **intelligence substrate** upon which Hermes is built. Every intelligent function flows through Claude:

- Content curation and relevance scoring
- Summary generation
- Insight extraction
- Report generation
- Morning briefing composition
- "Learn More" explainer generation

### 4.2 Authentication

#### Keychain Storage (Production)

API keys are stored securely in the iOS Keychain:

```swift
import Security

class KeychainManager {
  static let shared = KeychainManager()
  private let service = "com.hermes.anthropic.api-key"
  private let account = "production"

  func storeAPIKey(_ key: String) throws {
    let data = key.data(using: .utf8)!
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecValueData as String: data
    ]

    SecItemDelete(query as CFDictionary)
    let status = SecItemAdd(query as CFDictionary, nil)
    guard status == errSecSuccess else {
      throw KeychainError.storeFailed(status: status)
    }
  }

  func retrieveAPIKey() throws -> String {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account,
      kSecReturnData as String: true
    ]

    var result: AnyObject?
    let status = SecItemCopyMatching(query as CFDictionary, &result)
    guard status == errSecSuccess, let data = result as? Data else {
      throw KeychainError.retrieveFailed(status: status)
    }

    guard let key = String(data: data, encoding: .utf8) else {
      throw KeychainError.invalidData
    }
    return key
  }

  func deleteAPIKey() throws {
    let query: [String: Any] = [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: account
    ]

    let status = SecItemDelete(query as CFDictionary)
    guard status == errSecSuccess || status == errSecItemNotFound else {
      throw KeychainError.deleteFailed(status: status)
    }
  }
}
```

#### User-Provided Key Setup

During onboarding or Settings, users provide their API key:

```swift
struct APIKeySetupView: View {
  @State var apiKey: String = ""
  @State var isShowingKeyInput = false
  @State var error: APIKeyError?

  var body: some View {
    VStack {
      Text("Connect Your Anthropic Claude API")
        .font(.title2.bold())

      Text("Enter your Claude API key to enable Hermes intelligence features.")
        .font(.subheadline)
        .foregroundColor(.secondary)

      SecureField("API Key", text: $apiKey)
        .textContentType(.password)
        .monospaced()

      Text("Get your key at api.anthropic.com")
        .font(.caption)
        .foregroundColor(.secondary)

      Button("Verify & Save") {
        Task {
          await verifyAndSave()
        }
      }
      .buttonStyle(.primary)
      .disabled(apiKey.isEmpty)
    }
  }

  private func verifyAndSave() async {
    do {
      // Verify the key works with a simple test call
      let client = ClaudeAPIClient(apiKey: apiKey)
      try await client.testConnection()

      // Store securely
      try KeychainManager.shared.storeAPIKey(apiKey)
      // Update app state to reflect successful setup
    } catch {
      self.error = APIKeyError.validationFailed
    }
  }
}
```

### 4.3 Endpoints Used

#### Primary Endpoint: Messages API

**Base URL:** `https://api.anthropic.com/v1`

**Endpoint:** `POST /messages`

This is the only endpoint Hermes uses. All AI operations go through the Messages API.

### 4.4 Request Format

#### Full Example: Article Summary Generation

```bash
curl https://api.anthropic.com/v1/messages \
  -H "x-api-key: $ANTHROPIC_API_KEY" \
  -H "anthropic-version: 2023-06-01" \
  -H "content-type: application/json" \
  -d '{
    "model": "claude-opus-4-1",
    "max_tokens": 1024,
    "messages": [
      {
        "role": "user",
        "content": "Summarize this article for a healthcare executive interested in AI-driven diagnostics. Focus on practical implications and business impact.\n\nArticle Title: Novel AI Model Shows 94% Accuracy in Early Cancer Detection\n\nArticle Content: [FULL ARTICLE TEXT]"
      }
    ],
    "system": "You are an intelligence analyst preparing briefings for C-suite executives. Your summaries are concise (200-400 words), focused on business implications, and written in clear, executive-appropriate language. Use bullet points for key findings. Always maintain factual accuracy and provide context."
  }'
```

#### JSON Structure

```json
{
  "model": "claude-opus-4-1",
  "max_tokens": 1024,
  "temperature": 1.0,
  "messages": [
    {
      "role": "user",
      "content": "..."
    }
  ],
  "system": "..."
}
```

#### Key Fields

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `model` | String | Yes | Model identifier: `claude-opus-4-1`, `claude-sonnet-4-20250514`, or `claude-haiku-4-5-20251001` |
| `max_tokens` | Integer | Yes | Maximum tokens in response (1-4096) |
| `temperature` | Float | No | Randomness (0.0-1.0). Use 1.0 for consistency in this application |
| `messages` | Array | Yes | Array of message objects with `role` and `content` |
| `system` | String | No | System prompt defining behavior and tone |

### 4.5 Response Format

#### HTTP 200 Success Response

```json
{
  "id": "msg_1234567890abcdef",
  "type": "message",
  "role": "assistant",
  "content": [
    {
      "type": "text",
      "text": "This healthcare-focused AI cancer detection breakthrough represents a significant advancement with major implications for diagnostic workflows. Here are the key insights:\n\n**Business Impact:**\n- Potential to reduce diagnostic time from 48 hours to minutes\n- Could decrease false positive rates by 6% from current standards\n- Early detection improves treatment outcomes and survival rates\n\n**Implementation Considerations:**\n- Regulatory pathway: FDA clearance likely required before clinical use\n- Integration with existing EHR systems will be essential\n- Training radiologists on AI-assisted workflows is critical\n\n**Market Opportunity:**\n- Estimated TAM: $2.3B in diagnostic imaging software by 2028\n- Competitive landscape: 15+ companies pursuing similar solutions\n- Timeline to market: 18-24 months typical for FDA approval\n\n**Strategic Questions for Your Board:**\n1. Should we build in-house or partner with an AI vendor?\n2. What is our timeline for integration into current workflows?\n3. How do we manage the regulatory and liability implications?"
    }
  ],
  "model": "claude-opus-4-1",
  "stop_reason": "end_turn",
  "stop_sequence": null,
  "usage": {
    "input_tokens": 1234,
    "output_tokens": 567
  }
}
```

#### Key Response Fields

| Field | Type | Description |
|-------|------|-------------|
| `id` | String | Unique message identifier for tracking |
| `content` | Array | Array of content blocks (typically text) |
| `content[0].text` | String | The generated text response |
| `stop_reason` | String | Why generation stopped (`end_turn`, `max_tokens`, `stop_sequence`) |
| `usage.input_tokens` | Integer | Tokens consumed from input |
| `usage.output_tokens` | Integer | Tokens generated in output |

### 4.6 Streaming Support for Reports

For report generation, Claude supports streaming responses to provide real-time progress feedback:

```swift
import Foundation

class ClaudeStreamingReportGenerator {
  func generateReport(topic: String, depth: ContentDepth) async throws -> AsyncStream<String> {
    return AsyncStream { continuation in
      Task {
        do {
          let prompt = buildReportPrompt(topic: topic, depth: depth)
          let request = buildStreamingRequest(prompt: prompt)

          let urlRequest = try buildURLRequest(request)
          let (bytes, response) = try await URLSession.shared.bytes(for: urlRequest)

          guard let httpResponse = response as? HTTPURLResponse,
                (200...299).contains(httpResponse.statusCode) else {
            throw ClaudeAPIError.invalidResponse
          }

          for try await line in bytes.lines {
            if line.hasPrefix("data: ") {
              let jsonString = String(line.dropFirst(6))
              if let data = jsonString.data(using: .utf8),
                 let json = try? JSONDecoder().decode(StreamEvent.self, from: data) {

                if case .contentBlockDelta(let event) = json.type,
                   let text = event.delta?.text {
                  continuation.yield(text)
                }
              }
            }
          }

          continuation.finish()
        } catch {
          continuation.finish(throwing: error)
        }
      }
    }
  }
}

// In ReportGenerationView:
@State var reportText = ""
@State var isGenerating = false

func startReportGeneration(topic: String) {
  isGenerating = true
  reportText = ""

  Task {
    let stream = try await claudeGenerator.generateReport(topic: topic, depth: .standard)
    for await chunk in stream {
      await MainActor.run {
        reportText.append(chunk)
      }
    }
    await MainActor.run {
      isGenerating = false
    }
  }
}
```

### 4.7 Model Selection Strategy

#### By Operation Type

| Operation | Model | Max Tokens | Rationale |
|-----------|-------|-----------|-----------|
| Curation (relevance scoring) | claude-haiku-4-5 | 512 | Fast, efficient, adequate for classification |
| Summaries (articles, briefings) | claude-sonnet-4 | 1024 | Balance of speed and quality |
| Reports (on-demand) | claude-opus-4-1 | 2048 | Highest quality for complex analysis |
| "Learn More" explainers | claude-haiku-4-5 | 256 | Quick, focused explanations |
| Morning briefing composition | claude-sonnet-4 | 1536 | High quality for high-visibility feature |

#### Model Details

**Claude Haiku 4.5** (`claude-haiku-4-5-20251001`)
- Fastest, most economical
- Excellent for classification and brief content
- ~$0.80/M input tokens, $4/M output tokens

**Claude Sonnet 4** (`claude-sonnet-4-20250514`)
- Best balance of speed and quality
- Excellent for most text generation tasks
- ~$3/M input tokens, $15/M output tokens

**Claude Opus 4.1** (`claude-opus-4-1`)
- Most capable, highest quality
- Use for complex analysis and reports
- ~$15/M input tokens, $75/M output tokens

### 4.8 Token Budgets Per Operation Type

#### Token Budget Calculation

```swift
struct TokenBudget {
  let operation: OperationType
  let estimatedInputTokens: Int
  let estimatedOutputTokens: Int
  let maxConcurrentCalls: Int

  var estimatedCostPerCall: Double {
    let inputCost = Double(estimatedInputTokens) * costPerInputToken
    let outputCost = Double(estimatedOutputTokens) * costPerOutputToken
    return inputCost + outputCost
  }

  var dailyBudget: Double {
    return 2.00 // Default $2/active user/day
  }

  var maxCallsPerDay: Int {
    return Int(dailyBudget / estimatedCostPerCall)
  }
}

enum OperationType {
  case contentCuration
  case articleSummary
  case reportGeneration
  case explainerGeneration
  case morningBriefing
}
```

#### Token Budget by Operation

| Operation | Avg Input | Avg Output | Cost/Call | Max Calls/Day |
|-----------|-----------|-----------|-----------|--------------|
| Content Curation (10 articles/hour) | 400 | 50 | $0.0024 | ~833 |
| Article Summary | 800 | 350 | $0.0115 | ~174 |
| Morning Briefing | 2000 | 500 | $0.0315 | ~63 |
| Report Generation | 1500 | 1500 | $0.0570 | ~35 |
| "Learn More" Explainer | 300 | 150 | $0.0054 | ~370 |

### 4.9 Error Codes and Handling

#### HTTP Status Codes

| Status | Meaning | Action |
|--------|---------|--------|
| 200 | Success | Process response normally |
| 400 | Bad Request | Log error, review prompt format, do not retry |
| 401 | Unauthorized | Invalid or expired API key — alert user |
| 429 | Rate Limited | Implement exponential backoff, pause new requests |
| 500 | Server Error | Implement exponential backoff, retry up to 3 times |
| 503 | Service Unavailable | Use cached content, retry in 60 seconds |

#### Example Error Response

```json
{
  "type": "error",
  "error": {
    "type": "rate_limit_error",
    "message": "Rate limit reached. Please retry after 60 seconds."
  }
}
```

#### Error Handling Code

```swift
class ClaudeAPIClient {
  func handleError(_ statusCode: Int, data: Data) throws -> Never {
    if let error = try? JSONDecoder().decode(APIError.self, from: data) {
      switch statusCode {
      case 400:
        throw ClaudeError.badRequest(error.error.message)
      case 401:
        throw ClaudeError.unauthorized
      case 429:
        throw ClaudeError.rateLimited(retryAfter: 60)
      case 500...599:
        throw ClaudeError.serverError(error.error.message)
      default:
        throw ClaudeError.unknown
      }
    }
    throw ClaudeError.unknown
  }
}

// In ContentCurationService:
func curateContent() async {
  var retryCount = 0
  let maxRetries = 3
  var backoffDelay: TimeInterval = 1.0

  repeat {
    do {
      let curated = try await claudeClient.scoreRelevance(articles: articles)
      return curated
    } catch ClaudeError.rateLimited {
      guard retryCount < maxRetries else { throw error }
      try await Task.sleep(nanoseconds: UInt64(backoffDelay * 1_000_000_000))
      backoffDelay *= 2
      retryCount += 1
    } catch ClaudeError.serverError {
      guard retryCount < maxRetries else { throw error }
      try await Task.sleep(nanoseconds: UInt64(backoffDelay * 1_000_000_000))
      backoffDelay *= 2
      retryCount += 1
    }
  } while retryCount < maxRetries
}
```

### 4.10 Rate Limiting Strategy

Claude API has rate limits based on tier. Hermes manages these limits at the application level:

```swift
actor RateLimitManager {
  private var requestCounts: [OperationType: [Date]] = [:]
  private let window: TimeInterval = 60 // 1-minute window

  nonisolated static let shared = RateLimitManager()

  func checkLimit(for operation: OperationType) -> Bool {
    let limit = limits[operation] ?? 10
    let now = Date()
    let recentRequests = requestCounts[operation]?
      .filter { now.timeIntervalSince($0) < window } ?? []
    return recentRequests.count < limit
  }

  func recordRequest(for operation: OperationType) {
    let now = Date()
    requestCounts[operation, default: []].append(now)
    // Clean up old entries
    requestCounts[operation]?.removeAll { now.timeIntervalSince($0) > window }
  }

  private let limits: [OperationType: Int] = [
    .contentCuration: 10,      // 10 per minute
    .articleSummary: 5,        // 5 per minute
    .reportGeneration: 1,      // 1 per minute
    .explainerGeneration: 3,   // 3 per minute
    .morningBriefing: 1        // 1 per minute (one per user per day)
  ]
}
```

### 4.11 Cost Estimation Formulas

#### Daily Cost Per User

```
Daily Cost = (Curation Calls × Curation Cost)
           + (Summary Calls × Summary Cost)
           + (Report Calls × Report Cost)
           + (Briefing Calls × Briefing Cost)
           + (Explainer Calls × Explainer Cost)

Example (moderate usage):
= (120 × $0.0024)   // Curation: 2 hourly batches
+ (20 × $0.0115)    // Summaries: 20 expanded articles
+ (2 × $0.0570)     // Reports: 2 generated
+ (1 × $0.0315)     // Morning Briefing: daily
+ (10 × $0.0054)    // Explainers: 10 "Learn More" taps

= $0.29 + $0.23 + $0.11 + $0.03 + $0.05
= ~$0.71 per day
```

#### Monthly Cohort Cost

```
Cohort Cost = Active Users × Daily Cost × 30 days
Cohort Cost = 1000 × $0.71 × 30 = $21,300 per month
```

---

## 5. NewsAPI Integration

### 5.1 Overview

**Provider:** NewsAPI.org
**Role:** Primary news and breaking news source
**Tier:** Tier 2 (high credibility)
**Rate Limit (Free):** 100 requests/day
**Rate Limit (Paid):** 250 requests/day for development; unlimited for production

### 5.2 Authentication

NewsAPI uses simple API key authentication in the request URL:

```swift
class NewsAPIClient {
  private let apiKey: String
  private let baseURL = "https://newsapi.org/v2"

  init(apiKey: String) {
    self.apiKey = apiKey
  }

  private func buildURL(endpoint: String, parameters: [String: String]) -> URL {
    var components = URLComponents(string: "\(baseURL)\(endpoint)")!
    var queryItems = parameters.map { URLQueryItem(name: $0.key, value: $0.value) }
    queryItems.append(URLQueryItem(name: "apiKey", value: apiKey))
    components.queryItems = queryItems
    return components.url!
  }
}
```

**Production Setup:**

Store API key in Keychain:
```swift
try KeychainManager.shared.storeKey(apiKey, service: "NewsAPI")
let apiKey = try KeychainManager.shared.retrieveKey(service: "NewsAPI")
```

### 5.3 Endpoints

#### /v2/everything — General News Search

**Endpoint:** `GET /v2/everything`

Search across all available news sources for AI and technology content.

**Query Parameters:**

| Parameter | Type | Required | Example | Notes |
|-----------|------|----------|---------|-------|
| `q` | String | Yes | `"artificial intelligence"` | Search query (supports AND, OR, NOT operators) |
| `sources` | String | No | `"techcrunch,reuters"` | Comma-separated source identifiers |
| `category` | String | No | `"technology"` | News category |
| `language` | String | No | `"en"` | ISO 639-1 language code |
| `sortBy` | String | No | `"publishedAt"` | `publishedAt`, `relevancy`, `popularity` |
| `pageSize` | Integer | No | `50` | Articles per page (max 100) |
| `page` | Integer | No | `1` | Page number |
| `from` | String (ISO 8601) | No | `"2026-02-07"` | Start date |
| `to` | String (ISO 8601) | No | `"2026-02-08"` | End date |

**Example Request:**

```bash
GET https://newsapi.org/v2/everything?q=Claude+OR+GPT+OR+"large+language+model"&language=en&sortBy=publishedAt&pageSize=50&apiKey=YOUR_KEY
```

**Swift Implementation:**

```swift
struct NewsQuery {
  let keywords: [String]
  let sources: [String]?
  let sortBy: SortOrder
  let pageSize: Int
  let page: Int
  let dateRange: DateRange?

  enum SortOrder: String {
    case publishedAt
    case relevancy
    case popularity
  }
}

func searchNews(query: NewsQuery) async throws -> NewsSearchResult {
  var parameters: [String: String] = [
    "q": query.keywords.joined(separator: " OR "),
    "language": "en",
    "sortBy": query.sortBy.rawValue,
    "pageSize": "\(query.pageSize)",
    "page": "\(query.page)"
  ]

  if let sources = query.sources {
    parameters["sources"] = sources.joined(separator: ",")
  }

  if let dateRange = query.dateRange {
    parameters["from"] = ISO8601DateFormatter().string(from: dateRange.start)
    parameters["to"] = ISO8601DateFormatter().string(from: dateRange.end)
  }

  let url = buildURL(endpoint: "/everything", parameters: parameters)
  let (data, response) = try await URLSession.shared.data(from: url)

  guard (response as? HTTPURLResponse)?.statusCode == 200 else {
    throw NewsAPIError.invalidResponse
  }

  return try JSONDecoder().decode(NewsSearchResult.self, from: data)
}
```

#### /v2/top-headlines — Top Headlines

**Endpoint:** `GET /v2/top-headlines`

Get top headlines for technology and AI categories.

**Parameters:**

| Parameter | Type | Required | Notes |
|-----------|------|----------|-------|
| `category` | String | Yes (if no country) | `technology` |
| `language` | String | No | `en` |
| `pageSize` | Integer | No | Max 100, default 20 |
| `page` | Integer | No | Page number |

**Swift Implementation:**

```swift
func getTopHeadlines(category: String = "technology") async throws -> NewsSearchResult {
  let parameters: [String: String] = [
    "category": category,
    "language": "en",
    "pageSize": "50"
  ]

  let url = buildURL(endpoint: "/top-headlines", parameters: parameters)
  let (data, _) = try await URLSession.shared.data(from: url)

  return try JSONDecoder().decode(NewsSearchResult.self, from: data)
}
```

### 5.4 Request/Response Examples

#### Request: Search for LLM News

```bash
curl -X GET \
  'https://newsapi.org/v2/everything?q=("large language model" OR "LLM" OR "foundation model")&language=en&sortBy=publishedAt&pageSize=50&from=2026-02-01&apiKey=demo_key'
```

#### Response: Top-Level Structure

```json
{
  "status": "ok",
  "totalResults": 2847,
  "articles": [
    {
      "source": {
        "id": "techcrunch",
        "name": "TechCrunch"
      },
      "author": "Sarah Chen",
      "title": "OpenAI Releases GPT-5 with Extended Context Window",
      "description": "OpenAI announced GPT-5 today with support for 1 million token context windows...",
      "url": "https://techcrunch.com/2026/02/07/openai-gpt-5-release/",
      "urlToImage": "https://techcrunch.com/wp-content/uploads/2026/02/gpt5.jpg",
      "publishedAt": "2026-02-07T15:30:00Z",
      "content": "OpenAI has officially released GPT-5, marking a significant milestone in large language model development. The model features a context window of 1 million tokens, enabling processing of entire codebases and documents..."
    }
  ]
}
```

#### Response: Detailed Article Object

```json
{
  "source": {
    "id": "techcrunch",
    "name": "TechCrunch"
  },
  "author": "Sarah Chen",
  "title": "OpenAI Releases GPT-5 with Extended Context Window",
  "description": "OpenAI announced GPT-5 today with support for 1 million token context windows, enabling new use cases in code generation and long-form analysis.",
  "url": "https://techcrunch.com/2026/02/07/openai-gpt-5-release/",
  "urlToImage": "https://techcrunch.com/wp-content/uploads/2026/02/gpt5.jpg",
  "publishedAt": "2026-02-07T15:30:00Z",
  "content": "OpenAI has officially released GPT-5, marking a significant milestone in large language model development. The model features a context window of 1 million tokens, enabling processing of entire codebases and documents without token limitations. The new capability represents a 10x improvement over GPT-4's standard context window... [FULL CONTENT]"
}
```

### 5.5 Data Mapping to Hermes Content Model

```swift
extension NewsArticle {
  func toHermesContentItem(tier: Int = 2) -> HermesContentItem {
    return HermesContentItem(
      id: UUID(),
      title: self.title,
      sourceURL: URL(string: self.url)!,
      sourceName: self.source.name,
      sourceTier: tier,
      sourceCredibilityScore: NewsAPIClient.credibilityScores[self.source.name] ?? 70,
      author: self.author,
      publishedAt: ISO8601DateFormatter().date(from: self.publishedAt) ?? Date(),
      ingestedAt: Date(),
      contentType: .breakingNews,
      rawExcerpt: self.description ?? "",
      rawContent: self.content,
      sourceCategories: [],
      hermesCategories: [.news],
      industries: [],
      qualityScore: 0, // Will be set by Curation AI
      enrichment: nil,
      cacheTimestamp: nil,
      isRead: false,
      isSaved: false,
      collectionIDs: []
    )
  }
}
```

### 5.6 Query Strategies for AI/Tech Content

#### Daily News Queries

```swift
let queries = [
  NewsQuery(
    keywords: ["Claude", "Anthropic", "large language model"],
    sources: nil,
    sortBy: .publishedAt,
    pageSize: 50,
    page: 1,
    dateRange: DateRange(start: Date().addingTimeInterval(-86400), end: Date())
  ),
  NewsQuery(
    keywords: ["artificial intelligence", "machine learning", "AI"],
    sources: ["techcrunch", "mit-technology-review"],
    sortBy: .publishedAt,
    pageSize: 50,
    page: 1,
    dateRange: nil
  ),
  NewsQuery(
    keywords: ["AI startup", "AI funding", "Series A"],
    sources: nil,
    sortBy: .publishedAt,
    pageSize: 30,
    page: 1,
    dateRange: DateRange(start: Date().addingTimeInterval(-604800), end: Date()) // Last 7 days
  )
]

for query in queries {
  let results = try await newsClient.searchNews(query: query)
  // Process and store results
}
```

### 5.7 Rate Limit Management

Free tier: 100 requests/day = ~4 requests/hour

```swift
actor NewsAPIRateLimiter {
  private var requestTimes: [Date] = []
  private let maxRequests = 100
  private let windowDuration: TimeInterval = 86400 // 24 hours

  nonisolated static let shared = NewsAPIRateLimiter()

  func canMakeRequest() -> Bool {
    let now = Date()
    let recentRequests = requestTimes.filter { now.timeIntervalSince($0) < windowDuration }
    return recentRequests.count < maxRequests
  }

  func recordRequest() {
    requestTimes.append(Date())
    requestTimes.removeAll { Date().timeIntervalSince($0) > windowDuration }
  }

  func remainingRequests() -> Int {
    let now = Date()
    let recentRequests = requestTimes.filter { now.timeIntervalSince($0) < windowDuration }
    return max(0, maxRequests - recentRequests.count)
  }
}
```

### 5.8 Error Handling

| Status | Code | Meaning | Action |
|--------|------|---------|--------|
| 200 | OK | Success | Process normally |
| 400 | Bad Request | Invalid parameters | Log, review query format |
| 401 | Unauthorized | Invalid API key | Alert user to check API key |
| 429 | Too Many Requests | Rate limit exceeded | Wait 24 hours before next request |
| 500 | Server Error | NewsAPI server error | Use cached results, retry tomorrow |

---

## 6. arXiv API Integration

### 6.1 Overview

**Provider:** Cornell University arXiv
**Role:** Academic research papers (AI/ML focus)
**Tier:** Tier 1 (primary source)
**Authentication:** None required
**Rate Limit:** Respectful usage (1-3 requests/second recommended)

### 6.2 API Methods

arXiv provides two access methods:

#### Method 1: OAI-PMH (Open Archives Initiative Protocol for Metadata Harvesting)

REST-based protocol for harvesting metadata. Preferred for regular bulk updates.

**Base URL:** `https://export.arxiv.org/oai2`

**Key Parameters:**

| Parameter | Values | Purpose |
|-----------|--------|---------|
| `verb` | ListRecords, ListIdentifiers, GetRecord | Action to perform |
| `metadataPrefix` | oai_dc, arXiv | Format of metadata returned |
| `set` | cs.AI, cs.LG, cs.CL, cs.CV, stat.ML | Category/subject area |
| `from` | YYYY-MM-DD | Start date for record harvest |
| `until` | YYYY-MM-DD | End date for record harvest |
| `resumptionToken` | Token | Pagination token for large result sets |

#### Method 2: Atom Feed API (Simpler, Recommended for Hermes)

REST API returning results as Atom feeds. Simpler to parse and more intuitive.

**Base URL:** `https://export.arxiv.org/api/query`

### 6.3 Query Categories

Hermes uses these arXiv categories:

| Category | Full Name | Relevance |
|----------|-----------|-----------|
| `cs.AI` | Artificial Intelligence | Core AI research |
| `cs.LG` | Machine Learning | ML techniques and algorithms |
| `cs.CL` | Computation and Language | NLP and language models |
| `cs.CV` | Computer Vision | Vision and image processing |
| `cs.RO` | Robotics | Robotic AI applications |
| `stat.ML` | Machine Learning (Statistics) | Statistical ML methods |

### 6.4 Request Format

#### Example: Get Recent AI Papers

```bash
curl 'https://export.arxiv.org/api/query?search_query=cat:cs.AI&start=0&max_results=50&sortBy=submittedDate&sortOrder=descending'
```

#### Swift Implementation

```swift
class arXivClient {
  private let baseURL = "https://export.arxiv.org/api/query"

  func searchPapers(
    categories: [String],
    maxResults: Int = 50,
    sortBy: SortOrder = .submittedDate
  ) async throws -> [ResearchPaper] {
    let categoryQuery = categories.map { "cat:\($0)" }.joined(separator: " OR ")

    var components = URLComponents(string: baseURL)!
    components.queryItems = [
      URLQueryItem(name: "search_query", value: categoryQuery),
      URLQueryItem(name: "start", value: "0"),
      URLQueryItem(name: "max_results", value: "\(maxResults)"),
      URLQueryItem(name: "sortBy", value: sortBy.rawValue),
      URLQueryItem(name: "sortOrder", value: "descending")
    ]

    let (data, response) = try await URLSession.shared.data(from: components.url!)

    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
      throw arXivError.invalidResponse
    }

    return try parseAtomFeed(data)
  }

  enum SortOrder: String {
    case submittedDate
    case relevance
    case lastUpdatedDate
  }
}
```

### 6.5 Response Format — Atom Feed

arXiv returns results as Atom XML feed:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <title>ArXiv Query Results</title>
  <link href="http://arxiv.org/api/query?search_query=cat:cs.AI&amp;start=0&amp;max_results=50&amp;sortBy=submittedDate&amp;sortOrder=descending"
        rel="self" type="application/atom+xml"/>
  <opensearch:totalResults xmlns:opensearch="http://a9.com/-/spec/opensearch/1.1/">1000</opensearch:totalResults>

  <entry>
    <id>http://arxiv.org/abs/2601.12345v1</id>
    <published>2026-02-07T00:00:00Z</published>
    <updated>2026-02-07T00:00:00Z</updated>
    <title>Efficient Attention Mechanisms for Long-Context Language Models</title>
    <summary>This paper presents a novel approach to reducing computational complexity in attention mechanisms for large language models. We propose FlashAttention-v3, which achieves 40% faster inference than previous methods...</summary>
    <author>
      <name>Alice Chen</name>
    </author>
    <author>
      <name>Bob Zhang</name>
    </author>
    <arxiv:primary_category xmlns:arxiv="http://arxiv.org/schemas/atom" term="cs.LG"/>
    <category term="cs.LG"/>
    <category term="stat.ML"/>
    <link href="http://arxiv.org/pdf/2601.12345v1" title="pdf" rel="related" type="application/pdf"/>
    <link href="http://arxiv.org/abs/2601.12345v1" title="abs"/>
    <arxiv:doi xmlns:arxiv="http://arxiv.org/schemas/atom">10.48550/arXiv.2601.12345</arxiv:doi>
    <arxiv:comment xmlns:arxiv="http://arxiv.org/schemas/atom">Accepted at ICLR 2026</arxiv:comment>
  </entry>

  <!-- More entries... -->
</feed>
```

#### Key Fields

| Field | Type | Description |
|-------|------|-------------|
| `id` | String | Unique arXiv identifier (e.g., `2601.12345v1`) |
| `title` | String | Paper title |
| `summary` | String | Abstract |
| `author` | Array | List of author objects with `name` field |
| `published` | ISO 8601 | Publication date |
| `updated` | ISO 8601 | Last update date |
| `arxiv:primary_category` | String | Primary research category |
| `category` | Array | All assigned categories |
| `arxiv:comment` | String | Comments (conference acceptance, etc.) |
| `link[rel=related]` | String | Link to PDF |

### 6.6 Data Mapping to Hermes Content Model

```swift
extension arXivEntry {
  func toHermesContentItem() -> HermesContentItem {
    let arxivID = self.id.components(separatedBy: "/").last ?? self.id

    return HermesContentItem(
      id: UUID(),
      title: self.title,
      sourceURL: URL(string: "https://arxiv.org/abs/\(arxivID)")!,
      sourceName: "arXiv",
      sourceTier: 1,
      sourceCredibilityScore: 95,
      author: self.authors.map { $0.name }.joined(separator: "; "),
      publishedAt: ISO8601DateFormatter().date(from: self.published) ?? Date(),
      ingestedAt: Date(),
      contentType: .researchPaper,
      rawExcerpt: self.summary,
      rawContent: self.summary,
      sourceCategories: self.categories,
      hermesCategories: [.scholarly],
      industries: mapCategoryToIndustries(self.categories),
      qualityScore: 0, // Will be set by Curation AI
      enrichment: nil,
      cacheTimestamp: nil,
      isRead: false,
      isSaved: false,
      collectionIDs: []
    )
  }

  private func mapCategoryToIndustries(_ categories: [String]) -> [String] {
    var industries: Set<String> = []

    if categories.contains(where: { ["cs.AI", "cs.LG", "cs.CL"].contains($0) }) {
      industries.insert("AI/ML Infrastructure")
    }
    if categories.contains("cs.CV") {
      industries.insert("Computer Vision")
    }
    if categories.contains("cs.RO") {
      industries.insert("Robotics")
    }

    return Array(industries)
  }
}
```

### 6.7 Query Strategy

Daily batch query for each category:

```swift
func refreshArxivContent() async throws {
  let categories = ["cs.AI", "cs.LG", "cs.CL", "cs.CV", "cs.RO", "stat.ML"]

  for category in categories {
    // Get papers from last 24 hours
    let papers = try await arxivClient.searchPapers(
      categories: [category],
      maxResults: 50
    )

    for paper in papers {
      let contentItem = paper.toHermesContentItem()

      // Check for deduplication
      if !contentStore.exists(arxivID: paper.id) {
        try contentStore.insert(contentItem)
      }
    }

    // Respectful rate limiting: 1 second between requests
    try await Task.sleep(nanoseconds: 1_000_000_000)
  }
}
```

### 6.8 Deduplication with News Sources

Since major research breakthroughs get news coverage, deduplication is critical:

```swift
func deduplicateArxivWithNews(arxivPaper: ResearchPaper, newsArticles: [NewsArticle]) -> Bool {
  // Check if any news article covers the same paper
  for article in newsArticles {
    if article.title.contains(arxivPaper.title) {
      return true // Duplicate — skip arxiv entry, keep news version
    }

    // Check if article mentions the arxiv ID
    if let arxivID = arxivPaper.id.components(separatedBy: "/").last,
       article.content?.contains(arxivID) ?? false {
      return true
    }
  }

  return false
}
```

---

## 7. Alpha Vantage Integration

### 7.1 Overview

**Provider:** Alpha Vantage (https://www.alphavantage.co)
**Role:** Stock prices, company fundamentals, economic indicators
**Tier:** Tier 2 (high credibility for financial data)
**Rate Limit (Free):** 25 requests/day, 5 requests/minute
**Rate Limit (Paid):** 500 requests/day, 100 requests/minute

### 7.2 Authentication

Alpha Vantage uses simple API key authentication:

```swift
class AlphaVantageClient {
  private let apiKey: String
  private let baseURL = "https://www.alphavantage.co/query"

  init(apiKey: String) {
    self.apiKey = apiKey
  }

  private func buildURL(parameters: [String: String]) -> URL {
    var components = URLComponents(string: baseURL)!
    var queryItems = parameters.map { URLQueryItem(name: $0.key, value: $0.value) }
    queryItems.append(URLQueryItem(name: "apikey", value: apiKey))
    components.queryItems = queryItems
    return components.url!
  }
}
```

### 7.3 Endpoints

#### GLOBAL_QUOTE — Current Stock Price

**Endpoint:** `function=GLOBAL_QUOTE&symbol=NVDA`

Get current price and basic metrics for a stock.

**Parameters:**

| Parameter | Type | Example | Notes |
|-----------|------|---------|-------|
| `function` | String | `GLOBAL_QUOTE` | Always this value |
| `symbol` | String | `NVDA` | Stock ticker symbol |
| `datatype` | String | `json` | JSON or CSV format |

**Swift Implementation:**

```swift
func getStockQuote(symbol: String) async throws -> StockQuote {
  let parameters = [
    "function": "GLOBAL_QUOTE",
    "symbol": symbol,
    "datatype": "json"
  ]

  let url = buildURL(parameters: parameters)
  let (data, response) = try await URLSession.shared.data(from: url)

  guard (response as? HTTPURLResponse)?.statusCode == 200 else {
    throw AlphaVantageError.invalidResponse
  }

  let result = try JSONDecoder().decode(QuoteResponse.self, from: data)
  return result.quote
}

struct QuoteResponse: Codable {
  let quote: StockQuote

  enum CodingKeys: String, CodingKey {
    case quote = "Global Quote"
  }
}

struct StockQuote: Codable {
  let symbol: String
  let price: String              // "01"
  let volume: String            // "01"
  let timestamp: String         // "01"

  enum CodingKeys: String, CodingKey {
    case symbol = "01. symbol"
    case price = "05. price"
    case volume = "06. volume"
    case timestamp = "07. latest trading day"
  }

  var priceAsDouble: Double {
    Double(price) ?? 0
  }
}
```

#### OVERVIEW — Company Profile

**Endpoint:** `function=OVERVIEW&symbol=NVDA`

Get detailed company information and fundamentals.

**Swift Implementation:**

```swift
func getCompanyOverview(symbol: String) async throws -> CompanyProfile {
  let parameters = [
    "function": "OVERVIEW",
    "symbol": symbol,
    "datatype": "json"
  ]

  let url = buildURL(parameters: parameters)
  let (data, _) = try await URLSession.shared.data(from: url)

  return try JSONDecoder().decode(CompanyProfile.self, from: data)
}

struct CompanyProfile: Codable {
  let symbol: String
  let name: String
  let description: String
  let exchange: String
  let currency: String
  let marketCap: String
  let peRatio: String
  let dividend: String
  let sector: String
  let industry: String

  enum CodingKeys: String, CodingKey {
    case symbol = "Symbol"
    case name = "Name"
    case description = "Description"
    case exchange = "Exchange"
    case currency = "Currency"
    case marketCap = "MarketCapitalization"
    case peRatio = "PERatio"
    case dividend = "DividendPerShare"
    case sector = "Sector"
    case industry = "Industry"
  }
}
```

#### INCOME_STATEMENT, BALANCE_SHEET, CASH_FLOW

These return annual and quarterly financial statements:

```swift
func getIncomeStatement(symbol: String) async throws -> IncomeStatement {
  let parameters = [
    "function": "INCOME_STATEMENT",
    "symbol": symbol,
    "datatype": "json"
  ]

  let url = buildURL(parameters: parameters)
  let (data, _) = try await URLSession.shared.data(from: url)

  return try JSONDecoder().decode(IncomeStatement.self, from: data)
}
```

#### Economic Indicators

**Endpoints:**
- `function=FEDERAL_FUNDS_RATE` — Fed Funds Rate
- `function=CPI` — Consumer Price Index (inflation)
- `function=REAL_GDP` — Real GDP growth
- `function=UNEMPLOYMENT_RATE` — Unemployment data

```swift
func getFederalFundsRate() async throws -> EconomicIndicatorData {
  let parameters = [
    "function": "FEDERAL_FUNDS_RATE",
    "interval": "monthly",
    "datatype": "json"
  ]

  let url = buildURL(parameters: parameters)
  let (data, _) = try await URLSession.shared.data(from: url)

  return try JSONDecoder().decode(EconomicIndicatorData.self, from: data)
}
```

### 7.4 Request/Response Examples

#### Request: Get NVIDIA Quote

```bash
curl "https://www.alphavantage.co/query?function=GLOBAL_QUOTE&symbol=NVDA&apikey=demo"
```

#### Response: Stock Quote

```json
{
  "Global Quote": {
    "01. symbol": "NVDA",
    "02. open": "145.30",
    "03. high": "147.89",
    "04. low": "144.52",
    "05. price": "146.23",
    "06. volume": "42,567,890",
    "07. latest trading day": "2026-02-07",
    "08. previous close": "144.15",
    "09. change": "2.08",
    "10. change percent": "1.44%"
  }
}
```

#### Response: Company Overview

```json
{
  "Symbol": "NVDA",
  "AssetType": "Common Stock",
  "Name": "NVIDIA Corporation",
  "Description": "NVIDIA Corporation is a technology company that designs and manufactures graphics processing units (GPUs) and system-on-chip units...",
  "Exchange": "NASDAQ",
  "Currency": "USD",
  "Country": "United States",
  "Sector": "Technology",
  "Industry": "Semiconductors",
  "Address": "2788 San Tomas Expressway, Santa Clara, CA 95051",
  "OfficialSite": "https://www.nvidia.com",
  "FiscalYearEnd": "January",
  "LatestQuarter": "2025-10-26",
  "MarketCapitalization": "3200000000000",
  "EBITDA": "42000000000",
  "PERatio": "65.4",
  "PEGRatio": "2.3",
  "BookValue": "15.32",
  "DividendPerShare": "0.16",
  "DividendYield": "0.001",
  "EPS": "2.24",
  "RevenuePerShareTTM": "27.89",
  "ProfitMargin": "0.42",
  "OperatingMarginTTM": "0.51",
  "ReturnOnAssetsCapitalTTM": "0.28",
  "ReturnOnEquityTTM": "0.31",
  "RevenueTTM": "60200000000",
  "GrossProfitTTM": "31000000000",
  "DilutedEPSTTM": "2.24",
  "QuarterlyEarningsGrowthYOY": "0.89",
  "QuarterlyRevenueGrowthYOY": "1.26"
}
```

### 7.5 Data Mapping to Markets View

```swift
struct StockDataForMarkets {
  let symbol: String
  let name: String
  let currentPrice: Double
  let change: Double
  let changePercent: Double
  let marketCap: String
  let peRatio: String
  let sector: String
  let industry: String

  func toMarketDataItem() -> MarketDataItem {
    let priceChange = changePercent >= 0 ? "↑ \(String(format: "%.2f", changePercent))%" : "↓ \(String(format: "%.2f", abs(changePercent)))%"

    return MarketDataItem(
      id: UUID(),
      type: .stock,
      symbol: symbol,
      name: name,
      currentValue: currentPrice,
      previousValue: currentPrice - change,
      changeAmount: change,
      changePercent: changePercent,
      displayValue: "\(String(format: "$%.2f", currentPrice)) \(priceChange)",
      timestamp: Date(),
      metadata: [
        "marketCap": marketCap,
        "peRatio": peRatio,
        "sector": sector,
        "industry": industry
      ]
    )
  }
}
```

### 7.6 Rate Limit Management

Free tier: 25 requests/day, 5 requests/minute

```swift
actor AlphaVantageRateLimiter {
  private var dailyRequestTimes: [Date] = []
  private var minuteRequestTimes: [Date] = []

  nonisolated static let shared = AlphaVantageRateLimiter()

  private let dailyLimit = 25
  private let minuteLimit = 5

  func canMakeRequest() -> Bool {
    let now = Date()

    // Daily limit
    let todaysRequests = dailyRequestTimes.filter {
      now.timeIntervalSince($0) < 86400
    }
    if todaysRequests.count >= dailyLimit {
      return false
    }

    // Per-minute limit
    let recentRequests = minuteRequestTimes.filter {
      now.timeIntervalSince($0) < 60
    }
    return recentRequests.count < minuteLimit
  }

  func recordRequest() {
    let now = Date()
    dailyRequestTimes.append(now)
    minuteRequestTimes.append(now)

    // Clean up old entries
    dailyRequestTimes.removeAll { Date().timeIntervalSince($0) > 86400 }
    minuteRequestTimes.removeAll { Date().timeIntervalSince($0) > 60 }
  }
}
```

### 7.7 Request Scheduling Strategy

Given the 25 req/day limit, requests are batched and scheduled:

```swift
class MarketDataScheduler {
  let rateLimiter = AlphaVantageRateLimiter.shared

  func scheduleMarketUpdates() {
    // Distribute requests throughout market hours (9:30 AM - 4:00 PM ET)
    let updateTimes: [TimeInterval] = [
      9.5 * 3600,   // 9:30 AM
      11 * 3600,    // 11:00 AM
      13 * 3600,    // 1:00 PM
      15 * 3600,    // 3:00 PM (before close)
      16.5 * 3600   // 4:30 PM (after close)
    ]

    for time in updateTimes {
      // Schedule batch update
      scheduleUpdate(delay: time)
    }
  }

  func scheduleUpdate(delay: TimeInterval) {
    Task {
      try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
      await updateTopStocks()
    }
  }

  private func updateTopStocks() async {
    let watchedSymbols = ["NVDA", "MSFT", "GOOGL", "META", "AMZN"]

    for symbol in watchedSymbols {
      guard rateLimiter.canMakeRequest() else {
        print("Rate limit reached, waiting for next batch")
        return
      }

      do {
        let quote = try await alphaVantageClient.getStockQuote(symbol: symbol)
        rateLimiter.recordRequest()
        // Store and process quote
      } catch {
        print("Failed to fetch \(symbol): \(error)")
      }
    }
  }
}
```

---

## 8. Finnhub Integration

### 8.1 Overview

**Provider:** Finnhub (https://finnhub.io)
**Role:** Real-time quotes, M&A data, company profiles, SEC filings
**Tier:** Tier 2 (high credibility)
**Rate Limit (Free):** 60 calls/minute, 500 per day
**Rate Limit (Paid):** 500 calls/minute

Finnhub complements Alpha Vantage by providing M&A data and SEC filings that Alpha Vantage doesn't offer.

### 8.2 Authentication

Finnhub uses API key authentication in query parameters:

```swift
class FinnhubClient {
  private let apiKey: String
  private let baseURL = "https://finnhub.io/api/v1"

  init(apiKey: String) {
    self.apiKey = apiKey
  }

  private func buildURL(endpoint: String, parameters: [String: String] = [:]) -> URL {
    var components = URLComponents(string: "\(baseURL)\(endpoint)")!
    var queryItems = parameters.map { URLQueryItem(name: $0.key, value: $0.value) }
    queryItems.append(URLQueryItem(name: "token", value: apiKey))
    components.queryItems = queryItems
    return components.url!
  }
}
```

### 8.3 Endpoints

#### /quote — Real-Time Stock Quote

**Endpoint:** `GET /quote?symbol=NVDA`

**Parameters:**

| Parameter | Type | Notes |
|-----------|------|-------|
| `symbol` | String | Stock ticker |

**Response:**

```json
{
  "c": 146.23,
  "h": 147.89,
  "l": 144.52,
  "o": 145.30,
  "pc": 144.15,
  "t": 1707340800
}
```

**Swift Implementation:**

```swift
func getQuote(symbol: String) async throws -> FinnhubQuote {
  let url = buildURL(endpoint: "/quote", parameters: ["symbol": symbol])
  let (data, _) = try await URLSession.shared.data(from: url)
  return try JSONDecoder().decode(FinnhubQuote.self, from: data)
}

struct FinnhubQuote: Codable {
  let currentPrice: Double          // c
  let high: Double                  // h
  let low: Double                   // l
  let open: Double                  // o
  let previousClose: Double         // pc
  let timestamp: Int                // t

  enum CodingKeys: String, CodingKey {
    case currentPrice = "c"
    case high = "h"
    case low = "l"
    case open = "o"
    case previousClose = "pc"
    case timestamp = "t"
  }
}
```

#### /company-profile2 — Company Profile

**Endpoint:** `GET /company-profile2?symbol=NVDA`

**Response:**

```json
{
  "country": "US",
  "currency": "USD",
  "exchange": "NASDAQ",
  "ipo": "1999-01-22",
  "marketCapitalization": 3200000,
  "name": "NVIDIA Corporation",
  "phone": "+1 408 486 2000",
  "shareOutstanding": 2410,
  "ticker": "NVDA",
  "weburl": "https://www.nvidia.com"
}
```

#### /company-news — Company News

**Endpoint:** `GET /company-news?symbol=NVDA&from=2026-02-01&to=2026-02-08`

**Parameters:**

| Parameter | Type | Notes |
|-----------|------|-------|
| `symbol` | String | Stock ticker |
| `from` | Date | Start date (YYYY-MM-DD) |
| `to` | Date | End date (YYYY-MM-DD) |

**Response (Array):**

```json
[
  {
    "category": "press",
    "datetime": 1707340800,
    "headline": "NVIDIA Announces Record Q4 Earnings",
    "id": 123456,
    "image": "https://example.com/image.jpg",
    "related": "NVDA",
    "source": "Reuters",
    "summary": "NVIDIA reported strong quarterly earnings...",
    "url": "https://example.com/article"
  }
]
```

#### /filings — SEC Filings

**Endpoint:** `GET /filings?symbol=NVDA&form=10-K`

**Parameters:**

| Parameter | Type | Notes |
|-----------|------|-------|
| `symbol` | String | Stock ticker |
| `form` | String | Form type (10-K, 10-Q, 8-K, etc.) |
| `limit` | Integer | Max results |

**Response:**

```json
{
  "filings": [
    {
      "acceptedDate": "2026-01-15 18:05:17",
      "filingDate": "2026-01-14",
      "reportDate": "2025-12-31",
      "form": "10-K",
      "url": "https://www.sec.gov/cgi-bin/viewer?action=view&cik=1045810&accession_number=0001047469-26-001234"
    }
  ]
}
```

### 8.4 M&A Data Integration

While Finnhub doesn't have a dedicated M&A endpoint, it provides M&A news via the company news endpoint and SEC filings. Additional M&A data can come from financial news sources like Reuters via NewsAPI.

```swift
func searchMergerActivity() async throws -> [M&ADeal] {
  // Use NewsAPI to search for M&A announcements
  let newsQuery = NewsQuery(
    keywords: ["merger", "acquisition", "buyout"],
    sources: ["reuters", "bloomberg"],
    sortBy: .publishedAt,
    pageSize: 50,
    page: 1,
    dateRange: DateRange(start: Date().addingTimeInterval(-604800), end: Date()) // Last 7 days
  )

  let newsResults = try await newsClient.searchNews(query: newsQuery)

  // Parse M&A deals from news articles
  var deals: [M&ADeal] = []
  for article in newsResults.articles {
    if let deal = parseMergersFromArticle(article) {
      deals.append(deal)
    }
  }

  return deals
}

func parseMergersFromArticle(_ article: NewsArticle) -> M&ADeal? {
  // Use Claude to extract M&A deal information from article
  // Returns structured M&ADeal if article contains M&A announcement
  return nil
}
```

### 8.5 Error Handling

Finnhub returns 429 (Too Many Requests) when rate limit is exceeded:

```swift
func handleFinnhubError(_ statusCode: Int) throws -> Never {
  switch statusCode {
  case 200:
    return // No error
  case 400:
    throw FinnhubError.badRequest
  case 401:
    throw FinnhubError.unauthorized
  case 429:
    throw FinnhubError.rateLimited(retryAfter: 60)
  case 500...599:
    throw FinnhubError.serverError
  default:
    throw FinnhubError.unknown
  }
}
```

### 8.6 Complementary Role with Alpha Vantage

| Data Type | Alpha Vantage | Finnhub | Hermes Usage |
|-----------|---------------|---------|------------|
| Stock Quotes | ✓ | ✓ | Alpha Vantage primary, Finnhub fallback |
| Company Profiles | ✓ | ✓ | Finnhub has better data freshness |
| Fundamentals | ✓ | Limited | Alpha Vantage primary |
| SEC Filings | Limited | ✓ | Finnhub primary |
| News | Limited | ✓ | Finnhub primary |
| M&A Data | No | No (via news) | NewsAPI + Claude parsing |

---

## 9. Product Hunt API Integration

### 9.1 Overview

**Provider:** Product Hunt (https://api.producthunt.com)
**Role:** New AI product and feature launches
**Tier:** Tier 3 (community signal, high for trend detection)
**Authentication:** OAuth2 (requires app registration)
**Rate Limit:** 50 requests/hour
**Phase:** V1 Complete

### 9.2 Authentication

Product Hunt uses OAuth2:

```swift
class ProductHuntClient {
  private let clientID: String
  private let clientSecret: String
  private let baseURL = "https://api.producthunt.com/v2"

  private var accessToken: String?

  init(clientID: String, clientSecret: String) {
    self.clientID = clientID
    self.clientSecret = clientSecret
  }

  func authenticate() async throws {
    let authURL = "https://api.producthunt.com/v2/oauth/token"
    var request = URLRequest(url: URL(string: authURL)!)
    request.httpMethod = "POST"

    let body: [String: String] = [
      "client_id": clientID,
      "client_secret": clientSecret,
      "grant_type": "client_credentials"
    ]

    request.httpBody = try JSONEncoder().encode(body)
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

    let (data, response) = try await URLSession.shared.data(for: request)

    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
      throw ProductHuntError.authenticationFailed
    }

    let authResponse = try JSONDecoder().decode(AuthResponse.self, from: data)
    self.accessToken = authResponse.accessToken
  }

  struct AuthResponse: Codable {
    let accessToken: String
    let expiresIn: Int

    enum CodingKeys: String, CodingKey {
      case accessToken = "access_token"
      case expiresIn = "expires_in"
    }
  }
}
```

### 9.3 GraphQL Queries

Product Hunt uses GraphQL. Hermes queries for trending products with AI/ML tags:

```graphql
{
  posts(first: 20, after: "cursor", topic: { slug: "ai" }) {
    edges {
      node {
        id
        name
        tagline
        description
        url
        thumbnail {
          url
        }
        makers {
          name
          username
        }
        votes {
          totalCount
        }
        createdAt
        commentsCount
        topicsEdge {
          node {
            name
            slug
          }
        }
      }
    }
  }
}
```

### 9.4 Swift Implementation

```swift
func getTrendingAIProducts() async throws -> [ProductHuntProduct] {
  let query = """
  {
    posts(first: 50, topic: { slug: "ai" }) {
      edges {
        node {
          id
          name
          tagline
          description
          url
          thumbnail { url }
          makers { name username }
          votes { totalCount }
          createdAt
        }
      }
    }
  }
  """

  let request = buildGraphQLRequest(query: query)
  let (data, _) = try await URLSession.shared.data(for: request)

  let response = try JSONDecoder().decode(ProductHuntResponse.self, from: data)
  return response.data.posts.edges.map { $0.node }
}

struct ProductHuntProduct: Codable {
  let id: String
  let name: String
  let tagline: String
  let description: String
  let url: URL
  let thumbnail: Thumbnail
  let makers: [Maker]
  let votes: Votes
  let createdAt: String

  struct Thumbnail: Codable {
    let url: URL
  }

  struct Maker: Codable {
    let name: String
    let username: String
  }

  struct Votes: Codable {
    let totalCount: Int
  }
}
```

---

## 10. YouTube Data API Integration

### 10.1 Overview

**Provider:** Google YouTube Data API v3
**Role:** Video content (conference talks, interviews, regulatory hearings)
**Tier:** Tier 4 (multimedia, credibility varies by channel)
**Rate Limit (Free):** 10,000 units/day
**Phase:** V1 Complete

### 10.2 Authentication

YouTube uses OAuth2 or API key:

```swift
class YouTubeAPIClient {
  private let apiKey: String
  private let baseURL = "https://www.googleapis.com/youtube/v3"

  init(apiKey: String) {
    self.apiKey = apiKey
  }

  private func buildURL(endpoint: String, parameters: [String: String]) -> URL {
    var components = URLComponents(string: "\(baseURL)\(endpoint)")!
    var queryItems = parameters.map { URLQueryItem(name: $0.key, value: $0.value) }
    queryItems.append(URLQueryItem(name: "key", value: apiKey))
    components.queryItems = queryItems
    return components.url!
  }
}
```

### 10.3 Endpoints

#### /search — Search Videos

**Endpoint:** `GET /search`

Search for AI/tech videos from official channels:

```swift
func searchAIVideos(query: String) async throws -> [YouTubeVideo] {
  let parameters: [String: String] = [
    "part": "snippet",
    "q": query,
    "type": "video",
    "relevanceLanguage": "en",
    "maxResults": "50",
    "channelId": "UCK0V3fz_cNYQAzMoKCVqP6Q" // Example: Anthropic channel
  ]

  let url = buildURL(endpoint: "/search", parameters: parameters)
  let (data, _) = try await URLSession.shared.data(from: url)

  let response = try JSONDecoder().decode(SearchResponse.self, from: data)
  return response.items
}

struct SearchResponse: Codable {
  let items: [YouTubeVideo]
}

struct YouTubeVideo: Codable {
  let id: VideoID
  let snippet: Snippet

  struct VideoID: Codable {
    let videoId: String
  }

  struct Snippet: Codable {
    let publishedAt: String
    let title: String
    let description: String
    let thumbnails: Thumbnails
    let channelTitle: String
  }

  struct Thumbnails: Codable {
    let medium: Thumbnail

    struct Thumbnail: Codable {
      let url: URL
      let width: Int
      let height: Int
    }
  }
}
```

#### /videos — Video Details

Get view count, duration, and metadata:

```swift
func getVideoDetails(videoID: String) async throws -> VideoDetails {
  let parameters: [String: String] = [
    "part": "statistics,contentDetails",
    "id": videoID
  ]

  let url = buildURL(endpoint: "/videos", parameters: parameters)
  let (data, _) = try await URLSession.shared.data(from: url)

  let response = try JSONDecoder().decode(VideoDetailsResponse.self, from: data)
  return response.items.first!
}
```

### 10.4 Verified Channels for Hermes

| Channel | Type | Focus |
|---------|------|-------|
| Anthropic | Official | Claude updates, research talks |
| OpenAI | Official | GPT developments, conferences |
| Google DeepMind | Official | DeepMind research |
| MIT | Conference | NeurIPS, ML conferences |
| IEEE | Conference | Technical conferences |
| Congress.gov | Government | Congressional hearings |

---

## 11. Apple Framework Integrations

### 11.1 WeatherKit

**Framework:** `WeatherKit` (part of Apple Weather services)
**Phase:** V1 Complete
**Cost:** Included with Apple Developer membership (free tier: 500,000 calls/month)

**Use Case:** Location-based weather context for industry-relevant intelligence (e.g., agriculture, energy executives).

```swift
import WeatherKit

func getWeatherContext(for location: CLLocationCoordinate2D) async throws -> WeatherData {
  let weatherService = WeatherService.shared
  return try await weatherService.weather(for: location)
}
```

### 11.2 MapKit

**Framework:** `MapKit` (native iOS mapping)
**Phase:** V1 Complete
**Cost:** Included with Apple Developer membership

**Use Case:** Geographic visualization of company operations and M&A deal locations.

```swift
import MapKit

func visualizeM&ADeal(_ deal: M&ADeal) -> MKMapView {
  let mapView = MKMapView()

  // Add annotations for acquiring and target companies
  let acquirerAnnotation = MKPointAnnotation()
  acquirerAnnotation.coordinate = deal.acquirerLocation
  acquirerAnnotation.title = deal.acquirerName

  let targetAnnotation = MKPointAnnotation()
  targetAnnotation.coordinate = deal.targetLocation
  targetAnnotation.title = deal.targetName

  mapView.addAnnotations([acquirerAnnotation, targetAnnotation])

  return mapView
}
```

### 11.3 EventKit

**Framework:** `EventKit` (calendar access)
**Phase:** V1 Complete
**Cost:** System framework
**Privacy:** Requires explicit user permission

**Use Case:** Calendar-aware intelligence — surface relevant content before meetings.

```swift
import EventKit

func getUpcomingMeetings() throws -> [EKEvent] {
  let eventStore = EKEventStore()

  // Request calendar access
  eventStore.requestFullAccessToEvents { granted, error in
    guard granted else { return }
  }

  let calendar = eventStore.defaultCalendarForNewEvents
  let predicate = eventStore.predicateForEvents(
    withStart: Date(),
    end: Date().addingTimeInterval(604800), // Next 7 days
    calendars: [calendar]
  )

  return eventStore.events(matching: predicate)
}

func generatePreMeetingBriefing(event: EKEvent) async throws -> String {
  // Extract company name from event title
  let companyName = extractCompanyName(from: event.title)

  // Generate briefing using Claude
  let briefing = try await claudeClient.generateReport(
    topic: "Recent news and developments about \(companyName)",
    depth: .brief
  )

  return briefing
}
```

---

## 12. RSS Feed Integration

### 12.1 Overview

RSS feeds are a cornerstone of Hermes's content ingestion strategy — free, standardized, widely available.

### 12.2 Feed Parser Implementation

```swift
import Foundation

class RSSFeedParser: NSObject, XMLParserDelegate {
  var items: [RSSItem] = []
  var currentItem: RSSItem?
  var currentElement = ""
  var currentValue = ""

  func parse(feedURL: URL) async throws -> [RSSItem] {
    let (data, response) = try await URLSession.shared.data(from: feedURL)

    guard (response as? HTTPURLResponse)?.statusCode == 200 else {
      throw RSSError.invalidResponse
    }

    let parser = XMLParser(data: data)
    parser.delegate = self

    guard parser.parse() else {
      throw RSSError.parseFailed(parser.parserError?.localizedDescription ?? "Unknown error")
    }

    return items
  }

  // MARK: XMLParserDelegate

  func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
    currentElement = elementName
    currentValue = ""

    if elementName == "item" || elementName == "entry" {
      currentItem = RSSItem()
    }
  }

  func parser(_ parser: XMLParser, foundCharacters string: String) {
    currentValue += string
  }

  func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
    guard var item = currentItem else { return }

    switch elementName {
    case "title":
      item.title = currentValue.trimmingCharacters(in: .whitespaces)
    case "link":
      item.link = currentValue.trimmingCharacters(in: .whitespaces)
    case "description", "summary":
      item.description = currentValue.trimmingCharacters(in: .whitespaces)
    case "pubDate", "published":
      item.pubDate = parseDate(currentValue)
    case "author", "creator":
      item.author = currentValue.trimmingCharacters(in: .whitespaces)
    case "item", "entry":
      items.append(item)
      currentItem = nil
    default:
      break
    }

    currentItem = item
    currentValue = ""
  }

  private func parseDate(_ dateString: String) -> Date? {
    // Try RFC 2822 format (RSS standard)
    let rfc2822Formatter = DateFormatter()
    rfc2822Formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
    if let date = rfc2822Formatter.date(from: dateString) {
      return date
    }

    // Try ISO 8601 format (Atom standard)
    return ISO8601DateFormatter().date(from: dateString)
  }
}

struct RSSItem {
  var title: String = ""
  var link: String = ""
  var description: String = ""
  var pubDate: Date?
  var author: String?

  func toHermesContentItem(sourceName: String, sourceTier: Int) -> HermesContentItem {
    return HermesContentItem(
      id: UUID(),
      title: title,
      sourceURL: URL(string: link) ?? URL(string: "about:blank")!,
      sourceName: sourceName,
      sourceTier: sourceTier,
      sourceCredibilityScore: 0, // Will be set based on source
      author: author,
      publishedAt: pubDate ?? Date(),
      ingestedAt: Date(),
      contentType: .breakingNews,
      rawExcerpt: description,
      rawContent: description,
      sourceCategories: [],
      hermesCategories: [.news],
      industries: [],
      qualityScore: 0,
      enrichment: nil,
      cacheTimestamp: nil,
      isRead: false,
      isSaved: false,
      collectionIDs: []
    )
  }
}
```

### 12.3 Feed Fetch and Process Pipeline

```swift
class FeedIngestionService {
  private let feedParser = RSSFeedParser()
  private let contentStore: HermesContentStore
  private let rateLimiter = FeedFetchRateLimiter()

  func refreshAllFeeds() async throws {
    let feedRegistry = try loadFeedRegistry()

    for feed in feedRegistry.enabledFeeds {
      guard rateLimiter.canFetch(feed.id) else {
        print("Rate limit: skipping \(feed.name)")
        continue
      }

      do {
        try await refreshFeed(feed)
        rateLimiter.recordFetch(feed.id)
      } catch {
        print("Failed to refresh \(feed.name): \(error)")
        feed.lastError = error
        feed.lastErrorTime = Date()
      }
    }
  }

  private func refreshFeed(_ feed: FeedConfig) async throws {
    let items = try await feedParser.parse(feedURL: URL(string: feed.url)!)

    for item in items {
      // Deduplication
      if contentStore.exists(sourceURL: item.link) {
        continue
      }

      // Convert to Hermes content item
      let contentItem = item.toHermesContentItem(
        sourceName: feed.name,
        sourceTier: feed.tier
      )

      // Store
      try contentStore.insert(contentItem)
    }

    // Update feed health metrics
    feed.lastHealthCheck = Date()
    feed.healthStatus = .healthy
    feed.lastItemCount = items.count
  }
}
```

---

## 13. Mock Data Strategy

### 13.1 Mock Provider Protocol Conformance

For development and testing without making real API calls:

```swift
class MockNewsProvider: NewsProvider {
  func fetch(query: FetchQuery) async throws -> [NewsItem] {
    return mockNewsArticles
  }

  func healthStatus() async throws -> HealthStatus {
    return .healthy
  }

  func search(keywords: [String], category: String?) async throws -> [NewsItem] {
    return mockNewsArticles.filter { article in
      keywords.allSatisfy { keyword in
        article.title.localizedCaseInsensitiveContains(keyword) ||
        article.content.localizedCaseInsensitiveContains(keyword)
      }
    }
  }

  func trendingTopics() async throws -> [NewsItem] {
    return mockNewsArticles.prefix(10)
  }
}

let mockNewsArticles: [NewsItem] = [
  NewsItem(
    id: UUID(),
    title: "Claude 3.5 Released with Improved Reasoning",
    content: "Anthropic announced Claude 3.5 with significant improvements in logical reasoning and mathematical problem-solving...",
    source: "Anthropic Blog",
    pubDate: Date(),
    category: "AI"
  ),
  // ... more mock articles
]

// Usage in SwiftUI Preview:
#Preview {
  ContentView()
    .environment(\.newsProvider, MockNewsProvider())
}
```

### 13.2 Mock Financial Data

```swift
class MockFinancialProvider: FinancialProvider {
  func getQuote(symbol: String) async throws -> StockData {
    let mockData: [String: StockData] = [
      "NVDA": StockData(
        symbol: "NVDA",
        price: 146.23,
        change: 2.08,
        changePercent: 1.44,
        volume: 42567890
      ),
      "MSFT": StockData(
        symbol: "MSFT",
        price: 428.45,
        change: 3.12,
        changePercent: 0.73,
        volume: 18234567
      )
    ]

    guard let data = mockData[symbol] else {
      throw MockError.symbolNotFound
    }

    return data
  }

  // ... other methods
}
```

---

## 14. Error Handling Matrix

Comprehensive error handling across all providers:

### 14.1 API-Specific Error Codes

| Provider | Status | Code | Meaning | Recovery |
|----------|--------|------|---------|----------|
| Claude | 401 | Unauthorized | Invalid API key | User must update key |
| Claude | 429 | Rate Limited | Too many requests | Exponential backoff, queue request |
| NewsAPI | 429 | Too Many Requests | Daily limit exceeded | Retry next day, use cache |
| arXiv | 500 | Server Error | arXiv down | Retry in 60s, use cache |
| Alpha Vantage | 429 | Rate Limited | 25 req/day exceeded | Batch requests, queue |
| Finnhub | 429 | Rate Limited | 60 calls/min exceeded | Implement per-min limiter |
| Product Hunt | 401 | Unauthorized | Invalid token | Reauthenticate |
| YouTube | 403 | Forbidden | Invalid API key | User must provide key |

### 14.2 Unified Error Handling Strategy

```swift
enum HermesAPIError: LocalizedError {
  case networkError(URLError)
  case decodingError(DecodingError)
  case authenticationFailed(String)
  case rateLimited(retryAfter: TimeInterval)
  case invalidResponse(statusCode: Int)
  case providerUnavailable(String)

  var errorDescription: String? {
    switch self {
    case .networkError(let error):
      return "Network error: \(error.localizedDescription)"
    case .decodingError:
      return "Failed to decode API response"
    case .authenticationFailed(let provider):
      return "Authentication failed for \(provider). Please check your API keys."
    case .rateLimited:
      return "Rate limit exceeded. Please try again later."
    case .invalidResponse(let code):
      return "API returned status code \(code)"
    case .providerUnavailable(let provider):
      return "\(provider) is currently unavailable. Using cached data."
    }
  }

  var recoverySuggestion: String? {
    switch self {
    case .authenticationFailed:
      return "Go to Settings > API Keys to update your credentials."
    case .rateLimited(let retryAfter):
      return "Please try again in \(Int(retryAfter)) seconds."
    case .providerUnavailable:
      return "The app will continue using cached content. Check your connection and try again."
    default:
      return nil
    }
  }
}

// Global error handler
class APIErrorHandler {
  static func handle(_ error: Error) {
    let hermesError: HermesAPIError

    if let urlError = error as? URLError {
      hermesError = .networkError(urlError)
    } else if let decodingError = error as? DecodingError {
      hermesError = .decodingError(decodingError)
    } else {
      hermesError = .invalidResponse(statusCode: 0)
    }

    // Log error
    logger.error("\(hermesError.errorDescription ?? "Unknown error")")

    // Notify user if critical
    if case .authenticationFailed = hermesError {
      // Show alert to user
      NotificationCenter.default.post(
        name: NSNotification.Name("APIAuthenticationFailed"),
        object: hermesError
      )
    }
  }
}
```

---

## 15. Rate Limit Orchestration

### 15.1 Global Rate Limit Manager

Since Hermes uses multiple APIs with different limits, a global orchestrator manages the overall request volume:

```swift
actor GlobalRateLimitOrchestrator {
  nonisolated static let shared = GlobalRateLimitOrchestrator()

  private var apiLimits: [String: APILimitManager] = [
    "claude": APILimitManager(requestsPerMinute: 60),
    "newsapi": APILimitManager(requestsPerDay: 100),
    "alphavantage": APILimitManager(requestsPerDay: 25, requestsPerMinute: 5),
    "finnhub": APILimitManager(requestsPerMinute: 60),
    "productHunt": APILimitManager(requestsPerHour: 50),
    "youtube": APILimitManager(unitsPerDay: 10000)
  ]

  private let dailyBudget = 2.00 // $2 per user per day for Claude
  private var dailySpent = 0.0

  func canMakeRequest(to api: String) -> Bool {
    guard let limit = apiLimits[api] else { return false }
    return limit.canMakeRequest()
  }

  func recordRequest(to api: String, cost: Double = 0) {
    apiLimits[api]?.recordRequest()
    if api == "claude" {
      dailySpent += cost
    }
  }

  func getRemainingDailyBudget() -> Double {
    return dailyBudget - dailySpent
  }
}

struct APILimitManager {
  var requestsPerMinute: Int?
  var requestsPerDay: Int?
  var requestsPerHour: Int?
  var unitsPerDay: Int? // For YouTube

  private var minuteRequests: [Date] = []
  private var hourRequests: [Date] = []
  private var dayRequests: [Date] = []

  mutating func canMakeRequest() -> Bool {
    let now = Date()

    // Check minute limit
    if let limit = requestsPerMinute {
      minuteRequests.removeAll { now.timeIntervalSince($0) > 60 }
      if minuteRequests.count >= limit {
        return false
      }
    }

    // Check hour limit
    if let limit = requestsPerHour {
      hourRequests.removeAll { now.timeIntervalSince($0) > 3600 }
      if hourRequests.count >= limit {
        return false
      }
    }

    // Check day limit
    if let limit = requestsPerDay {
      dayRequests.removeAll { now.timeIntervalSince($0) > 86400 }
      if dayRequests.count >= limit {
        return false
      }
    }

    return true
  }

  mutating func recordRequest() {
    let now = Date()
    minuteRequests.append(now)
    hourRequests.append(now)
    dayRequests.append(now)
  }
}
```

---

## 16. API Health & Monitoring Dashboard

### 16.1 Health Status Tracking

```swift
struct APIHealthStatus {
  let provider: String
  let status: HealthState
  let lastCheck: Date
  let lastSuccess: Date?
  let consecutiveFailures: Int
  let averageLatency: TimeInterval
  let errorRate: Double

  enum HealthState {
    case healthy
    case degraded
    case unavailable
  }
}

class HealthMonitor {
  private var statusHistory: [APIHealthStatus] = []

  func checkHealth(for provider: String) async -> APIHealthStatus {
    let startTime = Date()

    do {
      _ = try await makeHealthCheckRequest(provider: provider)
      let latency = Date().timeIntervalSince(startTime)

      return APIHealthStatus(
        provider: provider,
        status: .healthy,
        lastCheck: Date(),
        lastSuccess: Date(),
        consecutiveFailures: 0,
        averageLatency: latency,
        errorRate: 0
      )
    } catch {
      return APIHealthStatus(
        provider: provider,
        status: .unavailable,
        lastCheck: Date(),
        lastSuccess: nil,
        consecutiveFailures: 1,
        averageLatency: 0,
        errorRate: 1.0
      )
    }
  }

  private func makeHealthCheckRequest(provider: String) async throws {
    switch provider {
    case "claude":
      _ = try await claudeClient.testConnection()
    case "newsapi":
      _ = try await newsClient.getTopHeadlines()
    case "arxiv":
      _ = try await arxivClient.searchPapers(categories: ["cs.AI"], maxResults: 1)
    default:
      throw MonitorError.unknownProvider
    }
  }
}
```

### 16.2 Monitoring Dashboard View

```swift
struct APIHealthDashboardView: View {
  @State var healthStatuses: [APIHealthStatus] = []
  @State var isRefreshing = false

  var body: some View {
    NavigationStack {
      List {
        ForEach(healthStatuses, id: \.provider) { status in
          HStack {
            Image(systemName: statusIcon(status.status))
              .foregroundColor(statusColor(status.status))

            VStack(alignment: .leading) {
              Text(status.provider)
                .font(.headline)
              Text("Avg latency: \(String(format: "%.0f", status.averageLatency * 1000))ms")
                .font(.caption)
                .foregroundColor(.secondary)
            }

            Spacer()

            Text(status.status.description)
              .font(.caption)
              .foregroundColor(statusColor(status.status))
          }
        }
      }
      .navigationTitle("API Health")
      .toolbar {
        ToolbarItem(placement: .topBarTrailing) {
          Button(action: refreshHealth) {
            Image(systemName: "arrow.clockwise")
          }
          .disabled(isRefreshing)
        }
      }
    }
  }

  private func refreshHealth() {
    isRefreshing = true
    Task {
      let monitor = HealthMonitor()
      let providers = ["claude", "newsapi", "arxiv", "alphavantage", "finnhub"]

      var statuses: [APIHealthStatus] = []
      for provider in providers {
        let status = await monitor.checkHealth(for: provider)
        statuses.append(status)
      }

      await MainActor.run {
        healthStatuses = statuses
        isRefreshing = false
      }
    }
  }

  private func statusIcon(_ status: APIHealthStatus.HealthState) -> String {
    switch status {
    case .healthy:
      return "checkmark.circle.fill"
    case .degraded:
      return "exclamationmark.circle.fill"
    case .unavailable:
      return "xmark.circle.fill"
    }
  }

  private func statusColor(_ status: APIHealthStatus.HealthState) -> Color {
    switch status {
    case .healthy:
      return .green
    case .degraded:
      return .yellow
    case .unavailable:
      return .red
    }
  }
}
```

---

## 17. Appendix A: Response Schema Examples

This appendix provides complete JSON examples for each major API integration.

### A.1 Claude Messages API Response

```json
{
  "id": "msg_0123456789abcdef",
  "type": "message",
  "role": "assistant",
  "content": [
    {
      "type": "text",
      "text": "Based on the latest trends in AI infrastructure development, here are the key insights for your organization:\n\n**Market Position:**\nThe competitive landscape continues to consolidate around a small number of large language model providers. NVIDIA's dominance in GPU supply creates a critical dependency for all AI infrastructure players.\n\n**Strategic Implications:**\n1. **Supply Chain Risk**: GPU availability remains the primary constraint on AI adoption rates\n2. **Cost Dynamics**: As competition increases, margins compress and require scale for viability\n3. **Regulatory Environment**: Several jurisdictions are implementing AI governance frameworks that may impact international deployment\n\n**Recommendations for Your Strategy:**\n- Evaluate partnerships with multiple GPU manufacturers to reduce concentration risk\n- Consider the implications of emerging open-source alternatives\n- Monitor regulatory developments in key markets (EU, US, China)\n\nWould you like me to generate a deeper analysis on any of these topics?"
    }
  ],
  "model": "claude-opus-4-1",
  "stop_reason": "end_turn",
  "stop_sequence": null,
  "usage": {
    "input_tokens": 1847,
    "output_tokens": 412
  }
}
```

### A.2 NewsAPI Search Response (Abbreviated)

```json
{
  "status": "ok",
  "totalResults": 2847,
  "articles": [
    {
      "source": {
        "id": "techcrunch",
        "name": "TechCrunch"
      },
      "author": "Sarah Chen",
      "title": "Anthropic Releases Claude 3.5 with Extended Context",
      "description": "Anthropic announced Claude 3.5 today with improved reasoning and a 200k context window...",
      "url": "https://techcrunch.com/2026/02/07/claude-35-release/",
      "urlToImage": "https://example.com/claude-35.jpg",
      "publishedAt": "2026-02-07T14:30:00Z",
      "content": "Anthropic unveiled Claude 3.5 today, marking a significant step forward in large language model capabilities... [FULL CONTENT]"
    }
  ]
}
```

### A.3 arXiv Feed Response (XML Snippet)

```xml
<entry>
  <id>http://arxiv.org/abs/2602.01234v1</id>
  <published>2026-02-07T00:00:00Z</published>
  <title>Efficient Transformers for Long-Sequence Processing</title>
  <summary>This paper introduces FlashAttention v3, reducing computational complexity from O(n²) to O(n log n)...</summary>
  <author><name>Alice Wang</name></author>
  <author><name>Bob Chen</name></author>
  <category term="cs.LG"/>
  <category term="stat.ML"/>
  <link href="http://arxiv.org/pdf/2602.01234v1" type="application/pdf"/>
</entry>
```

### A.4 Alpha Vantage Quote Response

```json
{
  "Global Quote": {
    "01. symbol": "NVDA",
    "02. open": "145.30",
    "03. high": "147.89",
    "04. low": "144.52",
    "05. price": "146.23",
    "06. volume": "42567890",
    "07. latest trading day": "2026-02-07",
    "08. previous close": "144.15",
    "09. change": "2.08",
    "10. change percent": "1.44%"
  }
}
```

---

## 18. Appendix B: Request/Response Flow Diagrams

### B.1 Content Curation Flow

```
User Opens Hermes
    │
    ▼
Check Cache (Recent Content Available?)
    │
    ├─→ YES: Display cached content
    │         │
    │         ▼
    │    Mark as "Updated X minutes ago"
    │
    └─→ NO / Scheduled Refresh
        │
        ▼
    Fetch from All Sources (Parallel):
    ├─ NewsAPI (Latest news)
    ├─ RSS Feeds (Multiple sources)
    ├─ arXiv (Research papers)
    └─ Product Hunt (Trending products)
        │
        ▼
    Normalize to HermesContentItem
        │
        ▼
    Deduplication Check
    (Remove duplicate coverage)
        │
        ▼
    Claude Curation AI
    (Score relevance to user profile)
        │
        ▼
    Rank & Filter
    (Keep top 50-100 items by score)
        │
        ▼
    Store in Local Cache
        │
        ▼
    Update UI with Fresh Content
```

### B.2 Report Generation Flow

```
User Enters Topic → "Renewable Energy AI Integration"
    │
    ▼
Claude Generation
    │
    ├─→ Stream Start: Show "Generating..."
    │
    ├─→ Call Claude with Streaming
    │   {
    │     "model": "claude-opus-4-1",
    │     "max_tokens": 2048,
    │     "messages": [
    │       {
    │         "role": "user",
    │         "content": "Generate a comprehensive report..."
    │       }
    │     ]
    │   }
    │
    ├─→ Receive Streamed Content (Chunks)
    │   Display incrementally
    │
    ├─→ Stream End: Show completion
    │
    ▼
Cache Generated Report
    │
    ▼
Offer Actions:
├─ PDF Export
├─ Share
├─ Save to Collection
└─ Copy Text
```

---

## 19. Appendix C: Authentication Setup Guide

### C.1 Claude API Key Setup

1. Navigate to https://console.anthropic.com
2. Sign in or create account
3. Go to API Keys section
4. Click "Create Key"
5. Copy key and store securely
6. In Hermes Settings > API Keys > Add Claude Key
7. Paste key into secure input field
8. Click "Verify & Save"
9. Key is stored in iOS Keychain

### C.2 NewsAPI Key Setup

1. Navigate to https://newsapi.org
2. Sign up for free account
3. Go to Settings > API Keys
4. Copy your API key
5. In Hermes Settings > API Keys > Add NewsAPI Key
6. Paste and save

### C.3 Alpha Vantage Key Setup

1. Navigate to https://www.alphavantage.co
2. Sign up for free account
3. API key provided immediately via email
4. In Hermes Settings > API Keys > Add Alpha Vantage Key
5. Paste and save

---

*This API Integration Specification provides the complete technical blueprint for implementing all data source integrations in Hermes. Every endpoint, parameter, response format, and error handling strategy specified here enables developers to build the data ingestion layer with precision and confidence.*

*Document Version: 1.0*
*Date: February 2026*
*Status: Draft — Ready for Implementation*
