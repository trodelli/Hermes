# Hermes — Implementation Guide & Development Roadmap

**Document Type:** Implementation Blueprint & Phased Development Plan
**Version:** 1.0
**Date:** February 2026
**Status:** Draft — Derived from Foundation Vision v1.0
**Parent Document:** HERMES_FOUNDATION_VISION.md
**Related Documents:** All documents in the Hermes Documentation Suite
**Classification:** Implementation Reference — The actionable blueprint for building Hermes

---

> *"A journey of a thousand miles begins with a single, well-architected step."*

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Implementation Philosophy](#2-implementation-philosophy)
3. [Project Structure & File Organization](#3-project-structure--file-organization)
4. [Technology Stack Summary](#4-technology-stack-summary)
5. [Build Phasing Strategy](#5-build-phasing-strategy)
6. [Phase 1: Foundation — Project Setup & Core Architecture](#6-phase-1-foundation)
7. [Phase 2: Onboarding & Personalization](#7-phase-2-onboarding--personalization)
8. [Phase 3: Data Layer — Models, Persistence, Networking](#8-phase-3-data-layer)
9. [Phase 4: AI Intelligence Layer](#9-phase-4-ai-intelligence-layer)
10. [Phase 5: Content Pipeline — Ingestion, Curation, Enrichment](#10-phase-5-content-pipeline)
11. [Phase 6: Home View](#11-phase-6-home-view)
12. [Phase 7: News View](#12-phase-7-news-view)
13. [Phase 8: Markets View](#13-phase-8-markets-view)
14. [Phase 9: Reports View](#14-phase-9-reports-view)
15. [Phase 10: Trends View](#15-phase-10-trends-view)
16. [Phase 11: V1 Core Integration & Testing](#16-phase-11-v1-core-integration)
17. [Phase 12: V1 Complete — Signature Features](#17-phase-12-v1-complete-signature)
18. [Phase 13: V1 Complete — Apple Integrations & Polish](#18-phase-13-v1-complete-polish)

19. [Phase 14: Quality Assurance & Release Preparation](#19-phase-14-qa--release)

20. [Dependency Map](#20-dependency-map)
21. [Risk Register & Mitigations](#21-risk-register)
22. [Verification Checkpoints](#22-verification-checkpoints)
23. [Key Implementation Patterns](#23-key-implementation-patterns)
24. [Development Environment Setup](#24-development-environment-setup)
25. [Appendix A: Complete File Inventory](#appendix-a-file-inventory)
26. [Appendix B: Segment Checklist Template](#appendix-b-segment-checklist)
27. [Appendix C: Session Handoff Template](#appendix-c-session-handoff)

---

## 1. Purpose & Scope

### 1.1 Document Purpose

This document translates the complete Hermes documentation suite — Foundation Vision, PRD, Technical Architecture, Content Strategy, API Integration Specification, Data & AI Pipeline Architecture, Onboarding & Personalization Specification, and UI/UX Design Specification — into an actionable, phased implementation plan.

It answers: **"In what order do we build Hermes, what does each phase produce, and how do we verify progress?"**

### 1.2 Document Audience

This document is the primary operational guide for development sessions. It defines the build sequence, segment breakdowns, and verification criteria that ensure each development session is productive, focused, and correctly ordered.

### 1.3 How to Use This Document

1. **At session start:** Identify the current phase and segment from the progress tracker
2. **During implementation:** Follow the segment specification for files, patterns, and criteria
3. **At segment completion:** Run through the verification checklist
4. **At phase completion:** Confirm all phase verification criteria are met
5. **At session end:** Complete the session handoff template (Appendix C)

---

## 2. Implementation Philosophy

### 2.1 Guiding Principles

**Build vertically, not horizontally.** Each phase produces a working, testable slice of functionality. We don't build all models, then all views, then all services. We build feature-complete vertical slices.

**Foundation first.** The first phases establish the architectural patterns that every subsequent phase builds upon. Getting the foundation right prevents cascading rework.

**Test at every gate.** Each phase ends with verification. Each segment ends with confirmation. Bugs caught early cost a fraction of bugs found late.

**Never leave the codebase broken.** Every session ends with a buildable, consistent codebase. Incomplete work is isolated on branches or clearly documented.

**Quality is not optional.** Code quality, documentation, error handling, and accessibility are included in every phase — not deferred to "later."

### 2.2 Build Sequence Rationale

The 14-phase sequence follows a dependency chain:

```
Foundation → Data Models → Networking → AI Service →
Content Pipeline → Views (Home → News → Markets → Reports → Trends) →
Integration Testing → Signature Features → Polish → Release
```

Each phase builds on the outputs of previous phases. Skipping phases or building out of order creates technical debt and rework risk.

### 2.3 V1 Core vs. V1 Complete

| | V1 Core (Phases 1-11) | V1 Complete (Phases 12-14) |
|---|---|---|
| **Goal** | Functional, valuable app | Polished, exceptional app |
| **Views** | All 5 views operational | All 5 views refined |
| **AI** | Full enrichment pipeline | + Learn More loop, depth controls |
| **Features** | Core features working | + Voice, Collections, Widgets |
| **APIs** | Essential APIs integrated | + YouTube, Product Hunt, Apple services |
| **Quality** | Reliable, tested | + Premium animation, haptics, accessibility |

V1 Core is independently shippable — if development paused after Phase 11, users would receive genuine value.

---

## 3. Project Structure & File Organization

### 3.1 Xcode Project Structure

```
Hermes/
├── Hermes.xcodeproj
├── Hermes/
│   ├── App/
│   │   ├── HermesApp.swift                    // App entry point
│   │   ├── AppState.swift                     // Global app state
│   │   └── AppDelegate.swift                  // Lifecycle (if needed)
│   │
│   ├── Core/
│   │   ├── Models/
│   │   │   ├── Domain/
│   │   │   │   ├── ContentItem.swift          // Primary content model
│   │   │   │   ├── EnrichmentData.swift       // AI enrichment model
│   │   │   │   ├── UserPersona.swift          // Persona model
│   │   │   │   ├── MarketData.swift           // Market/stock model
│   │   │   │   ├── WatchListItem.swift        // Watch list entry
│   │   │   │   ├── Collection.swift           // Saved collections
│   │   │   │   ├── InteractionSignal.swift    // Behavioral signals
│   │   │   │   └── TopicAffinity.swift        // Learned affinities
│   │   │   ├── API/
│   │   │   │   ├── NewsAPIResponse.swift      // NewsAPI response models
│   │   │   │   ├── ArxivResponse.swift        // arXiv response models
│   │   │   │   ├── AlphaVantageResponse.swift // Alpha Vantage models
│   │   │   │   ├── FinnhubResponse.swift      // Finnhub models
│   │   │   │   └── ClaudeResponse.swift       // Claude API models
│   │   │   └── Taxonomy/
│   │   │       ├── IndustryTaxonomy.swift      // Taxonomy structure
│   │   │       └── IndustryPresets.swift       // Per-industry defaults
│   │   │
│   │   ├── Services/
│   │   │   ├── AI/
│   │   │   │   ├── AIServiceProtocol.swift    // AI service interface
│   │   │   │   ├── ClaudeService.swift        // Claude API client
│   │   │   │   ├── PromptManager.swift        // Prompt template system
│   │   │   │   └── PromptTemplates/
│   │   │   │       ├── SummaryPrompt.swift
│   │   │   │       ├── BriefingPrompt.swift
│   │   │   │       ├── ReportPrompt.swift
│   │   │   │       ├── ExplainerPrompt.swift
│   │   │   │       └── CurationPrompt.swift
│   │   │   ├── Content/
│   │   │   │   ├── ContentService.swift       // Unified content interface
│   │   │   │   ├── ContentPipeline.swift      // Ingestion → Curation → Storage
│   │   │   │   ├── ContentRanker.swift        // Persona-based ranking
│   │   │   │   └── ContentEnricher.swift      // On-demand enrichment
│   │   │   ├── Data/
│   │   │   │   ├── NewsAPIClient.swift        // NewsAPI integration
│   │   │   │   ├── ArxivClient.swift          // arXiv integration
│   │   │   │   ├── AlphaVantageClient.swift   // Alpha Vantage integration
│   │   │   │   ├── FinnhubClient.swift        // Finnhub integration
│   │   │   │   ├── RSSFeedClient.swift        // RSS feed parser
│   │   │   │   └── MockDataProvider.swift     // Development mock data
│   │   │   ├── Networking/
│   │   │   │   ├── NetworkClient.swift        // Core networking actor
│   │   │   │   ├── Endpoint.swift             // Endpoint abstraction
│   │   │   │   ├── RateLimiter.swift          // Rate limiting
│   │   │   │   └── NetworkMonitor.swift       // Connectivity monitoring
│   │   │   ├── Persistence/
│   │   │   │   ├── PersistenceController.swift // SwiftData configuration
│   │   │   │   └── CacheManager.swift         // Cache management
│   │   │   ├── Personalization/
│   │   │   │   ├── PersonalizationEngine.swift // Affinity computation
│   │   │   │   ├── SignalCollector.swift       // Interaction tracking
│   │   │   │   └── TaxonomyService.swift      // Taxonomy management
│   │   │   └── Security/
│   │   │       └── KeychainService.swift      // Keychain operations
│   │   │
│   │   ├── Utilities/
│   │   │   ├── Extensions/
│   │   │   │   ├── Date+Extensions.swift
│   │   │   │   ├── String+Extensions.swift
│   │   │   │   └── View+Extensions.swift
│   │   │   ├── Constants/
│   │   │   │   ├── DesignConstants.swift       // Design system tokens
│   │   │   │   └── AppConstants.swift          // App-wide constants
│   │   │   └── Helpers/
│   │   │       ├── ReadingTimeCalculator.swift
│   │   │       └── NumberFormatter+Hermes.swift
│   │   │
│   │   └── Errors/
│   │       ├── HermesError.swift              // Error hierarchy
│   │       └── UserFacingError.swift          // User-facing error mapping
│   │
│   ├── Features/
│   │   ├── Onboarding/
│   │   │   ├── Views/
│   │   │   │   ├── OnboardingContainerView.swift
│   │   │   │   ├── WelcomeView.swift
│   │   │   │   ├── YourWorldView.swift
│   │   │   │   ├── RefineView.swift
│   │   │   │   ├── YourHorizonsView.swift
│   │   │   │   ├── APIKeyView.swift
│   │   │   │   └── ConfirmationView.swift
│   │   │   ├── ViewModels/
│   │   │   │   └── OnboardingViewModel.swift
│   │   │   └── Components/
│   │   │       ├── IndustryCard.swift
│   │   │       ├── SubSectorChip.swift
│   │   │       └── APIKeyField.swift
│   │   │
│   │   ├── Home/
│   │   │   ├── Views/
│   │   │   │   ├── HomeView.swift
│   │   │   │   ├── MorningBriefingBanner.swift
│   │   │   │   ├── FeaturedIntelligenceCard.swift
│   │   │   │   ├── TopReadsSection.swift
│   │   │   │   ├── MarketSnapshotSection.swift
│   │   │   │   ├── TrendSpotlightSection.swift
│   │   │   │   └── OnThisDaySection.swift
│   │   │   ├── ViewModels/
│   │   │   │   └── HomeViewModel.swift
│   │   │   └── Components/
│   │   │       └── DepthControlToggle.swift
│   │   │
│   │   ├── News/
│   │   │   ├── Views/
│   │   │   │   ├── NewsView.swift
│   │   │   │   ├── NewsFeedView.swift
│   │   │   │   ├── ContentCardView.swift
│   │   │   │   ├── ExpandedContentView.swift
│   │   │   │   └── DateHeaderView.swift
│   │   │   ├── ViewModels/
│   │   │   │   └── NewsViewModel.swift
│   │   │   └── Components/
│   │   │       ├── SourceBadge.swift
│   │   │       ├── ReadingTimeLabel.swift
│   │   │       └── CategorySegmentControl.swift
│   │   │
│   │   ├── Reports/
│   │   │   ├── Views/
│   │   │   │   ├── ReportsView.swift
│   │   │   │   ├── ReportGenerationView.swift
│   │   │   │   ├── ReportScopePreview.swift
│   │   │   │   ├── ReportResultView.swift
│   │   │   │   └── ReportHistoryView.swift
│   │   │   ├── ViewModels/
│   │   │   │   └── ReportsViewModel.swift
│   │   │   └── Components/
│   │   │       ├── TopicSuggestionChip.swift
│   │   │       └── StreamingTextView.swift
│   │   │
│   │   ├── Markets/
│   │   │   ├── Views/
│   │   │   │   ├── MarketsView.swift
│   │   │   │   ├── MarketDataView.swift
│   │   │   │   ├── MADealsView.swift
│   │   │   │   ├── CompanyProfileView.swift
│   │   │   │   └── DealDetailView.swift
│   │   │   ├── ViewModels/
│   │   │   │   └── MarketsViewModel.swift
│   │   │   └── Components/
│   │   │       ├── MarketDataCell.swift
│   │   │       ├── WatchListSection.swift
│   │   │       └── PriceChangeIndicator.swift
│   │   │
│   │   ├── Trends/
│   │   │   ├── Views/
│   │   │   │   ├── TrendsView.swift
│   │   │   │   ├── TrendsFeedView.swift
│   │   │   │   ├── TrendCardView.swift
│   │   │   │   └── MediaPlayerView.swift
│   │   │   ├── ViewModels/
│   │   │   │   └── TrendsViewModel.swift
│   │   │   └── Components/
│   │   │       └── TrendCategoryBadge.swift
│   │   │
│   │   ├── Settings/
│   │   │   ├── Views/
│   │   │   │   ├── SettingsView.swift
│   │   │   │   ├── ProfileSettingsView.swift
│   │   │   │   ├── NotificationSettingsView.swift
│   │   │   │   ├── APIConfigView.swift
│   │   │   │   └── DataPrivacyView.swift
│   │   │   └── ViewModels/
│   │   │       └── SettingsViewModel.swift
│   │   │
│   │   └── Shared/
│   │       ├── IntelligenceLoopCard.swift     // Learn More component
│   │       ├── ActionChip.swift               // Suggested action chips
│   │       ├── SectionHeader.swift            // Consistent section headers
│   │       ├── EmptyStateView.swift           // Configurable empty states
│   │       ├── ErrorStateView.swift           // Configurable error states
│   │       ├── SkeletonView.swift             // Loading skeleton
│   │       ├── OfflineBanner.swift            // Offline indicator
│   │       └── EnrichmentSection.swift        // AI enrichment display
│   │
│   ├── Resources/
│   │   ├── Assets.xcassets/
│   │   │   ├── AccentColor.colorset/
│   │   │   ├── AppIcon.appiconset/
│   │   │   └── Colors/                        // Custom color assets
│   │   ├── Localizable.strings
│   │   ├── IndustryTaxonomy.json              // Bundled taxonomy
│   │   └── MockData/
│   │       ├── MockNewsResponse.json
│   │       ├── MockMarketData.json
│   │       └── MockEnrichment.json
│   │
│   └── Preview Content/
│       └── Preview Assets.xcassets/
│
├── HermesTests/
│   ├── Core/
│   │   ├── Models/
│   │   │   ├── ContentItemTests.swift
│   │   │   ├── UserPersonaTests.swift
│   │   │   └── EnrichmentDataTests.swift
│   │   ├── Services/
│   │   │   ├── ClaudeServiceTests.swift
│   │   │   ├── ContentPipelineTests.swift
│   │   │   ├── ContentRankerTests.swift
│   │   │   └── PersonalizationEngineTests.swift
│   │   └── Networking/
│   │       ├── NetworkClientTests.swift
│   │       └── RateLimiterTests.swift
│   ├── Features/
│   │   ├── OnboardingViewModelTests.swift
│   │   ├── HomeViewModelTests.swift
│   │   ├── NewsViewModelTests.swift
│   │   ├── MarketsViewModelTests.swift
│   │   └── ReportsViewModelTests.swift
│   └── Utilities/
│       └── ReadingTimeCalculatorTests.swift
│
└── HermesUITests/
    ├── OnboardingUITests.swift
    ├── NavigationUITests.swift
    └── ContentInteractionUITests.swift
```

### 3.2 File Count Summary

| Category | File Count |
|----------|-----------|
| App entry & state | 3 |
| Domain models | 8 |
| API response models | 5 |
| Taxonomy models | 2 |
| Services | 18 |
| Prompt templates | 5 |
| Networking | 4 |
| Utilities & constants | 7 |
| Errors | 2 |
| Feature views | 35 |
| Feature view models | 7 |
| Feature components | 15 |
| Shared components | 8 |
| Resources | 5+ |
| Unit tests | 12 |
| UI tests | 3 |
| **Total** | **~140 files** |

---

## 4. Technology Stack Summary

| Layer | Technology | Version | Purpose |
|-------|-----------|---------|---------|
| Language | Swift | 6.0 | Application language |
| UI Framework | SwiftUI | iOS 17+ | Declarative UI |
| Persistence | SwiftData | iOS 17+ | On-device data storage |
| Networking | URLSession | Foundation | HTTP requests |
| Concurrency | Swift Concurrency | Swift 6 | async/await, actors |
| Security | Keychain Services | Security framework | Credential storage |
| Speech | AVSpeechSynthesizer | AVFoundation | Voice briefing |
| Background | BGTaskScheduler | BackgroundTasks | Background refresh |
| Logging | os.log | Unified Logging | Structured logging |
| Testing | Swift Testing + XCTest | Latest | Unit and UI tests |
| **Third-party** | **None** | — | Zero external dependencies |

---

## 5. Build Phasing Strategy

### 5.1 Phase Overview

```
┌────────────────────────────────────────────────────────────────┐
│                    HERMES BUILD SEQUENCE                        │
├────────────────────────────────────────────────────────────────┤
│                                                                │
│  V1 CORE ──────────────────────────────────────────────────    │
│                                                                │
│  Phase 1:  Foundation & Architecture       [~3 sessions]       │
│  Phase 2:  Onboarding & Personalization    [~3 sessions]       │
│  Phase 3:  Data Layer                      [~3 sessions]       │
│  Phase 4:  AI Intelligence Layer           [~3 sessions]       │
│  Phase 5:  Content Pipeline                [~3 sessions]       │
│  Phase 6:  Home View                       [~2 sessions]       │
│  Phase 7:  News View                       [~3 sessions]       │
│  Phase 8:  Markets View                    [~3 sessions]       │
│  Phase 9:  Reports View                    [~3 sessions]       │
│  Phase 10: Trends View                     [~2 sessions]       │
│  Phase 11: V1 Core Integration & Testing   [~3 sessions]       │
│                                                                │
│  ── V1 Core Milestone ─────────────────────────────────────    │
│                                                                │
│  V1 COMPLETE ──────────────────────────────────────────────    │
│                                                                │
│  Phase 12: Signature Features              [~4 sessions]       │
│  Phase 13: Apple Integrations & Polish     [~3 sessions]       │
│  Phase 14: QA & Release Preparation        [~3 sessions]       │
│                                                                │
│  ── V1 Complete Milestone ──────────────────────────────────   │
│                                                                │
│  Estimated Total: ~41 development sessions                     │
│                                                                │
└────────────────────────────────────────────────────────────────┘
```

### 5.2 Session Definition

A "session" represents a focused development interaction — typically producing 3-8 source files with full implementation, documentation, and verification. Session length varies but each produces a measurable, verifiable increment.

---

## 6. Phase 1: Foundation — Project Setup & Core Architecture

### 6.1 Phase Objective

Establish the Xcode project, core architecture patterns, design system foundation, and the patterns that every subsequent phase builds upon.

### 6.2 Segments

**Segment 1.1: Project Creation & Configuration**
- Create Xcode project with SwiftUI lifecycle
- Configure deployment target (iOS 17.0)
- Set up project structure (all directories)
- Configure Swift 6 strict concurrency
- Set up SwiftData model container
- Create Info.plist with required entries

**Files:** `HermesApp.swift`, `AppState.swift`, project configuration

**Segment 1.2: Design System Foundation**
- Implement `DesignConstants.swift` with all tokens
- Create color assets in Asset Catalog
- Implement `AppConstants.swift`
- Create basic view extensions

**Files:** `DesignConstants.swift`, `AppConstants.swift`, `View+Extensions.swift`, color assets

**Segment 1.3: Error Handling & Logging Foundation**
- Implement `HermesError.swift` error hierarchy
- Implement `UserFacingError.swift` mapping
- Set up Logger categories
- Create Keychain service foundation

**Files:** `HermesError.swift`, `UserFacingError.swift`, `KeychainService.swift`

### 6.3 Phase 1 Verification

- [ ] Project builds without errors or warnings
- [ ] All directory structure created
- [ ] Design constants accessible from any view
- [ ] Color assets display correctly in light and dark mode
- [ ] Error types compile and provide meaningful descriptions
- [ ] Keychain service can store and retrieve test values
- [ ] Logger outputs structured messages to console

---

## 7. Phase 2: Onboarding & Personalization

### 7.1 Phase Objective

Build the complete onboarding experience and persona model — the seed that shapes every subsequent feature.

### 7.2 Segments

**Segment 2.1: Taxonomy & Persona Models**
- Implement `IndustryTaxonomy.swift` with all structures
- Implement `IndustryPresets.swift` for all 15 industries
- Implement `UserPersona.swift` SwiftData model
- Create `IndustryTaxonomy.json` bundled resource
- Implement `TaxonomyService.swift`

**Segment 2.2: Onboarding Views**
- Implement `OnboardingContainerView.swift` with step navigation
- Implement `WelcomeView.swift` with brand animation
- Implement `YourWorldView.swift` with industry grid
- Implement `IndustryCard.swift` component
- Implement `RefineView.swift` with sub-sector toggles

**Segment 2.3: Onboarding Completion & API Key**
- Implement `YourHorizonsView.swift`
- Implement `APIKeyView.swift` with validation
- Implement `ConfirmationView.swift` with launch transition
- Implement `OnboardingViewModel.swift` with full state management
- Wire onboarding completion to persona creation and preset application

### 7.3 Phase 2 Verification

- [ ] Complete onboarding flow navigable from Welcome to Confirmation
- [ ] All 15 industries display correctly with icons
- [ ] Sub-sector refinement works for each industry
- [ ] Secondary interests and cross-sector tags selectable
- [ ] API key validates against Claude API
- [ ] Persona saved to SwiftData on completion
- [ ] Industry presets applied correctly
- [ ] Onboarding state persists across app kills
- [ ] VoiceOver navigable through entire flow
- [ ] Dynamic Type scales all text appropriately

---

## 8. Phase 3: Data Layer — Models, Persistence, Networking

### 8.1 Phase Objective

Establish the data models, networking infrastructure, and persistence layer that all content flows through.

### 8.2 Segments

**Segment 3.1: Domain Models**
- Implement `ContentItem.swift` SwiftData model
- Implement `EnrichmentData.swift` model
- Implement `MarketData.swift` model
- Implement `WatchListItem.swift` model
- Implement `Collection.swift` model
- Implement `InteractionSignal.swift` model
- Implement `TopicAffinity.swift` model

**Segment 3.2: Networking Layer**
- Implement `NetworkClient.swift` actor
- Implement `Endpoint.swift` abstraction
- Implement `RateLimiter.swift` with per-provider limits
- Implement `NetworkMonitor.swift` for connectivity
- Write unit tests for networking layer

**Segment 3.3: Persistence & Caching**
- Implement `PersistenceController.swift` with SwiftData configuration
- Implement `CacheManager.swift` with multi-layer caching
- Configure model container with all entity types
- Implement cache eviction policies

### 8.3 Phase 3 Verification

- [ ] All domain models compile with correct relationships
- [ ] SwiftData container initializes with all model types
- [ ] NetworkClient successfully makes HTTP requests
- [ ] Rate limiter correctly throttles requests per provider
- [ ] Network monitor detects connectivity changes
- [ ] Cache stores and retrieves content correctly
- [ ] Cache eviction runs without data loss for active content
- [ ] Unit tests pass for networking and caching

---

## 9. Phase 4: AI Intelligence Layer

### 9.1 Phase Objective

Build the Claude API integration — the intelligence engine that powers all AI functions in Hermes.

### 9.2 Segments

**Segment 4.1: Claude Service Foundation**
- Implement `AIServiceProtocol.swift` interface
- Implement `ClaudeService.swift` with streaming support
- Implement `ClaudeResponse.swift` response models
- Implement request construction with system prompts
- Implement error handling for Claude-specific errors

**Segment 4.2: Prompt Engineering System**
- Implement `PromptManager.swift` template system
- Implement `SummaryPrompt.swift`
- Implement `BriefingPrompt.swift`
- Implement `ReportPrompt.swift`
- Implement `CurationPrompt.swift`
- Implement persona context injection in all prompts

**Segment 4.3: Response Validation & Quality**
- Implement structured output parsing (JSON mode)
- Implement response validation rules
- Implement fallback behavior for malformed responses
- Implement token usage tracking
- Write unit tests for prompt construction and response parsing

### 9.3 Phase 4 Verification

- [ ] Claude API call succeeds with valid API key
- [ ] Streaming responses render incrementally
- [ ] Structured output parses correctly into models
- [ ] Persona context appears correctly in prompts
- [ ] Depth preference adjusts prompt parameters
- [ ] Error handling captures and maps all Claude error types
- [ ] Token usage tracked per operation type
- [ ] Fallback behavior activates for malformed responses
- [ ] Unit tests pass for all prompt templates

---

## 10. Phase 5: Content Pipeline — Ingestion, Curation, Enrichment

### 10.1 Phase Objective

Build the complete content pipeline that transforms raw API data into curated, ranked, enrichable content items.

### 10.2 Segments

**Segment 5.1: API Clients**
- Implement `NewsAPIClient.swift`
- Implement `ArxivClient.swift`
- Implement `AlphaVantageClient.swift`
- Implement `FinnhubClient.swift`
- Implement `RSSFeedClient.swift`
- Implement `MockDataProvider.swift` for development

**Segment 5.2: Content Pipeline**
- Implement `ContentService.swift` unified interface
- Implement `ContentPipeline.swift` (ingest → normalize → store)
- Implement `ContentRanker.swift` with persona-based relevance scoring
- Implement diversity preservation logic

**Segment 5.3: Enrichment Engine**
- Implement `ContentEnricher.swift` for on-demand enrichment
- Implement enrichment caching
- Implement depth-responsive enrichment levels
- Wire enrichment to Claude service with persona context

### 10.3 Phase 5 Verification

- [ ] NewsAPI returns and parses content correctly
- [ ] arXiv returns and parses scholarly content
- [ ] Alpha Vantage returns stock/market data
- [ ] Finnhub returns real-time quotes and M&A data
- [ ] RSS feeds parse and normalize correctly
- [ ] Content pipeline normalizes all sources into ContentItem
- [ ] Ranking produces persona-relevant ordering
- [ ] Diversity floor (15%) maintained in rankings
- [ ] Enrichment generates summaries, insights, and takeaways
- [ ] Enrichment caches prevent redundant API calls
- [ ] Mock data provider works for offline development

---

## 11. Phase 6: Home View

### 11.1 Phase Objective

Build the Home view — the executive's daily starting point with morning briefing, featured content, and aggregated sections.

### 11.2 Segments

**Segment 6.1: Home View Structure**
- Implement `HomeView.swift` with scrollable layout
- Implement `HomeViewModel.swift` with data orchestration
- Implement `MorningBriefingBanner.swift` (collapsed and expanded)
- Implement `DepthControlToggle.swift`
- Wire to content pipeline for featured content

**Segment 6.2: Home View Sections**
- Implement `FeaturedIntelligenceCard.swift`
- Implement `TopReadsSection.swift` with horizontal scroll
- Implement `MarketSnapshotSection.swift`
- Implement `TrendSpotlightSection.swift`
- Implement shared `SectionHeader.swift` component
- Implement empty and loading states

### 11.3 Phase 6 Verification

- [ ] Home view displays with all sections
- [ ] Morning briefing expands and collapses with animation
- [ ] Featured intelligence shows highest-ranked content
- [ ] Top Reads scrolls horizontally with correct cards
- [ ] Market snapshot shows watch list data
- [ ] Depth toggle switches and content updates
- [ ] Pull to refresh fetches new content
- [ ] Empty states display for missing sections
- [ ] Loading states show skeleton screens

---

## 12. Phase 7: News View

### 12.1 Phase Objective

Build the News view — the primary intelligence stream with categories, date organization, and full enrichment.

### 12.2 Segments

**Segment 7.1: News Feed Structure**
- Implement `NewsView.swift` with category segments
- Implement `NewsFeedView.swift` with date-organized list
- Implement `DateHeaderView.swift` with sticky behavior
- Implement `NewsViewModel.swift`
- Implement `CategorySegmentControl.swift`

**Segment 7.2: Content Cards & Expansion**
- Implement `ContentCardView.swift` (standard variant)
- Implement `ExpandedContentView.swift` with full enrichment
- Implement `SourceBadge.swift` component
- Implement `ReadingTimeLabel.swift`
- Implement `EnrichmentSection.swift` shared component
- Implement card expansion/collapse animation

**Segment 7.3: Content Interaction**
- Implement save, share, and contextual menu actions
- Implement `SignalCollector.swift` for interaction tracking
- Wire interaction signals to persona model
- Implement search within News view

### 12.3 Phase 7 Verification

- [ ] News feed displays with date-organized content
- [ ] Three categories switch correctly (News, Op-Eds, Scholarly)
- [ ] Content cards display source badge, headline, teaser, metadata
- [ ] Card expansion reveals full enrichment with animation
- [ ] Source provenance displays correctly for all tiers
- [ ] Save and share actions work from cards
- [ ] Interaction signals recorded for views, reads, saves
- [ ] Scroll position preserved when switching categories

---

## 13. Phase 8: Markets View

### 13.1 Phase Objective

Build the Markets view with financial data, company profiles, and M&A deals.

### 13.2 Segments

**Segment 8.1: Markets Data Display**
- Implement `MarketsView.swift` with sub-tabs
- Implement `MarketDataView.swift` (indexes, stocks)
- Implement `MarketDataCell.swift` component
- Implement `WatchListSection.swift`
- Implement `PriceChangeIndicator.swift`
- Implement `MarketsViewModel.swift`

**Segment 8.2: Company Profiles**
- Implement `CompanyProfileView.swift`
- Implement AI-generated company analysis section
- Implement related news for company
- Implement add/remove from watch list

**Segment 8.3: M&A Deals**
- Implement `MADealsView.swift`
- Implement `DealDetailView.swift` with AI analysis
- Implement deal enrichment with persona context

### 13.3 Phase 8 Verification

- [ ] Market indexes display with real-time data
- [ ] Stock prices show with directional indicators (green/red)
- [ ] Watch list displays preset companies per industry
- [ ] Company profile shows price data and AI analysis
- [ ] AI analysis framed for user's industry persona
- [ ] M&A deals display with status and relevance
- [ ] Watch list add/remove functions correctly
- [ ] Tabular numbers align correctly in data display

---

## 14. Phase 9: Reports View

### 14.1 Phase Objective

Build the report generation system with topic entry, streaming generation, and export.

### 14.2 Segments

**Segment 9.1: Reports Main View**
- Implement `ReportsView.swift` with topic field and suggestions
- Implement `TopicSuggestionChip.swift`
- Implement `ReportHistoryView.swift`
- Implement `ReportsViewModel.swift`

**Segment 9.2: Report Generation**
- Implement `ReportGenerationView.swift` with streaming display
- Implement `ReportScopePreview.swift`
- Implement `StreamingTextView.swift` for live text rendering
- Implement generation cancellation

**Segment 9.3: Report Display & Export**
- Implement `ReportResultView.swift` with full report display
- Implement PDF export functionality
- Implement share sheet integration
- Implement report caching for offline access

### 14.3 Phase 9 Verification

- [ ] Topic suggestions appear based on persona
- [ ] Scope preview displays before generation
- [ ] Report generates with streaming text display
- [ ] Generation is cancellable mid-stream
- [ ] Completed report displays with all sections
- [ ] PDF export produces professional document
- [ ] Share sheet works for all sharing methods
- [ ] Report history lists previous reports
- [ ] Reports accessible offline after generation

---

## 15. Phase 10: Trends View

### 15.1 Phase Objective

Build the Trends view — the most visual and dynamic content feed.

### 15.2 Segments

**Segment 10.1: Trends Feed**
- Implement `TrendsView.swift` with masonry layout
- Implement `TrendsFeedView.swift`
- Implement `TrendCardView.swift` (large, medium, compact variants)
- Implement `TrendCategoryBadge.swift`
- Implement `TrendsViewModel.swift`

**Segment 10.2: Trend Content & Interaction**
- Implement trend content detail view
- Implement video/media thumbnail display
- Implement save and share for trends
- Implement interaction signals for trend engagement

### 15.3 Phase 10 Verification

- [ ] Trends feed displays with varied card sizes
- [ ] Image/video thumbnails render correctly
- [ ] Card variants display appropriate content density
- [ ] Content detail navigable from cards
- [ ] Save and share work from trend cards
- [ ] Content ranked by persona relevance
- [ ] Mixed content types (products, research, media) display correctly

---

## 16. Phase 11: V1 Core Integration & Testing

### 16.1 Phase Objective

Integrate all V1 Core features, test cross-view functionality, fix bugs, and verify the complete V1 Core experience.

### 16.2 Segments

**Segment 11.1: Cross-View Integration**
- Verify tab navigation between all 5 views
- Verify content appears consistently across views (same item in Home and News)
- Verify persona context flows through all views
- Verify offline behavior across all views
- Fix any integration issues

**Segment 11.2: Comprehensive Testing**
- Write unit tests for all ViewModels
- Write unit tests for content pipeline
- Write unit tests for personalization engine
- Write UI tests for critical user journeys
- Verify accessibility across all views

**Segment 11.3: Bug Fixing & Stabilization**
- Address all compilation warnings
- Fix identified bugs from testing
- Performance profiling and optimization
- Memory leak detection and resolution
- Final V1 Core build verification

### 16.3 Phase 11 Verification — V1 Core Milestone

- [ ] All 5 tabs navigate correctly
- [ ] Onboarding completes and personalizes all views
- [ ] Morning briefing generates and displays
- [ ] News feed shows curated, date-organized content
- [ ] Content cards expand with AI enrichment
- [ ] Reports generate, stream, and export as PDF
- [ ] Markets show real-time data and company profiles
- [ ] Trends display varied content types
- [ ] Offline mode shows cached content with banner
- [ ] Settings allow preference changes
- [ ] All unit tests pass
- [ ] All UI tests pass
- [ ] No crashes during normal usage
- [ ] Performance meets targets (<2s launch, 60fps scrolling)
- [ ] Memory usage within acceptable bounds

---

## 17. Phase 12: V1 Complete — Signature Features

### 17.1 Phase Objective

Add the features that elevate Hermes from functional to exceptional: Learn More intelligence loop, Contextual Depth Controls, Voice Briefing, and Collections.

### 17.2 Segments

**Segment 12.1: Learn More Intelligence Loop**
- Implement highlighted term detection in enriched content
- Implement `IntelligenceLoopCard.swift` with explainer display
- Implement `ExplainerPrompt.swift` with persona context
- Implement nested intelligence loop (up to 3 levels)
- Implement the "Hermes tap" haptic pattern
- Implement card positioning and dismissal

**Segment 12.2: Contextual Depth Controls**
- Implement depth toggle across all views
- Implement depth-responsive content rendering
- Implement depth-adjusted enrichment levels
- Implement smooth transitions between depth levels

**Segment 12.3: Voice Briefing Mode**
- Implement text-to-speech using AVSpeechSynthesizer
- Implement voice briefing player UI
- Implement playback controls (play, pause, skip, speed)
- Implement background audio support

**Segment 12.4: Collections System**
- Implement `Collection.swift` model with full CRUD
- Implement collections list and detail views
- Implement save-to-collection from any content
- Implement offline access for collected content

### 17.3 Phase 12 Verification

- [ ] Highlighted terms visible in enriched content
- [ ] Tapping highlighted term generates contextual explainer
- [ ] Explainer card positions correctly on screen
- [ ] Nested exploration works up to 3 levels
- [ ] "Hermes tap" haptic is distinctive and consistent
- [ ] Depth toggle changes content across all views
- [ ] Voice briefing plays morning briefing audio
- [ ] Playback controls function correctly
- [ ] Background audio continues when app is backgrounded
- [ ] Collections save and retrieve content correctly
- [ ] Collected items available offline

---

## 18. Phase 13: V1 Complete — Apple Integrations & Polish

### 18.1 Phase Objective

Add Apple ecosystem integrations and premium polish: Widgets, Shortcuts, full notification architecture, animation refinement, and accessibility completion.

### 18.2 Segments

**Segment 13.1: Notification Architecture**
- Implement full 3-touchpoint notification system
- Implement configurable notification tiers
- Implement rich notification content
- Implement notification scheduling

**Segment 13.2: Apple Ecosystem Integrations**
- Implement Widget extensions (Home Screen and Lock Screen)
- Implement Siri Shortcuts actions
- Implement Spotlight indexing for content
- Implement Share Extensions

**Segment 13.3: Premium Polish**
- Refine all animations to specification
- Implement complete haptic vocabulary
- Implement "On This Day in Tech" section
- Reading time estimates on all content
- Content quality scoring transparency UI
- Final accessibility audit and fixes
- Final dark mode audit and fixes

### 18.3 Phase 13 Verification

- [ ] Notifications deliver at configured times
- [ ] Three touchpoints work (morning, midday, evening)
- [ ] Rich notifications display preview content
- [ ] Widget displays briefing summary
- [ ] Siri responds to "Give me my Hermes briefing"
- [ ] Spotlight finds Hermes content
- [ ] All animations match specification timing
- [ ] Haptic vocabulary consistent across app
- [ ] Accessibility audit passes WCAG AA

---

## 19. Phase 14: Quality Assurance & Release Preparation

### 19.1 Phase Objective

Final quality assurance, performance optimization, and preparation for release.

### 19.2 Segments

**Segment 14.1: Comprehensive QA**
- Full regression testing across all features
- Edge case testing (empty states, errors, offline)
- Performance profiling under realistic data volumes
- Memory profiling for extended usage
- Battery impact assessment

**Segment 14.2: Release Preparation**
- Version number set (1.0.0)
- App Store metadata prepared
- Privacy policy finalized
- App icons finalized at all sizes
- Screenshots captured for App Store
- Release notes drafted

**Segment 14.3: Final Verification**
- Clean build from fresh checkout
- Install on physical device
- Full user journey walkthrough
- Final performance benchmarks
- Sign-off checklist completed

### 19.3 Phase 14 Verification — V1 Complete Milestone

- [ ] All V1 Core verifications still pass
- [ ] All V1 Complete features functional
- [ ] No known crashes
- [ ] Performance targets met on physical devices
- [ ] Battery usage acceptable
- [ ] App Store submission materials complete
- [ ] Privacy policy accurate and accessible
- [ ] Accessibility compliance confirmed
- [ ] Clean build succeeds

---

## 20. Dependency Map

### 20.1 Phase Dependencies

```
Phase 1: Foundation
    ↓
Phase 2: Onboarding ──────────────────────────┐
    ↓                                          │
Phase 3: Data Layer                            │
    ↓                                          │
Phase 4: AI Intelligence ──┐                   │
    ↓                      │                   │
Phase 5: Content Pipeline ←┘                   │
    ↓                                          │
Phase 6: Home View ←───────────────────────────┘
    ↓
Phase 7: News View
    ↓ (parallel possible with Markets)
Phase 8: Markets View
    ↓ (parallel possible with Reports)
Phase 9: Reports View
    ↓
Phase 10: Trends View
    ↓
Phase 11: V1 Core Integration
    ↓
Phase 12: Signature Features
    ↓
Phase 13: Apple Integrations
    ↓
Phase 14: QA & Release
```

### 20.2 Critical Path

The critical path runs through:
**Foundation → Data Layer → AI Layer → Content Pipeline → Views → Integration**

Any delay on the critical path directly delays the release. Off-critical-path work (e.g., notification scheduling, widget design) can be parallelized.

---

## 21. Risk Register & Mitigations

### 21.1 Technical Risks

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|-----------|
| Claude API rate limiting affects UX | Medium | High | Implement aggressive caching, batch operations, retry with backoff |
| SwiftData performance with large datasets | Low | Medium | Implement pagination, lazy loading, periodic pruning |
| RSS feed unreliability | Medium | Low | Health monitoring, fallback to cached content, feed redundancy |
| Free API tier limits insufficient | Medium | Medium | Monitor usage, implement request budgeting, cache aggressively |
| iOS version compatibility issues | Low | Medium | Test on minimum deployment target, use availability checks |

### 21.2 Design Risks

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|-----------|
| Information density overwhelms users | Medium | High | Default to Standard depth, test with executive personas |
| Onboarding abandonment | Low | High | Keep under 2 minutes, allow skip, smart defaults |
| AI content quality inconsistent | Medium | Medium | Prompt engineering, response validation, fallback to raw content |

### 21.3 Schedule Risks

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|-----------|
| Phase takes longer than estimated | High | Medium | Buffer in schedule, segment phases for partial completion |
| Scope creep during implementation | Medium | High | Strict adherence to PRD scope, defer non-essential to V2 |
| Integration issues between phases | Medium | Medium | Verify at every phase gate, maintain buildable codebase |

---

## 22. Verification Checkpoints

### 22.1 Per-Session Verification

At the end of every development session:

- [ ] Code compiles without errors
- [ ] Code compiles without warnings (or warnings documented)
- [ ] New code follows established patterns
- [ ] File headers include creation/update dates
- [ ] No force-unwrapping without justification
- [ ] All errors handled explicitly
- [ ] Session summary documented

### 22.2 Per-Phase Verification

At the end of every phase:

- [ ] All segment verification criteria met
- [ ] Unit tests written and passing
- [ ] No regressions in previously completed features
- [ ] Documentation updated if patterns changed
- [ ] Progress tracker updated
- [ ] Next phase prerequisites confirmed

### 22.3 Milestone Verification

At V1 Core and V1 Complete milestones:

- [ ] All phase verifications pass
- [ ] Full regression test suite passes
- [ ] Performance profiling meets targets
- [ ] Accessibility audit passes
- [ ] Clean build from scratch succeeds
- [ ] Physical device testing completed

---

## 23. Key Implementation Patterns

### 23.1 ViewModel Pattern

Every view uses an `@Observable` ViewModel:

```swift
@Observable
final class HomeViewModel {
    // Published state
    private(set) var briefing: MorningBriefing?
    private(set) var featuredContent: ContentItem?
    private(set) var topReads: [ContentItem] = []
    private(set) var marketSnapshot: MarketSnapshot?
    private(set) var isLoading = false
    private(set) var error: UserFacingError?

    // Dependencies
    private let contentService: ContentService
    private let persona: UserPersona

    // Actions
    func loadContent() async { ... }
    func refreshContent() async { ... }
    func changeDepth(_ depth: ContentDepth) { ... }
}
```

### 23.2 Error Handling Pattern

All errors flow through the error hierarchy:

```swift
// Service throws domain-specific error
throw HermesError.api(.rateLimited(retryAfter: 30))

// ViewModel catches and maps for UI
catch let error as HermesError {
    self.error = error.userFacingError
}

// View displays user-facing error
if let error = viewModel.error {
    ErrorStateView(error: error, retryAction: viewModel.loadContent)
}
```

### 23.3 Persona Context Pattern

All AI calls include persona context:

```swift
let context = persona.personaContext
let prompt = promptManager.buildSummaryPrompt(
    content: article,
    personaContext: context,
    depth: persona.preferredDepth
)
let response = try await claudeService.send(prompt)
```

### 23.4 Caching Pattern

Content enrichment is cached to prevent redundant API calls:

```swift
func enrich(_ item: ContentItem) async throws -> EnrichmentData {
    // Check cache first
    if let cached = await cacheManager.enrichment(for: item.id) {
        return cached
    }

    // Generate enrichment
    let enrichment = try await generateEnrichment(for: item)

    // Cache for future use
    await cacheManager.store(enrichment, for: item.id)

    return enrichment
}
```

### 23.5 Signal Collection Pattern

User interactions are tracked asynchronously:

```swift
func onContentExpanded(_ content: ContentItem) {
    // Non-blocking signal recording
    Task {
        await signalCollector.record(
            .viewed,
            contentId: content.id,
            categories: content.categories,
            topics: content.topics
        )
    }
}
```

---

## 24. Development Environment Setup

### 24.1 Prerequisites

| Requirement | Minimum Version |
|------------|----------------|
| macOS | 14.0 (Sonoma) or later |
| Xcode | 15.0 or later |
| iOS Simulator | iOS 17.0 |
| Physical Device | iPhone with iOS 17.0+ (recommended) |
| Anthropic API Key | Active account with API access |

### 24.2 API Keys for Development

| API | Key Required | Free Tier Limits |
|-----|-------------|-----------------|
| Anthropic Claude | Yes (user-provided) | Usage-based pricing |
| NewsAPI | Yes | 100 requests/day |
| arXiv | No | Unlimited (rate-limited) |
| Alpha Vantage | Yes | 25 requests/day |
| Finnhub | Yes | 60 calls/minute |

### 24.3 Mock Data Strategy

For development and testing without API access:

- `MockDataProvider.swift` generates realistic sample data for all content types
- Mock JSON files in `Resources/MockData/` for API response simulation
- Environment variable `HERMES_USE_MOCKS=true` activates mock mode
- Mock data includes all industries, content types, and edge cases

---

## Appendix A: Complete File Inventory

### A.1 Files by Phase

| Phase | Files Created | Cumulative Total |
|-------|-------------|-----------------|
| Phase 1: Foundation | 8 | 8 |
| Phase 2: Onboarding | 14 | 22 |
| Phase 3: Data Layer | 14 | 36 |
| Phase 4: AI Layer | 9 | 45 |
| Phase 5: Pipeline | 9 | 54 |
| Phase 6: Home | 10 | 64 |
| Phase 7: News | 12 | 76 |
| Phase 8: Markets | 10 | 86 |
| Phase 9: Reports | 9 | 95 |
| Phase 10: Trends | 7 | 102 |
| Phase 11: Integration | 10 (tests) | 112 |
| Phase 12: Signature | 8 | 120 |
| Phase 13: Polish | 8 | 128 |
| Phase 14: QA | 4 | 132 |

---

## Appendix B: Segment Checklist Template

Use this template at the completion of every segment:

```markdown
## Segment [X.Y] Completion Checklist

### Segment: [Name]
### Date: [Date]

### Files Created/Modified
- [ ] [filename.swift] — [brief description]
- [ ] [filename.swift] — [brief description]

### Verification
- [ ] Code compiles without errors
- [ ] Code compiles without warnings
- [ ] New code follows project patterns
- [ ] File headers complete and accurate
- [ ] Error handling explicit (no silent failures)
- [ ] Unit tests written (if applicable)
- [ ] Unit tests passing

### Observations
[Any notes about decisions made, issues encountered, or deviations from plan]

### Next Segment
[What comes next and any prerequisites]
```

---

## Appendix C: Session Handoff Template

Complete this template at the end of every development session:

```markdown
## Session [N] Summary — [Date]

### Phase/Segment
Currently working on: Phase [X], Segment [X.Y]: [Name]

### Accomplished This Session
- [Specific accomplishment 1]
- [Specific accomplishment 2]
- [Specific accomplishment 3]

### Files Created/Modified
- [filename.swift] — [status: created/modified/completed]
- [filename.swift] — [status: created/modified/completed]

### Decisions Made
- [Decision and rationale]

### Issues Encountered
- [Issue and resolution, or pending resolution]

### Open Items
- [Item requiring attention]

### Build Status
- Compiles: [Yes/No]
- Tests passing: [Yes/No/N/A]
- Warnings: [Count]

### Next Session Focus
1. [First priority]
2. [Second priority]
3. [Third priority]

### Context for Next Session
[Any context that might not be obvious — what was being worked on,
what approach was being taken, what decisions are pending]
```

---

*This document is the operational blueprint for building Hermes. Following this phased approach — with verification at every gate, quality embedded in every segment, and clear handoffs between sessions — will produce an application worthy of the executives it serves.*

*Document Version: 1.0*
*Date: February 2026*
*Status: Draft — Derived from Foundation Vision v1.0*
