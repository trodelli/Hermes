# Hermes — Technical Architecture Document

**Document Type:** Technical Architecture Document
**Version:** 1.0
**Date:** February 2026
**Status:** Draft — Derived from Foundation Vision v1.0
**Parent Document:** HERMES_FOUNDATION_VISION.md
**Classification:** Technical Blueprint — Defines system structure, data flow, state management, and technology decisions

---

> *"Architecture is the thoughtful making of space — the space between components is as important as the components themselves."*

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Architecture Overview](#2-architecture-overview)
3. [Technology Stack](#3-technology-stack)
4. [Application Layer Architecture](#4-application-layer-architecture)
5. [Data Layer Architecture](#5-data-layer-architecture)
6. [Networking Layer](#6-networking-layer)
7. [AI Intelligence Layer Architecture](#7-ai-intelligence-layer-architecture)
8. [State Management](#8-state-management)
9. [Caching Architecture](#9-caching-architecture)
10. [Offline Architecture](#10-offline-architecture)
11. [Background Processing](#11-background-processing)
12. [Security Architecture](#12-security-architecture)
13. [Error Handling Architecture](#13-error-handling-architecture)
14. [Performance Architecture](#14-performance-architecture)
15. [Concurrency Architecture](#15-concurrency-architecture)
16. [File & Project Structure](#16-file--project-structure)
17. [Architecture Decision Records](#17-architecture-decision-records)

---

## 1. Purpose & Scope

This document defines how Hermes is built — the system architecture, component boundaries, data flow patterns, state management strategy, and technology decisions that form the blueprint for implementation. Every architectural decision is documented with rationale and alternatives considered.

---

## 2. Architecture Overview

### 2.1 System Architecture Diagram

```
┌────────────────────────────────────────────────────────────────────┐
│                        HERMES iOS APPLICATION                      │
├────────────────────────────────────────────────────────────────────┤
│                                                                    │
│  ┌────────────────────────────────────────────────────────────┐    │
│  │                    PRESENTATION LAYER                      │    │
│  │  ┌──────┐ ┌──────┐ ┌─────────┐ ┌─────────┐ ┌────────┐      │    │
│  │  │ Home │ │ News │ │ Reports │ │ Markets │ │ Trends │      │    │
│  │  └──┬───┘ └──┬───┘ └────┬────┘ └────┬────┘ └───┬────┘      │    │
│  │     │        │          │           │           │          │    │
│  │  ┌──┴────────┴──────────┴───────────┴───────────┴──┐       │    │
│  │  │           SHARED UI COMPONENTS                  │       │    │
│  │  │  ContentCard · EnrichmentView · SourceBadge     │       │    │
│  │  │  LearnMore · DepthControl · MarketIndicator     │       │    │
│  │  └─────────────────────┬───────────────────────────┘       │    │
│  └────────────────────────┼───────────────────────────────────┘    │
│                           │                                        │
│  ┌────────────────────────┼───────────────────────────────────┐    │
│  │                 DOMAIN LAYER (ViewModels)                  │    │
│  │  HomeViewModel · NewsViewModel · ReportsViewModel          │    │
│  │  MarketsViewModel · TrendsViewModel · SettingsViewModel    │    │
│  │  OnboardingViewModel · BriefingViewModel                   │    │
│  └────────────────────────┬───────────────────────────────────┘    │
│                           │                                        │
│  ┌────────────────────────┼───────────────────────────────────┐    │
│  │                   SERVICE LAYER                            │    │
│  │  ┌──────────────┐ ┌──────────────┐ ┌────────────────┐      │    │
│  │  │ ContentService│ │  AIService   │ │PersonalizationSvc│   │    │
│  │  │ (Curation,   │ │  (Claude API │ │ (Profile, Prefs │     │    │
│  │  │  Ingestion)  │ │  Integration)│ │  Scoring)       │     │    │
│  │  └──────┬───────┘ └──────┬───────┘ └───────┬────────┘      │    │
│  │         │                │                 │               │    │
│  │  ┌──────┴───────┐ ┌─────┴──────┐ ┌─────────┴────────┐      │    │
│  │  │ MarketService│ │CacheService │ │NotificationService│    │    │
│  │  │ (Financial   │ │ (Storage,  │ │ (Scheduling,     │      │    │
│  │  │  Data)       │ │  Eviction) │ │  Delivery)       │      │    │
│  │  └──────┬───────┘ └─────┬──────┘ └──────────────────┘      │    │
│  └─────────┼───────────────┼──────────────────────────────────┘    │
│            │               │                                       │
│  ┌─────────┼───────────────┼───────────────────────────────┐       │
│  │         DATA LAYER                                      │       │
│  │  ┌──────┴───────────────┴───────────┐ ┌───────────────┐ │       │
│  │  │         SwiftData Store          │ │   Keychain    │ │       │
│  │  │  ContentItem · UserProfile       │ │   (API Keys)  │ │       │
│  │  │  Collection · Enrichment         │ │               │ │       │ 
│  │  │  MarketData · Report · Briefing  │ │               │ │       │
│  │  └──────────────────────────────────┘ └───────────────┘ │       │
│  └─────────────────────────────────────────────────────────┘       │
│                                                                    │
├────────────────────────────────────────────────────────────────────┤
│                      EXTERNAL SERVICES                             │
│  ┌──────────┐ ┌─────────┐ ┌──────────────┐ ┌─────────┐             │ 
│  │ Claude   │ │ NewsAPI │ │ Alpha Vantage ││ Finnhub │             │
│  │ API      │ │         │ │              │ │         │             │
│  └──────────┘ └─────────┘ └──────────────┘ └─────────┘             │
│  ┌──────────┐ ┌─────────┐ ┌──────────────┐ ┌─────────┐             │
│  │ arXiv    │ │ RSS     │ │ Product Hunt │ │ YouTube │             │ 
│  │ API      │ │ Feeds   │ │ API          │ │ Data API│             │
│  └──────────┘ └─────────┘ └──────────────┘ └─────────┘             │
└────────────────────────────────────────────────────────────────────┘
```

### 2.2 Layer Responsibilities

| Layer | Responsibility | Key Principle |
|-------|---------------|---------------|
| **Presentation** | SwiftUI views, UI components, user interaction | Declarative, state-driven, no business logic |
| **Domain** | ViewModels connecting views to services; view state management | Observable, mediates between presentation and service |
| **Service** | Business logic, API orchestration, data transformation | Protocol-defined interfaces, testable, async |
| **Data** | Persistence, caching, secure storage | SwiftData for models, Keychain for secrets |
| **External** | API clients, network communication | Abstracted behind protocols, swappable |

### 2.3 Architectural Principles

**Unidirectional Data Flow:** Data flows down from services through ViewModels to views. User actions flow up from views through ViewModels to services. Views never call services directly.

**Protocol-Oriented Design:** All service interfaces are defined as protocols. Implementations can be swapped for testing, mock data, or alternative providers.

**Actor-Based Concurrency:** Shared mutable state is managed through Swift actors. The main thread is protected from heavy computation.

**Local-First:** The application functions with cached data when offline. Cloud services enhance but don't require.

---

## 3. Technology Stack

### 3.1 Core Technologies

| Component | Technology | Version | Rationale |
|-----------|------------|---------|-----------|
| Language | Swift | 6.0 | Latest language features, strict concurrency |
| UI Framework | SwiftUI | iOS 17+ | Declarative, reactive, Apple-recommended |
| Persistence | SwiftData | iOS 17+ | Native Swift persistence, @Model macro |
| Concurrency | Swift Concurrency | Built-in | async/await, actors, structured concurrency |
| Networking | URLSession | Built-in | Native, async/await support, no dependencies |
| Secrets | iOS Keychain | Built-in | Secure credential storage |
| Notifications | UserNotifications | Built-in | Local and remote notification support |
| Audio | AVFoundation | Built-in | Speech synthesis for Voice Briefing |
| Logging | os.log (Unified Logging) | Built-in | Structured, privacy-aware logging |

### 3.2 Deployment Targets

| Platform | Minimum | Recommended | Notes |
|----------|---------|-------------|-------|
| iOS | 17.0 | 18.0+ | SwiftData requires iOS 17 |
| Xcode | 16.0 | Latest | Swift 6 support |
| Swift | 6.0 | 6.0 | Strict concurrency checking |

### 3.3 Third-Party Dependencies

Following the Moebius dependency philosophy — prefer building over borrowing for core functionality, prefer Apple frameworks over third-party:

| Dependency | Purpose | Justification | Alternative Considered |
|-----------|---------|---------------|----------------------|
| None planned | — | Apple frameworks cover all V1 needs | — |

The V1 architecture is designed with zero third-party dependencies. URLSession handles networking, SwiftData handles persistence, and JSONDecoder/JSONEncoder handle serialization. This maximizes stability, minimizes attack surface, and eliminates dependency management overhead.

---

## 4. Application Layer Architecture

### 4.1 App Entry Point

```swift
@main
struct HermesApp: App {
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
        }
    }
}
```

### 4.2 Navigation Architecture

Hermes uses a tab-based navigation pattern with modal presentations for detail views.

```
RootView
├── OnboardingFlow (presented if !onboardingComplete)
│   ├── IndustrySelectionView
│   └── InterestSelectionView
│
└── MainTabView (after onboarding)
    ├── Tab 1: HomeView
    │   ├── MorningBriefingSheet
    │   ├── ContentDetailView
    │   └── CollectionsView
    │
    ├── Tab 2: NewsView
    │   ├── ContentDetailView
    │   └── LearnMoreSheet
    │
    ├── Tab 3: ReportsView
    │   ├── ReportGenerationView
    │   └── ReportDetailView
    │
    ├── Tab 4: MarketsView
    │   ├── CompanyProfileView
    │   ├── DealDetailView
    │   └── WatchListView
    │
    └── Tab 5: TrendsView
        ├── ContentDetailView
        └── MediaPlayerView
```

### 4.3 ViewModel Pattern

ViewModels follow the `@Observable` pattern introduced in iOS 17:

```swift
@Observable
final class NewsViewModel {
    // Published state
    private(set) var contentItems: [ContentItem] = []
    private(set) var isLoading = false
    private(set) var selectedCategory: ContentCategory = .news
    private(set) var error: HermesError?

    // Dependencies (injected)
    private let contentService: ContentServiceProtocol
    private let aiService: AIServiceProtocol
    private let personalizationService: PersonalizationServiceProtocol

    // Actions
    func loadContent() async { ... }
    func refreshContent() async { ... }
    func selectCategory(_ category: ContentCategory) { ... }
    func expandContent(_ item: ContentItem) async { ... }
}
```

---

## 5. Data Layer Architecture

### 5.1 SwiftData Models

**ContentItem — Core content model:**

```swift
@Model
final class ContentItem {
    @Attribute(.unique) var id: UUID
    var title: String
    var sourceURL: URL
    var sourceName: String
    var sourceTier: Int
    var sourceCredibilityScore: Int
    var author: String?
    var publishedAt: Date
    var ingestedAt: Date
    var contentType: String  // ContentType raw value
    var rawExcerpt: String
    var rawContent: String?
    var qualityScore: Int
    var isRead: Bool
    var isSaved: Bool
    var cacheTimestamp: Date?

    @Relationship(deleteRule: .cascade)
    var enrichment: EnrichmentData?

    @Relationship(inverse: \Collection.items)
    var collections: [Collection]
}
```

**EnrichmentData — AI-generated enrichment:**

```swift
@Model
final class EnrichmentData {
    var id: UUID
    var summary: String?
    var keyInsight: String?
    var keyTakeaways: [String]
    var suggestedActions: [String]
    var relatedContentIDs: [UUID]
    var learnMoreTerms: [LearnMoreTerm]
    var generatedAt: Date
    var claudeModelVersion: String
    var depthLevel: String  // Brief, Standard, Deep

    var contentItem: ContentItem?
}
```

**UserProfile — Personalization model:**

```swift
@Model
final class UserProfile {
    var id: UUID
    var primaryIndustry: String
    var secondaryInterests: [String]
    var crossSectorTags: [String]
    var depthPreference: String  // Brief, Standard, Deep
    var notificationTier: String  // Minimal, Standard, Active, Custom
    var onboardingCompletedAt: Date?
    var createdAt: Date
    var updatedAt: Date
}
```

**Collection — Saved content organization:**

```swift
@Model
final class Collection {
    @Attribute(.unique) var id: UUID
    var name: String
    var createdAt: Date
    var isDefault: Bool  // For "Saved Items", "Board Prep", "Research"

    @Relationship(deleteRule: .nullify)
    var items: [ContentItem]
}
```

**MarketData — Financial data:**

```swift
@Model
final class MarketData {
    var id: UUID
    var symbol: String
    var name: String
    var dataType: String  // Index, Stock, Economic
    var currentPrice: Double
    var change: Double
    var changePercent: Double
    var lastUpdated: Date
    var isWatched: Bool
}
```

### 5.2 Data Relationships

```
UserProfile (1) ──────────── (*) InteractionLog
     │
     └── drives personalization for ──► ContentItem ranking

ContentItem (1) ──── (0..1) EnrichmentData
ContentItem (*) ──── (*) Collection

MarketData (1) ──── (*) CompanyAnalysis
```

### 5.3 Migration Strategy

- SwiftData lightweight migration handles simple schema changes (adding properties, renaming)
- Complex migrations use versioned schema with explicit migration plans
- Data validation runs after every migration
- A bundled "baseline" database supports fresh installs without migration

---

## 6. Networking Layer

### 6.1 Network Architecture

All networking goes through a centralized `NetworkClient` that provides:
- Request construction and execution
- Response decoding
- Error handling and retry logic
- Rate limit management
- Request/response logging

```swift
protocol NetworkClientProtocol {
    func request<T: Decodable>(_ endpoint: Endpoint) async throws -> T
    func requestData(_ endpoint: Endpoint) async throws -> Data
    func stream(_ endpoint: Endpoint) -> AsyncThrowingStream<Data, Error>
}

actor NetworkClient: NetworkClientProtocol {
    private let session: URLSession
    private let rateLimiter: RateLimiter
    private let retryPolicy: RetryPolicy

    func request<T: Decodable>(_ endpoint: Endpoint) async throws -> T {
        let data = try await executeWithRetry(endpoint)
        return try JSONDecoder().decode(T.self, from: data)
    }
}
```

### 6.2 Endpoint Abstraction

```swift
struct Endpoint {
    let baseURL: URL
    let path: String
    let method: HTTPMethod
    let headers: [String: String]
    let queryParameters: [String: String]
    let body: Data?
    let timeout: TimeInterval
    let requiresAuth: Bool
}
```

### 6.3 Rate Limiting

Each API provider has its own rate limiter:

| Provider | Rate Limit | Strategy |
|----------|-----------|----------|
| Claude API | Per-plan limits | Queue with priority scheduling |
| NewsAPI | 100 req/day (free) | Batch requests, cache aggressively |
| Alpha Vantage | 25 req/day (free) | Batch requests, hourly scheduling |
| Finnhub | 60 calls/min (free) | Token bucket with backpressure |
| arXiv | No explicit limit | Respectful rate (1 req/3 sec) |
| RSS Feeds | No limit | Hourly polling |

### 6.4 Retry Policy

```swift
struct RetryPolicy {
    let maxRetries: Int           // Default: 3
    let baseDelay: TimeInterval   // Default: 1.0 second
    let maxDelay: TimeInterval    // Default: 30.0 seconds
    let backoffMultiplier: Double // Default: 2.0
    let retryableErrors: Set<Int> // HTTP 429, 500, 502, 503, 504
}
```

---

## 7. AI Intelligence Layer Architecture

### 7.1 AI Service Architecture

```swift
protocol AIServiceProtocol {
    func curateContent(_ items: [RawContentItem], profile: UserProfile) async throws -> [ScoredContentItem]
    func generateEnrichment(for item: ContentItem, profile: UserProfile, depth: DepthLevel) async throws -> EnrichmentData
    func generateBriefing(from items: [ContentItem], profile: UserProfile) async throws -> MorningBriefing
    func generateReport(topic: String, profile: UserProfile) -> AsyncThrowingStream<ReportChunk, Error>
    func generateExplainer(term: String, context: String, profile: UserProfile) async throws -> LearnMoreExplainer
}
```

### 7.2 Claude API Client

```swift
actor ClaudeAPIClient {
    private let networkClient: NetworkClientProtocol
    private let apiKey: String
    private let modelVersion: String

    func sendMessage(prompt: ClaudePrompt) async throws -> ClaudeResponse { ... }
    func streamMessage(prompt: ClaudePrompt) -> AsyncThrowingStream<ClaudeStreamChunk, Error> { ... }
}
```

### 7.3 Prompt Management

Prompts are version-controlled, structured objects:

```swift
struct ClaudePrompt {
    let systemMessage: String
    let userMessage: String
    let maxTokens: Int
    let temperature: Double
    let responseFormat: ResponseFormat  // Structured JSON, plain text

    static func enrichment(content: ContentItem, profile: UserProfile, depth: DepthLevel) -> ClaudePrompt { ... }
    static func briefing(items: [ContentItem], profile: UserProfile) -> ClaudePrompt { ... }
    static func curation(items: [RawContentItem], profile: UserProfile) -> ClaudePrompt { ... }
    static func explainer(term: String, context: String, profile: UserProfile) -> ClaudePrompt { ... }
    static func report(topic: String, profile: UserProfile) -> ClaudePrompt { ... }
}
```

### 7.4 AI Response Validation

Every Claude response passes through validation before use:

```swift
struct AIResponseValidator {
    func validateEnrichment(_ response: ClaudeResponse) throws -> ValidatedEnrichment {
        // Check required fields present
        // Verify summary length within bounds
        // Validate takeaway count
        // Check for coherence signals
        // Return validated or throw
    }
}
```

---

## 8. State Management

### 8.1 State Categories

| State Type | Storage | Scope | Persistence |
|-----------|---------|-------|-------------|
| **UI State** | @State, @Binding | View-local | Transient |
| **View State** | @Observable ViewModel | Feature-scoped | Session lifetime |
| **App State** | AppState (global @Observable) | App-wide | Session lifetime |
| **User Data** | SwiftData | Persistent | Device lifetime |
| **Secrets** | Keychain | Persistent | Until user deletes |
| **Cache** | SwiftData + FileManager | Persistent | LRU eviction |

### 8.2 AppState

```swift
@Observable
final class AppState {
    var isOnboardingComplete: Bool
    var currentDepthLevel: DepthLevel = .standard
    var isOffline: Bool = false
    var activeTab: Tab = .home

    // Service references
    let contentService: ContentServiceProtocol
    let aiService: AIServiceProtocol
    let personalizationService: PersonalizationServiceProtocol
    let marketService: MarketServiceProtocol
    let cacheService: CacheServiceProtocol
    let notificationService: NotificationServiceProtocol
}
```

### 8.3 Data Flow

```
User Action (tap, scroll, pull-to-refresh)
    │
    ▼
View calls ViewModel method
    │
    ▼
ViewModel calls Service (async)
    │
    ├── Service checks Cache first
    │   ├── Cache hit → return cached data
    │   └── Cache miss → fetch from network
    │
    ▼
Service updates ViewModel state (@Observable)
    │
    ▼
SwiftUI re-renders affected views
```

---

## 9. Caching Architecture

### 9.1 Cache Layers

```
┌─────────────────────────────────┐
│     In-Memory Cache             │  ← Hot data, current session
│     (Dictionary-based)          │     TTL: Session lifetime
├─────────────────────────────────┤
│     SwiftData Cache             │  ← Persistent structured data
│     (ContentItem, Enrichment)   │     TTL: Per retention policy
├─────────────────────────────────┤
│     File Cache                  │  ← Images, large media
│     (FileManager, tmp/cache)    │     TTL: LRU, max 500MB
└─────────────────────────────────┘
```

### 9.2 Cache Service

```swift
actor CacheService: CacheServiceProtocol {
    private let modelContext: ModelContext
    private let fileManager: FileManager
    private let maxCacheSize: Int  // Bytes (default 500MB)

    func cacheContent(_ item: ContentItem) async { ... }
    func getCachedContent(id: UUID) async -> ContentItem? { ... }
    func cacheEnrichment(_ enrichment: EnrichmentData, for contentID: UUID) async { ... }
    func evictLRU() async { ... }
    func clearCache(preserveSaved: Bool) async { ... }
    func currentCacheSize() async -> Int { ... }
}
```

### 9.3 Cache Invalidation

| Content Type | Invalidation Trigger | Behavior |
|-------------|---------------------|----------|
| Content items | 30-day age OR LRU eviction | Remove unless saved |
| Enrichment data | Parent content evicted | Cascade delete |
| Market data | Hourly refresh | Replace with fresh data |
| Morning briefing | New briefing generated | Replace, keep 7 most recent |
| Reports | Never auto-evicted | Protected, user-managed |
| Saved items | Never auto-evicted | Protected |
| Images | LRU within file cache budget | Evict oldest |

---

## 10. Offline Architecture

### 10.1 Connectivity Monitoring

```swift
@Observable
final class ConnectivityMonitor {
    private(set) var isConnected: Bool = true
    private(set) var connectionType: ConnectionType = .wifi

    // NWPathMonitor-based implementation
    func startMonitoring() { ... }
}
```

### 10.2 Offline Behavior Matrix

| Feature | Online Behavior | Offline Behavior |
|---------|----------------|-----------------|
| Morning Briefing | Display current | Display cached (with "Cached" indicator) |
| News Feed | Fetch + display | Display cached content |
| Content Enrichment | Generate on-demand | Display cached enrichment; new = "Requires connection" |
| Report Generation | Generate via Claude | "Requires connection" + access to cached reports |
| Market Data | Fetch real-time | Display cached data with "Last updated" timestamp |
| Learn More | Generate via Claude | Display cached explainers; new = "Requires connection" |
| Save to Collection | Works (local operation) | Works (local operation) |
| Settings Changes | Works (local operation) | Works (local operation) |
| Pull-to-Refresh | Fetches new content | Shows "No connection" message with retry |

### 10.3 Sync on Reconnection

When connectivity is restored:
1. Trigger content refresh for all views
2. Process any queued operations (none in V1; V2 may have sync)
3. Remove offline indicators
4. Generate fresh enrichment for any content that was accessed but not enriched while offline

---

## 11. Background Processing

### 11.1 Background Tasks

| Task | Framework | Frequency | Purpose |
|------|-----------|-----------|---------|
| Content Refresh | BGAppRefreshTask | Hourly | Fetch new content from all sources |
| Morning Briefing | BGProcessingTask | Daily (early morning) | Generate daily briefing |
| Cache Maintenance | BGProcessingTask | Daily | Evict expired content, maintain cache size |
| Feed Health Check | BGAppRefreshTask | Every 6 hours | Verify RSS feed health |

### 11.2 Background Refresh Implementation

```swift
func registerBackgroundTasks() {
    BGTaskScheduler.shared.register(
        forTaskWithIdentifier: "com.hermes.content-refresh",
        using: nil
    ) { task in
        self.handleContentRefresh(task: task as! BGAppRefreshTask)
    }
}

func scheduleContentRefresh() {
    let request = BGAppRefreshTaskRequest(identifier: "com.hermes.content-refresh")
    request.earliestBeginDate = Date(timeIntervalSinceNow: 3600) // 1 hour
    try? BGTaskScheduler.shared.submit(request)
}
```

---

## 12. Security Architecture

### 12.1 Credential Storage

All sensitive credentials use the iOS Keychain:

```swift
actor KeychainService {
    func store(key: String, data: Data, accessibility: CFString = kSecAttrAccessibleWhenUnlockedThisDeviceOnly) throws { ... }
    func retrieve(key: String) throws -> Data? { ... }
    func delete(key: String) throws { ... }
}
```

Keychain items:
- `hermes.claude-api-key` — Claude API key
- No other secrets in V1 (other APIs are free/unauthenticated or use bundled keys)

### 12.2 Data Protection

| Data Type | Protection Level | Storage |
|-----------|-----------------|---------|
| API keys | Keychain (encrypted, device-locked) | Keychain |
| User profile | SwiftData (file-level encryption via Data Protection) | SwiftData |
| Cached content | SwiftData (file-level encryption via Data Protection) | SwiftData |
| Temporary files | NSTemporaryDirectory (auto-cleaned) | FileManager |

### 12.3 Network Security

- All network requests use HTTPS (TLS 1.2+)
- Certificate pinning considered but deferred (API providers use well-known CAs)
- No custom trust evaluation for V1

### 12.4 Privacy by Design

- No analytics SDK (no third-party data collection)
- No user identifiers transmitted to external services
- Claude API prompts include persona context but never PII
- All interaction logging is on-device only

---

## 13. Error Handling Architecture

### 13.1 Error Type Hierarchy

```swift
enum HermesError: Error {
    // Network errors
    case networkUnavailable
    case requestTimeout(service: String)
    case rateLimited(service: String, retryAfter: TimeInterval?)
    case httpError(statusCode: Int, service: String)

    // API-specific errors
    case apiKeyInvalid
    case apiKeyMissing
    case apiResponseMalformed(service: String)

    // AI errors
    case enrichmentFailed(reason: String)
    case curationFailed(reason: String)
    case reportGenerationFailed(reason: String)
    case explainerFailed(reason: String)

    // Data errors
    case persistenceFailed(underlying: Error)
    case migrationFailed(underlying: Error)
    case cacheFull

    // Content errors
    case contentNotFound(id: UUID)
    case feedParseError(feedID: String)
    case sourceUnavailable(source: String)
}
```

### 13.2 Error Recovery Strategy

| Error Type | Recovery | User Impact |
|-----------|----------|-------------|
| Network unavailable | Switch to cached data | "Offline" indicator, cached content |
| Rate limited | Queue and retry after delay | Brief delay, transparent to user |
| API key invalid | Prompt to update in Settings | Settings redirect with guidance |
| Enrichment failed | Display raw content | Content visible without enrichment |
| Source unavailable | Skip source, use others | Slightly less content, no user notification |
| Cache full | Trigger LRU eviction | Transparent, older content removed |

### 13.3 User-Facing Error Framework

Every user-visible error provides four components:

```swift
struct UserFacingError {
    let title: String          // Brief, scannable headline
    let explanation: String    // What happened, plain language
    let suggestion: String     // What the user can do
    let isRecoverable: Bool    // Whether retry is meaningful
    let recoveryAction: (() async -> Void)?
}
```

---

## 14. Performance Architecture

### 14.1 Launch Optimization

Target: Cold launch to interactive Home view in under 2 seconds.

Strategy:
- Minimal work in app initialization
- Cached morning briefing displayed immediately
- Content loading is asynchronous — skeleton UI shows instantly
- Heavy initialization (background tasks, notification scheduling) deferred to after first frame

### 14.2 Scroll Performance

Target: 60fps sustained scrolling in all views.

Strategy:
- Content cards use fixed-height estimates for smooth scrolling
- Images loaded lazily with `AsyncImage` and in-memory cache
- Enrichment data loaded on-demand, not pre-fetched for entire list
- Large lists use `LazyVStack` with item reuse

### 14.3 Memory Management

- Images sized appropriately for display (thumbnails for lists, full-size only in detail)
- Enrichment data released when content items scroll far off-screen
- Background task memory monitored with `ProcessInfo.processInfo.physicalMemory`
- Cache eviction triggered when approaching memory warnings

### 14.4 Main Thread Protection

All heavy operations are dispatched off the main thread:

```swift
// Service layer operations run on background
actor ContentService {
    func fetchAndProcess() async throws -> [ContentItem] {
        // All network I/O, parsing, scoring runs here (off main thread)
    }
}

// ViewModel updates UI state on MainActor
@Observable @MainActor
final class NewsViewModel {
    func loadContent() async {
        isLoading = true
        do {
            let items = try await contentService.fetchAndProcess()
            self.contentItems = items  // UI update on main thread
        } catch {
            self.error = HermesError(error)
        }
        isLoading = false
    }
}
```

---

## 15. Concurrency Architecture

### 15.1 Actor Model

```
MainActor
├── All ViewModels (UI state updates)
├── AppState
└── ConnectivityMonitor

Background Actors
├── ContentService (content fetching, processing)
├── AIService (Claude API calls, response processing)
├── CacheService (cache management, eviction)
├── NetworkClient (network request execution)
├── MarketService (financial data processing)
└── KeychainService (credential management)
```

### 15.2 Task Groups

Content refresh uses structured concurrency:

```swift
func refreshAllContent() async throws {
    try await withThrowingTaskGroup(of: Void.self) { group in
        group.addTask { try await self.refreshNews() }
        group.addTask { try await self.refreshMarkets() }
        group.addTask { try await self.refreshTrends() }
        group.addTask { try await self.refreshResearch() }

        // Collect results — partial success is acceptable
        for try await _ in group { }
    }
}
```

### 15.3 Cancellation

All async operations support cancellation:
- Report generation can be cancelled mid-stream
- Content refresh cancels if the app enters background during a refresh
- Network requests respect `Task.isCancelled`
- UI-initiated operations create cancellable Tasks

---

## 16. File & Project Structure

```
Hermes/
├── App/
│   ├── HermesApp.swift                  # App entry point
│   ├── AppState.swift                   # Global app state
│   └── AppDelegate.swift                # Lifecycle hooks (if needed)
│
├── Core/
│   ├── Models/
│   │   ├── ContentItem.swift            # Core content model
│   │   ├── EnrichmentData.swift         # AI enrichment model
│   │   ├── UserProfile.swift            # User personalization model
│   │   ├── Collection.swift             # Saved collections model
│   │   ├── MarketData.swift             # Financial data model
│   │   ├── MorningBriefing.swift        # Briefing model
│   │   ├── Report.swift                 # Generated report model
│   │   └── LearnMoreTerm.swift          # Intelligence loop model
│   │
│   ├── Services/
│   │   ├── ContentService.swift         # Content ingestion & curation
│   │   ├── AIService.swift              # Claude API integration
│   │   ├── PersonalizationService.swift # Profile & preference management
│   │   ├── MarketService.swift          # Financial data service
│   │   ├── CacheService.swift           # Cache management
│   │   ├── NotificationService.swift    # Notification scheduling
│   │   └── ConnectivityMonitor.swift    # Network state monitoring
│   │
│   ├── Networking/
│   │   ├── NetworkClient.swift          # Centralized network layer
│   │   ├── Endpoint.swift               # Endpoint abstraction
│   │   ├── RateLimiter.swift            # Per-provider rate limiting
│   │   ├── RetryPolicy.swift            # Retry with backoff
│   │   └── Providers/
│   │       ├── ClaudeAPIClient.swift    # Anthropic Claude API
│   │       ├── NewsAPIClient.swift      # NewsAPI provider
│   │       ├── ArxivAPIClient.swift     # arXiv API provider
│   │       ├── AlphaVantageClient.swift # Alpha Vantage provider
│   │       ├── FinnhubClient.swift      # Finnhub provider
│   │       ├── RSSFeedClient.swift      # RSS feed parser
│   │       ├── ProductHuntClient.swift  # Product Hunt API
│   │       └── YouTubeClient.swift      # YouTube Data API
│   │
│   ├── AI/
│   │   ├── PromptLibrary.swift          # Version-controlled prompts
│   │   ├── PromptBuilder.swift          # Dynamic prompt construction
│   │   ├── AIResponseValidator.swift    # Response validation
│   │   └── TokenBudget.swift            # Token usage management
│   │
│   ├── Security/
│   │   └── KeychainService.swift        # Secure credential storage
│   │
│   ├── Utilities/
│   │   ├── DateFormatters.swift         # Centralized date formatting
│   │   ├── NumberFormatters.swift       # Financial number formatting
│   │   └── Extensions/                  # Swift extensions
│   │
│   └── Errors/
│       ├── HermesError.swift            # Error type hierarchy
│       └── UserFacingError.swift        # User-visible error mapping
│
├── Features/
│   ├── Onboarding/
│   │   ├── Views/
│   │   │   ├── OnboardingContainerView.swift
│   │   │   ├── IndustrySelectionView.swift
│   │   │   └── InterestSelectionView.swift
│   │   └── ViewModels/
│   │       └── OnboardingViewModel.swift
│   │
│   ├── Home/
│   │   ├── Views/
│   │   │   ├── HomeView.swift
│   │   │   ├── MorningBriefingBanner.swift
│   │   │   ├── FeaturedIntelligenceCard.swift
│   │   │   ├── TopReadsSection.swift
│   │   │   ├── MarketSnapshotSection.swift
│   │   │   └── TrendSpotlightSection.swift
│   │   └── ViewModels/
│   │       └── HomeViewModel.swift
│   │
│   ├── News/
│   │   ├── Views/ ...
│   │   └── ViewModels/ ...
│   │
│   ├── Reports/
│   │   ├── Views/ ...
│   │   └── ViewModels/ ...
│   │
│   ├── Markets/
│   │   ├── Views/ ...
│   │   └── ViewModels/ ...
│   │
│   ├── Trends/
│   │   ├── Views/ ...
│   │   └── ViewModels/ ...
│   │
│   └── Settings/
│       ├── Views/ ...
│       └── ViewModels/ ...
│
├── Shared/
│   └── Components/
│       ├── ContentCardView.swift        # Reusable content card
│       ├── EnrichmentView.swift         # Enrichment display
│       ├── SourceBadgeView.swift        # Source credibility badge
│       ├── LearnMoreView.swift          # Intelligence loop card
│       ├── DepthControlView.swift       # Depth toggle
│       ├── MarketIndicatorView.swift    # Price + direction indicator
│       ├── LoadingStateView.swift       # Skeleton / loading
│       ├── EmptyStateView.swift         # Empty state treatment
│       ├── ErrorStateView.swift         # Error state treatment
│       └── OfflineIndicatorView.swift   # Offline status
│
├── Resources/
│   ├── Assets.xcassets                  # Images, colors, app icon
│   ├── DesignConstants.swift            # Spacing, typography, colors
│   ├── Localizable.strings              # String externalization
│   └── DefaultTaxonomy.json             # Bundled fallback taxonomy
│
├── Configuration/
│   ├── FeedRegistry.json                # RSS feed configuration
│   └── IndustryPresets.json             # Onboarding presets per industry
│
└── Tests/
    ├── UnitTests/
    │   ├── Services/
    │   ├── ViewModels/
    │   ├── Networking/
    │   └── AI/
    └── UITests/
        ├── OnboardingTests.swift
        ├── NavigationTests.swift
        └── ContentFlowTests.swift
```

---

## 17. Architecture Decision Records

### ADR-001: SwiftUI as Primary UI Framework

**Status:** Accepted
**Context:** Hermes needs a modern, declarative UI framework for iOS that supports our design ambitions.
**Decision:** SwiftUI exclusively, with AppKit/UIKit bridging only where SwiftUI is insufficient.
**Consequences:** Requires iOS 17+. Enables declarative UI, previews, and alignment with Apple's direction. Some complex text handling or animations may need UIKit bridging.
**Alternatives:** UIKit (more mature but verbose, not Apple's future direction), React Native (cross-platform but sacrifices native quality).

### ADR-002: SwiftData for Persistence

**Status:** Accepted
**Context:** Hermes needs local persistence for content, enrichment, user profile, and collections.
**Decision:** SwiftData as the sole persistence layer.
**Consequences:** Native Swift integration, @Model macro simplicity, built-in iCloud sync potential for V2. Less community knowledge than Core Data. Requires iOS 17+.
**Alternatives:** Core Data (mature but verbose), SQLite directly (more control but far more code), Realm (third-party dependency).

### ADR-003: Zero Third-Party Dependencies for V1

**Status:** Accepted
**Context:** Dependency management adds complexity, risk, and maintenance burden.
**Decision:** V1 ships with zero third-party dependencies. Apple frameworks cover all needs.
**Consequences:** Maximum stability and security. No dependency update management. May require slightly more code for functionality that libraries would provide (e.g., sophisticated networking). Forces deep understanding of Apple APIs.
**Alternatives:** Alamofire for networking, SDWebImage for images, Realm for persistence. All add dependency risk without essential capabilities unavailable in system frameworks.

### ADR-004: Anthropic Claude API as Exclusive AI Provider

**Status:** Accepted
**Context:** Hermes needs an AI intelligence provider for curation, enrichment, and generation.
**Decision:** Claude API exclusively — no multi-provider strategy for V1.
**Consequences:** Simpler architecture, consistent output quality, single API to manage. Risk: dependency on a single provider. Mitigation: graceful degradation, caching, offline mode. The provider abstraction protocol enables future multi-provider support.
**Alternatives:** Multi-provider (OpenAI + Claude) adds complexity for uncertain benefit. On-device (Core ML/MLX) insufficient for the reasoning depth required.

### ADR-005: Actor-Based Concurrency Model

**Status:** Accepted
**Context:** Hermes has significant shared mutable state (cached content, user profile, network state) that must be thread-safe.
**Decision:** Swift actors for all services that manage shared state. @MainActor for all ViewModels and UI state.
**Consequences:** Compile-time thread safety guarantees. Natural fit with Swift 6 strict concurrency. All service calls are async. Some overhead from actor hop isolation.
**Alternatives:** DispatchQueue-based synchronization (error-prone), Combine (reactive but being superseded by async/await).

### ADR-006: User-Provided API Key Model

**Status:** Accepted
**Context:** Hermes uses the Claude API which requires authentication. The business model must decide who pays.
**Decision:** Users provide their own Claude API key. Hermes does not proxy API calls through its own infrastructure.
**Consequences:** No server infrastructure needed. Users have full visibility into their API usage. Onboarding friction (users must obtain a key). Hermes has no recurring infrastructure cost beyond app development.
**Alternatives:** Hermes-provisioned key with subscription (requires server infrastructure, payment processing, user management — significant V1 scope increase). Explore for V2.

---

*This Technical Architecture Document provides the structural blueprint for implementing Hermes. Every component, pattern, and decision documented here supports the vision of an elegant, performant, privacy-respecting executive intelligence application.*

*Document Version: 1.0*
*Date: February 2026*
*Status: Draft — Derived from Foundation Vision v1.0*
