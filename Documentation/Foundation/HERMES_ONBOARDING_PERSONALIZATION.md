# Hermes — Onboarding & Personalization Engine Specification

**Document Type:** Personalization System Architecture & Onboarding Flow Design
**Version:** 1.0
**Date:** February 2026
**Status:** Draft — Derived from Foundation Vision v1.0
**Parent Document:** HERMES_FOUNDATION_VISION.md
**Related Documents:** HERMES_PRD.md, HERMES_DATA_AI_PIPELINE.md, HERMES_TECHNICAL_ARCHITECTURE.md
**Classification:** Implementation Reference — Defines how Hermes becomes personal

---

> *"The seed determines the garden. What we learn in two minutes shapes every intelligence moment that follows."*

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Personalization Philosophy](#2-personalization-philosophy)
3. [The Persona Model](#3-the-persona-model)
4. [Industry Taxonomy System](#4-industry-taxonomy-system)
5. [Onboarding Flow Design](#5-onboarding-flow-design)
6. [Preference Data Architecture](#6-preference-data-architecture)
7. [Progressive Personalization Engine](#7-progressive-personalization-engine)
8. [Persona Context Injection](#8-persona-context-injection)
9. [Default Presets & Smart Defaults](#9-default-presets--smart-defaults)
10. [Content Relevance Scoring](#10-content-relevance-scoring)
11. [Personalization Across Views](#11-personalization-across-views)
12. [Settings & Preference Management](#12-settings--preference-management)
13. [Privacy & Data Residency](#13-privacy--data-residency)
14. [Taxonomy Evolution & Server-Side Updates](#14-taxonomy-evolution--server-side-updates)
15. [Testing & Validation Strategy](#15-testing--validation-strategy)
16. [Performance Considerations](#16-performance-considerations)
17. [Appendix A: Complete Industry Taxonomy](#appendix-a-complete-industry-taxonomy)
18. [Appendix B: Preset Configurations per Industry](#appendix-b-preset-configurations-per-industry)
19. [Appendix C: Persona Context Prompt Templates](#appendix-c-persona-context-prompt-templates)
20. [Appendix D: Personalization Signal Weights](#appendix-d-personalization-signal-weights)

---

## 1. Purpose & Scope

### 1.1 Document Purpose

This document specifies the complete personalization system that transforms Hermes from a generic intelligence application into a deeply personal executive companion. It covers the onboarding experience that captures the initial persona seed, the data architecture that stores and evolves preferences, the progressive personalization engine that learns from behavior, and the mechanisms through which persona context influences every layer of the application — from API queries to Claude prompts to UI emphasis.

Personalization is not a feature of Hermes — it is the substrate upon which the entire experience is built. Without personalization, Hermes is a news reader. With it, Hermes is an intelligence advisor that understands each executive's world.

### 1.2 Document Scope

This specification covers:

- The complete persona data model and its relationships
- The onboarding wizard: flow, screens, interaction design, and data capture
- The industry taxonomy: structure, content, extensibility, and server-side update mechanism
- Default preset configurations per industry selection
- The progressive personalization engine: signal collection, weight evolution, and adaptation logic
- Persona context injection into Claude API prompts across all enrichment functions
- Content relevance scoring as influenced by the persona model
- Settings and preference management UI
- Privacy architecture for all personalization data
- Taxonomy evolution strategy for living industry categories

### 1.3 Design Standard

The onboarding experience sets the tone for the entire Hermes relationship. It must embody the Hermès-level craft standard established in the Foundation Vision: elegant, swift, purposeful, and immediately rewarding. The executive who completes onboarding should feel that Hermes already understands their world — before they've seen a single piece of content.

---

## 2. Personalization Philosophy

### 2.1 Core Beliefs

**Personalization is respect.** Showing a healthcare CEO the same content as a fintech CFO disrespects both. Personalization acknowledges that each executive operates in a unique context with unique information needs.

**The seed shapes the garden.** The two minutes spent in onboarding determine the quality of every subsequent interaction. This investment must be honored by producing immediately relevant results.

**Behavior speaks louder than preferences.** What an executive reads, saves, and returns to reveals more about their information needs than what they select in a wizard. Progressive personalization learns from actions, not just declarations.

**Personalization should be invisible when correct.** The best personalization feels like competence — the application naturally surfaces what matters. The user thinks about their work, not about the personalization engine.

**Personalization must be controllable.** When the engine gets it wrong, or when priorities shift, users must have clear, immediate controls to adjust. Algorithmic personalization without user agency creates frustration.

**Privacy is non-negotiable.** All personalization data resides on-device. The persona context shared with Claude API calls is anonymized — industry and interests, never identity.

### 2.2 Personalization Scope

Personalization influences every layer of the Hermes experience:

| Layer | How Personalization Manifests |
|-------|-------------------------------|
| **Content Ingestion** | API queries include industry-relevant keywords and categories |
| **Content Curation** | Relevance scoring weights content alignment with persona profile |
| **Content Ranking** | Display priority reflects industry and interest relevance |
| **AI Enrichment** | Claude prompts include persona context for tailored insights |
| **Key Insights** | "So what?" framed from the executive's industry perspective |
| **Suggested Actions** | Actions calibrated to the executive's sector and role |
| **Morning Briefing** | Composition weighted toward persona-relevant developments |
| **Report Generation** | Reports contextualized to the executive's industry lens |
| **Learn More Explainers** | Explanations calibrated to the executive's expertise domain |
| **Market Data** | Watch lists and company coverage pre-populated by industry |
| **Trends Emphasis** | Trend content weighted toward relevant sectors |
| **Notification Content** | Briefing content prioritized by persona relevance |

### 2.3 Personalization Layers

The system operates across three layers, each building on the previous:

```
┌─────────────────────────────────────────────────────────┐
│                                                         │
│   Layer 3: ADAPTIVE PERSONALIZATION                     │
│   ┌─────────────────────────────────────────────────┐   │
│   │  Behavioral signals, time patterns, depth       │   │
│   │  preferences, topic evolution — learned over     │   │
│   │  days and weeks of usage                        │   │
│   └─────────────────────────────────────────────────┘   │
│                                                         │
│   Layer 2: EXPLICIT PREFERENCES                         │
│   ┌─────────────────────────────────────────────────┐   │
│   │  Settings adjustments, notification config,     │   │
│   │  depth control choices, watch list curation     │   │
│   │  — user-initiated refinements                   │   │
│   └─────────────────────────────────────────────────┘   │
│                                                         │
│   Layer 1: ONBOARDING SEED                              │
│   ┌─────────────────────────────────────────────────┐   │
│   │  Primary industry, secondary interests,         │   │
│   │  initial presets — captured in first two         │   │
│   │  minutes of use                                 │   │
│   └─────────────────────────────────────────────────┘   │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

---

## 3. The Persona Model

### 3.1 Persona Definition

A Hermes persona is the composite data structure that represents an executive's information world. It encompasses their industry identity, their interest horizon, their behavioral patterns, and their explicit preferences. The persona model is the single source of truth that shapes every personalized interaction.

### 3.2 Persona Data Model

```swift
@Model
final class UserPersona {
    // Identity
    var id: UUID
    var createdAt: Date
    var lastModifiedAt: Date
    var onboardingCompleted: Bool

    // Layer 1: Onboarding Seed
    var primaryIndustry: IndustrySelection
    var secondaryInterests: [IndustrySelection]

    // Layer 2: Explicit Preferences
    var preferredDepth: ContentDepth          // Brief, Standard, Deep
    var notificationTier: NotificationTier    // Minimal, Standard, Active, Custom
    var morningBriefingTime: Date             // Default: 7:00 AM
    var middayUpdateTime: Date                // Default: 12:30 PM
    var eveningHorizonTime: Date              // Default: 6:00 PM
    var voiceBriefingEnabled: Bool            // Default: false
    var voiceBriefingSpeed: Double            // Default: 1.0

    // Layer 2: Market Preferences
    @Relationship(deleteRule: .cascade)
    var watchListItems: [WatchListItem]

    // Layer 3: Behavioral Signals
    @Relationship(deleteRule: .cascade)
    var interactionSignals: [InteractionSignal]
    var depthPatterns: DepthPatternData
    var timePatterns: TimePatternData
    var topicAffinities: [TopicAffinity]

    // Computed: Persona Context for API Calls
    var personaContext: PersonaContext {
        PersonaContext(
            primaryIndustry: primaryIndustry,
            secondaryInterests: secondaryInterests,
            depthPreference: preferredDepth,
            topAffinities: topicAffinities.sorted(by: { $0.weight > $1.weight }).prefix(10),
            recentPatterns: depthPatterns.recentSummary
        )
    }
}
```

### 3.3 Industry Selection Model

```swift
struct IndustrySelection: Codable, Hashable {
    let sectorId: String              // e.g., "healthcare"
    let sectorName: String            // e.g., "Healthcare & Life Sciences"
    var subSectors: [SubSector]       // Selected sub-sectors
    var crossSectorTags: [String]     // Selected cross-sector interests

    struct SubSector: Codable, Hashable {
        let id: String
        let name: String
        var weight: Double            // 0.0 - 1.0, default 1.0
    }
}
```

### 3.4 Content Depth Model

```swift
enum ContentDepth: String, Codable, CaseIterable {
    case brief = "brief"
    case standard = "standard"
    case deep = "deep"

    var displayName: String {
        switch self {
        case .brief: return "Brief"
        case .standard: return "Standard"
        case .deep: return "Deep"
        }
    }

    var summaryWordRange: ClosedRange<Int> {
        switch self {
        case .brief: return 50...100
        case .standard: return 200...400
        case .deep: return 400...800
        }
    }

    var enrichmentLayers: [EnrichmentLayer] {
        switch self {
        case .brief: return [.summary, .keyInsight]
        case .standard: return [.summary, .keyInsight, .keyTakeaways, .relatedContent, .suggestedActions]
        case .deep: return EnrichmentLayer.allCases
        }
    }

    var description: String {
        switch self {
        case .brief: return "Headlines and highlights. Scannable in under a minute."
        case .standard: return "Full intelligence with insights and actions. The complete Hermes experience."
        case .deep: return "Extended analysis with comprehensive context. For research and board preparation."
        }
    }
}
```

### 3.5 Interaction Signal Model

```swift
@Model
final class InteractionSignal {
    var id: UUID
    var timestamp: Date
    var signalType: SignalType
    var contentId: String
    var contentCategory: String
    var contentTopics: [String]
    var industryRelevance: [String]  // Which industries this content relates to
    var dwellTime: TimeInterval?     // Time spent on expanded content

    enum SignalType: String, Codable {
        case viewed           // User tapped to expand
        case read             // User spent meaningful time (>10 seconds)
        case saved            // User saved to collection
        case shared           // User shared via share sheet
        case learnMoreTapped  // User triggered intelligence loop
        case reportGenerated  // User generated a report on this topic
        case ignored          // Content was visible but not engaged
    }
}
```

### 3.6 Topic Affinity Model

```swift
struct TopicAffinity: Codable, Identifiable {
    let id: String              // Topic identifier
    let displayName: String     // Human-readable name
    var weight: Double          // 0.0 - 1.0, computed from signals
    var signalCount: Int        // Number of signals contributing
    var lastSignalDate: Date    // Most recent contributing signal
    var source: AffinitySource  // How this affinity was established

    enum AffinitySource: String, Codable {
        case onboarding         // Set during onboarding
        case explicit           // User explicitly added
        case behavioral         // Learned from interaction patterns
        case decayed            // Was active, has faded due to inactivity
    }
}
```

---

## 4. Industry Taxonomy System

### 4.1 Taxonomy Design Principles

The industry taxonomy is the foundation of Hermes's personalization — it defines the vocabulary through which executives describe their world and through which Hermes understands their needs.

**Hierarchical.** Broad sectors contain specific sub-sectors, enabling both wide-lens and focused personalization. An executive can select "Healthcare & Life Sciences" broadly or drill into "Digital Health" specifically.

**Intersectional.** Modern business operates at industry intersections. Cross-sector tags acknowledge that a FinTech executive cares about both Financial Services and Technology, and that "AI Ethics & Governance" transcends any single sector.

**Evolving.** As AI reshapes industries, new categories emerge. The taxonomy must support server-side updates without requiring app releases.

**Weighted.** Binary inclusion/exclusion is insufficient for sophisticated personalization. Sub-sector weights enable executives to signal relative importance: "I care about Cybersecurity more than Cloud Computing within the Technology sector."

### 4.2 Taxonomy Structure

```
Industry Taxonomy
├── Sector (15 primary sectors)
│   ├── metadata: id, name, icon, description, keywords
│   ├── Sub-Sectors (3-6 per sector)
│   │   ├── metadata: id, name, description, keywords
│   │   └── defaultWeight: Double (1.0)
│   └── presets: IndustryPreset (default configurations)
├── Cross-Sector Tags (6+ tags)
│   ├── metadata: id, name, description
│   └── relevantSectors: [String] (which sectors this tag relates to)
└── metadata
    ├── version: String
    ├── lastUpdated: Date
    └── minimumAppVersion: String
```

### 4.3 Taxonomy Data Model

```swift
struct IndustryTaxonomy: Codable {
    let version: String
    let lastUpdated: Date
    let minimumAppVersion: String
    let sectors: [Sector]
    let crossSectorTags: [CrossSectorTag]

    struct Sector: Codable, Identifiable {
        let id: String
        let name: String
        let icon: String                    // SF Symbol name
        let description: String             // Brief sector description
        let keywords: [String]              // API query keywords
        let subSectors: [SubSector]
        let preset: IndustryPreset
        let displayOrder: Int

        struct SubSector: Codable, Identifiable {
            let id: String
            let name: String
            let description: String
            let keywords: [String]
            let defaultWeight: Double       // Default relevance weight
        }
    }

    struct CrossSectorTag: Codable, Identifiable {
        let id: String
        let name: String
        let description: String
        let relevantSectors: [String]       // Sector IDs
        let keywords: [String]
    }
}
```

### 4.4 Industry Preset Model

Each sector selection comes with curated defaults that immediately populate the Hermes experience:

```swift
struct IndustryPreset: Codable {
    // News configuration
    let defaultNewsCategories: [String]           // Active news categories
    let prioritizedSources: [String]              // RSS feeds and news sources
    let keyTerms: [String]                        // Industry-specific keywords for API queries

    // Market configuration
    let suggestedIndexes: [MarketIndex]            // Relevant market indexes
    let suggestedCompanies: [CompanyReference]     // Initial watch list companies
    let relevantSectors: [String]                  // Market sector codes

    // Content configuration
    let topicPriorities: [String: Double]          // Topic → weight mapping
    let arxivCategories: [String]                  // Relevant arXiv categories
    let trendCategories: [String]                  // Relevant trend categories

    // Notification configuration
    let suggestedNotificationTier: NotificationTier
    let breakingNewsThresholds: BreakingNewsConfig

    // Persona context additions
    let industryContext: String                     // Industry description for Claude prompts
    let roleContextSuggestions: [String]            // Suggested role descriptors
    let expertiseIndicators: [String]               // Expected familiarity topics

    struct MarketIndex: Codable {
        let symbol: String
        let name: String
        let relevanceNote: String                   // Why this index matters for this industry
    }

    struct CompanyReference: Codable {
        let symbol: String
        let name: String
        let relevanceNote: String
    }

    struct BreakingNewsConfig: Codable {
        let marketMovementThreshold: Double         // Percentage for alerts
        let maValuationThreshold: Double            // Deal size for alerts (in millions)
    }
}
```

---

## 5. Onboarding Flow Design

### 5.1 Onboarding Philosophy

The onboarding wizard is Hermes's first impression — the moment where a generic app transforms into a personal intelligence companion. Every screen, every animation, every micro-interaction must communicate: *this application understands your world and respects your time.*

**Design constraints:**
- Completable in under 2 minutes
- Every question directly improves the experience
- Visually sets the premium tone for the entire application
- Captures sufficient data for immediate relevance
- Allows skipping without penalty (smart defaults activate)
- Never feels like a survey or a burden

### 5.2 Onboarding Flow Architecture

```
┌─────────────────────────────────────────────────────────┐
│                  ONBOARDING FLOW                        │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  ┌─────────────────┐                                    │
│  │   Welcome        │  Brand moment. Hermes identity.   │
│  │   Screen         │  ~5 seconds auto-advance.         │
│  └────────┬────────┘                                    │
│           │                                             │
│  ┌────────▼────────┐                                    │
│  │  Layer 1:        │  Select primary industry.         │
│  │  "Your World"    │  15 sectors, visual grid.         │
│  │                  │  Single selection required.        │
│  └────────┬────────┘                                    │
│           │                                             │
│  ┌────────▼────────┐                                    │
│  │  Layer 1b:       │  Optional sub-sector refinement.  │
│  │  "Refine"        │  3-6 sub-sectors shown.           │
│  │                  │  Pre-selected, user can adjust.   │
│  └────────┬────────┘                                    │
│           │                                             │
│  ┌────────▼────────┐                                    │
│  │  Layer 2:        │  Select additional interests.     │
│  │  "Your Horizons" │  Remaining sectors + cross-tags.  │
│  │                  │  Multiple selection, optional.     │
│  └────────┬────────┘                                    │
│           │                                             │
│  ┌────────▼────────┐                                    │
│  │  API Key         │  Enter Anthropic API key.         │
│  │  Configuration   │  Secure entry, validation.        │
│  │                  │  Required for core functionality.  │
│  └────────┬────────┘                                    │
│           │                                             │
│  ┌────────▼────────┐                                    │
│  │  Confirmation    │  Summary of selections.           │
│  │  & Launch        │  "Your Hermes is ready."          │
│  │                  │  Animated transition to Home.      │
│  └─────────────────┘                                    │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

### 5.3 Screen Specifications

#### Screen 1: Welcome

**Purpose:** Brand moment. Establish the Hermes identity and set the emotional tone.

**Content:**
- Hermes logo or wordmark, centered, elegant
- Tagline: "Your AI Intelligence Companion"
- Subtle animated entrance — logo fades in with gentle scale, tagline appears with slight delay
- Background: minimal, premium — muted gradient or solid surface matching the Hermes brand palette

**Behavior:**
- Auto-advances after 3-5 seconds
- Tap anywhere to advance immediately
- No navigation controls visible — this is a moment, not a form

**Animation:**
- Logo: scale from 0.8 to 1.0 with spring animation (damping: 0.8, stiffness: 200)
- Tagline: opacity 0 to 1 with 0.3s delay after logo appears
- Transition out: matched geometry animation to Layer 1 header

**Accessibility:**
- VoiceOver: "Welcome to Hermes. Your AI Intelligence Companion. Tap to continue."
- Reduce Motion: instant appearance, no animation

#### Screen 2: Layer 1 — "Your World"

**Purpose:** Capture the executive's primary industry — the sector that defines their strategic perspective.

**Header:**
- Title: "Your World"
- Subtitle: "Select the industry that shapes your strategic perspective"
- Progress indicator: Step 1 of 4 (subtle, minimal)

**Content:**
- Grid of 15 industry sectors
- Each sector presented as a card with:
  - SF Symbol icon (industry-appropriate)
  - Sector name (e.g., "Healthcare & Life Sciences")
  - Brief descriptor (e.g., "Pharma, biotech, medical devices, digital health")
- Grid layout: 3 columns on iPhone, responsive
- Cards use subtle elevation and border treatment

**Interaction:**
- Tap to select — card highlights with accent color, subtle haptic feedback
- Only one selection allowed (primary industry)
- Selection animates: card scales slightly (1.02), border transitions to accent color
- "Continue" button appears or activates when selection is made

**Data Captured:**
- `primaryIndustry.sectorId`
- `primaryIndustry.sectorName`
- All sub-sectors pre-selected with default weights

**Skip Behavior:**
- Not skippable — primary industry is required for meaningful personalization
- "Continue" button remains disabled until a selection is made

**Animation:**
- Cards stagger in with spring animation (0.05s interval between cards)
- Selection: scale pulse + border color transition (0.2s)
- Transition to next screen: selected card animates to header position, other cards fade out

#### Screen 3: Layer 1b — "Refine" (Optional)

**Purpose:** Allow sub-sector refinement within the selected primary industry.

**Header:**
- Title: "[Selected Industry]"
- Subtitle: "Focus your intelligence. Select the areas most relevant to your role."
- Progress indicator: Step 2 of 4

**Content:**
- Sub-sectors for the selected industry displayed as toggle chips
- All pre-selected by default (user deselects what's irrelevant)
- Each chip shows:
  - Sub-sector name
  - Brief description (on long-press or info icon)

**Interaction:**
- Tap to toggle sub-sector inclusion/exclusion
- At least one sub-sector must remain selected
- Haptic feedback on toggle
- "Continue" button always available (defaults are acceptable)

**Data Captured:**
- `primaryIndustry.subSectors` — refined list with deselected items removed

**Skip Behavior:**
- "Skip" option available — all sub-sectors remain selected at default weights
- Skip does not penalize the experience

**Animation:**
- Chips animate in as a group with subtle stagger
- Toggle: chip fill color transitions (0.15s)

#### Screen 4: Layer 2 — "Your Horizons"

**Purpose:** Capture additional industries the executive wants to monitor.

**Header:**
- Title: "Your Horizons"
- Subtitle: "What other industries do you watch? Select as many as interest you."
- Progress indicator: Step 3 of 4

**Content:**
- Grid of remaining 14 sectors (primary industry excluded)
- Cross-sector tags displayed below in a separate section:
  - AI Ethics & Governance
  - Data Privacy & Security
  - Sustainability & ESG
  - Digital Transformation
  - Emerging Markets
  - Startup Ecosystem
- Sector cards are smaller/more compact than Layer 1 (this is additive, not primary)

**Interaction:**
- Tap to toggle selection — multiple selections allowed
- Cross-sector tags are independent toggles
- No minimum required — this layer is entirely optional
- "Continue" button always available

**Data Captured:**
- `secondaryInterests` — array of selected sectors
- `crossSectorTags` — array of selected cross-sector tags

**Skip Behavior:**
- "Skip" available — no secondary interests selected
- Experience still works well with primary industry alone

**Animation:**
- Cards stagger in with spring animation
- Selection: subtle scale pulse + check indicator appears
- Multiple selections: each new selection triggers a light haptic

#### Screen 5: API Key Configuration

**Purpose:** Securely capture the user's Anthropic API key — required for Claude intelligence functions.

**Header:**
- Title: "Connect Your Intelligence"
- Subtitle: "Enter your Anthropic API key to power Hermes's AI capabilities"
- Progress indicator: Step 4 of 4

**Content:**
- Secure text field for API key entry
- "What is this?" expandable explanation:
  - Brief description of why the API key is needed
  - Link to Anthropic's API key generation page
  - Reassurance about security: "Your key is stored securely in your device's Keychain and is never shared with anyone except Anthropic's servers"
- Validation indicator:
  - Empty: neutral state
  - Validating: subtle pulse animation
  - Valid: green check with "Connected" label
  - Invalid: red indicator with "Invalid key — please check and try again"

**Interaction:**
- Paste from clipboard supported (with user confirmation)
- Key is validated via a lightweight Claude API call (e.g., token count endpoint)
- Validation happens on field blur or "Validate" button tap
- "Continue" button activates only after successful validation

**Data Captured:**
- API key stored in iOS Keychain (never in SwiftData or UserDefaults)
- Validation status stored in persona model

**Security:**
- Secure text entry (characters masked)
- No key display after entry (only "••••••••" with last 4 characters visible)
- Keychain storage with appropriate data protection class
- Key never logged, never included in analytics, never transmitted except to Anthropic

**Skip Behavior:**
- Not skippable — Claude API is required for core Hermes functionality
- If skipped, app operates in limited mode with clear messaging about reduced capability

#### Screen 6: Confirmation & Launch

**Purpose:** Summarize selections, build anticipation, and transition to the personalized Hermes experience.

**Header:**
- Title: "Your Hermes is Ready"

**Content:**
- Summary card showing:
  - Primary industry with icon
  - Secondary interests (if any) as compact tags
  - Cross-sector tags (if any)
  - API connection status
- Brief statement: "Hermes is now calibrated to your world. Your first briefing is being prepared."

**Interaction:**
- "Enter Hermes" button — large, prominent, accent colored
- Tap triggers the launch sequence

**Animation:**
- Summary elements assemble with elegant stagger animation
- "Enter Hermes" button: scale from 0 to 1 with spring physics
- Launch transition: screen elements dissolve while the Home view assembles behind them
- A brief loading state while initial content is fetched (elegant pulse animation with "Preparing your intelligence…")

**Post-Launch:**
- Background task begins: fetching initial content based on persona
- Morning briefing generation initiated (or content refresh if not morning)
- Presets applied to all views
- User arrives at Home view with content already loading

### 5.4 Onboarding State Management

```swift
@Observable
final class OnboardingViewModel {
    // State
    var currentStep: OnboardingStep = .welcome
    var primaryIndustry: IndustrySelection?
    var secondaryInterests: [IndustrySelection] = []
    var crossSectorTags: [String] = []
    var apiKeyStatus: APIKeyStatus = .empty
    var isValidatingKey: Bool = false

    // Navigation
    var canProceed: Bool {
        switch currentStep {
        case .welcome: return true
        case .yourWorld: return primaryIndustry != nil
        case .refine: return true  // Always skippable
        case .yourHorizons: return true  // Always optional
        case .apiKey: return apiKeyStatus == .valid
        case .confirmation: return true
        }
    }

    // Actions
    func selectPrimaryIndustry(_ sector: Sector) {
        primaryIndustry = IndustrySelection(
            sectorId: sector.id,
            sectorName: sector.name,
            subSectors: sector.subSectors.map {
                IndustrySelection.SubSector(id: $0.id, name: $0.name, weight: $0.defaultWeight)
            },
            crossSectorTags: []
        )
    }

    func toggleSecondaryInterest(_ sector: Sector) {
        if let index = secondaryInterests.firstIndex(where: { $0.sectorId == sector.id }) {
            secondaryInterests.remove(at: index)
        } else {
            secondaryInterests.append(IndustrySelection(
                sectorId: sector.id,
                sectorName: sector.name,
                subSectors: sector.subSectors.map {
                    IndustrySelection.SubSector(id: $0.id, name: $0.name, weight: $0.defaultWeight)
                },
                crossSectorTags: []
            ))
        }
    }

    func validateAPIKey(_ key: String) async {
        isValidatingKey = true
        defer { isValidatingKey = false }

        do {
            let isValid = try await apiKeyValidator.validate(key)
            apiKeyStatus = isValid ? .valid : .invalid
            if isValid {
                try KeychainService.store(key: key, for: .anthropicAPIKey)
            }
        } catch {
            apiKeyStatus = .error(error.localizedDescription)
        }
    }

    func completeOnboarding() async {
        // Create persona from collected data
        let persona = UserPersona(
            primaryIndustry: primaryIndustry!,
            secondaryInterests: secondaryInterests
        )

        // Apply industry presets
        applyPresets(for: persona)

        // Save to SwiftData
        modelContext.insert(persona)
        try? modelContext.save()

        // Trigger initial content fetch
        await contentService.performInitialFetch(persona: persona)
    }

    enum OnboardingStep: Int, CaseIterable {
        case welcome = 0
        case yourWorld = 1
        case refine = 2
        case yourHorizons = 3
        case apiKey = 4
        case confirmation = 5
    }

    enum APIKeyStatus: Equatable {
        case empty
        case validating
        case valid
        case invalid
        case error(String)
    }
}
```

### 5.5 Onboarding Interaction Design

**Haptic Vocabulary:**
- Industry selection: `.impact(.light)` — acknowledges the choice
- Sub-sector toggle: `.impact(.soft)` — lighter, more frequent action
- API key validated: `.notification(.success)` — confirms connection
- "Enter Hermes" tap: `.impact(.medium)` — marks the transition

**Gesture Support:**
- Swipe left to advance (in addition to buttons)
- Swipe right to go back
- Tap anywhere on Welcome screen to advance

**Accessibility:**
- Full VoiceOver support on all screens
- Clear rotor navigation for industry grid
- Dynamic Type support for all text
- Reduce Motion: simplified transitions (cross-dissolve instead of spring animations)
- VoiceOver announcements:
  - Screen change: "Step [N] of 4: [Screen Title]"
  - Selection: "[Industry Name] selected"
  - Validation: "API key validated successfully" or "API key invalid"

---

## 6. Preference Data Architecture

### 6.1 Storage Strategy

All personalization data resides on-device, distributed across appropriate storage layers:

| Data Type | Storage Layer | Rationale |
|-----------|--------------|-----------|
| Persona model (industry, interests) | SwiftData | Persistent, queryable, relationships |
| Interaction signals | SwiftData | Persistent, queryable for analysis |
| Topic affinities | SwiftData | Persistent, evolving over time |
| Depth/time patterns | SwiftData | Persistent, computed periodically |
| API credentials | iOS Keychain | Secure credential storage |
| Current depth setting | UserDefaults | Fast access, lightweight |
| Onboarding completion flag | UserDefaults | Fast access for app launch |
| Taxonomy cache | File system (JSON) | Server-updatable, version-tracked |

### 6.2 Data Lifecycle

```
┌─────────────────────────────────────────────────────────┐
│              PREFERENCE DATA LIFECYCLE                   │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  CREATION                                               │
│  ├── Onboarding: persona seed created                   │
│  ├── First interaction: first signal recorded            │
│  └── Settings: explicit preferences set                  │
│                                                         │
│  EVOLUTION                                              │
│  ├── Every interaction: new signal recorded              │
│  ├── Daily: topic affinities recalculated               │
│  ├── Weekly: depth/time patterns updated                │
│  └── On demand: user edits preferences in Settings      │
│                                                         │
│  MAINTENANCE                                            │
│  ├── 90-day signal pruning: old signals archived        │
│  ├── Affinity decay: unused topics fade gradually       │
│  └── Taxonomy updates: new sectors/sub-sectors merge    │
│                                                         │
│  DELETION                                               │
│  ├── User resets preferences: clean slate               │
│  ├── User deletes account data: complete removal        │
│  └── App uninstall: all data removed with app           │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

### 6.3 Signal Retention Policy

Interaction signals serve dual purposes: real-time content ranking and long-term affinity learning. The retention policy balances these needs:

| Signal Age | Treatment |
|------------|-----------|
| 0-7 days | Full resolution — individual signals available |
| 7-30 days | Consolidated — daily summaries replace individual signals |
| 30-90 days | Aggregated — weekly aggregates replace daily summaries |
| 90+ days | Pruned — only derived affinities retained, raw signals deleted |

This policy ensures:
- Recent behavior has fine-grained influence on rankings
- Long-term patterns are preserved without unbounded storage growth
- Device storage remains manageable even for heavy users

### 6.4 Data Migration Strategy

As the persona model evolves across app versions:

```swift
enum PersonaModelVersion: Int {
    case v1 = 1  // Initial release
    case v2 = 2  // Future: added fields
}

// SwiftData handles lightweight migrations automatically.
// For complex migrations:
struct PersonaMigration {
    static func migrate(from oldVersion: Int, to newVersion: Int, context: ModelContext) {
        // Version-specific migration logic
        // Always preserves user selections and learned affinities
        // New fields receive intelligent defaults based on existing data
    }
}
```

---

## 7. Progressive Personalization Engine

### 7.1 Engine Overview

Progressive personalization is the system by which Hermes becomes more attuned to each executive's needs over time. The onboarding seed provides the initial signal; every subsequent interaction refines and deepens the model.

The engine operates passively — it observes, learns, and adapts without requiring explicit user action. The executive simply uses Hermes, and the experience improves.

### 7.2 Signal Collection

Every meaningful user interaction generates a signal:

| User Action | Signal Type | Signal Weight | Data Captured |
|------------|-------------|---------------|---------------|
| Tap to expand content | `viewed` | 1.0 | Content ID, category, topics, timestamp |
| Spend >10s on expanded content | `read` | 2.0 | + dwell time |
| Spend >30s on expanded content | `deepRead` | 3.0 | + dwell time |
| Save to collection | `saved` | 4.0 | + collection context |
| Share via share sheet | `shared` | 5.0 | + share target (if available) |
| Tap "Learn More" on a term | `learnMoreTapped` | 3.0 | + specific term, parent content |
| Generate a report on topic | `reportGenerated` | 5.0 | + report topic, length |
| Scroll past without engaging | `ignored` | -0.5 | Content was visible for >2s |
| Add company to watch list | `watchlistAdd` | 4.0 | + company symbol |
| Remove from watch list | `watchlistRemove` | -3.0 | + company symbol |

### 7.3 Affinity Computation

Topic affinities are recalculated daily (or on-demand when the user opens Settings):

```swift
actor PersonalizationEngine {

    /// Recalculate topic affinities from interaction signals
    func recalculateAffinities(
        signals: [InteractionSignal],
        currentAffinities: [TopicAffinity],
        persona: UserPersona
    ) -> [TopicAffinity] {

        var affinityMap: [String: AffinityAccumulator] = [:]

        // Initialize with onboarding-derived affinities
        for industry in [persona.primaryIndustry] + persona.secondaryInterests {
            for keyword in industry.keywords {
                affinityMap[keyword, default: .init()].addOnboardingWeight(
                    industry == persona.primaryIndustry ? 0.8 : 0.4
                )
            }
        }

        // Process signals with time decay
        let now = Date.now
        for signal in signals {
            let ageInDays = now.timeIntervalSince(signal.timestamp) / 86400
            let decayFactor = exp(-0.03 * ageInDays)  // ~50% decay at 23 days

            for topic in signal.contentTopics {
                let weightedSignal = signal.signalType.weight * decayFactor
                affinityMap[topic, default: .init()].addSignal(weightedSignal)
            }
        }

        // Normalize and produce affinities
        return affinityMap.map { topic, accumulator in
            TopicAffinity(
                id: topic,
                displayName: topic.displayFormatted,
                weight: accumulator.normalizedWeight,
                signalCount: accumulator.signalCount,
                lastSignalDate: accumulator.lastSignalDate,
                source: accumulator.primarySource
            )
        }
        .sorted(by: { $0.weight > $1.weight })
    }
}
```

### 7.4 Time Pattern Analysis

The engine tracks when the executive engages with Hermes and adjusts notification timing and content preparation accordingly:

```swift
struct TimePatternData: Codable {
    var hourlyEngagement: [Int: Double]      // Hour (0-23) → engagement intensity
    var dayOfWeekEngagement: [Int: Double]   // Day (1-7) → engagement intensity
    var averageSessionDuration: TimeInterval
    var peakEngagementWindow: DateInterval   // Most active time window

    var recentSummary: TimePatternSummary {
        TimePatternSummary(
            peakHours: hourlyEngagement.sorted(by: { $0.value > $1.value }).prefix(3).map(\.key),
            averageSessionMinutes: averageSessionDuration / 60,
            mostActiveDay: dayOfWeekEngagement.max(by: { $0.value < $1.value })?.key ?? 1,
            isWeekendUser: weekendEngagementRatio > 0.3
        )
    }
}
```

### 7.5 Depth Pattern Analysis

The engine learns whether the executive prefers brief scans or deep dives, and at what times:

```swift
struct DepthPatternData: Codable {
    var briefCount: Int = 0
    var standardCount: Int = 0
    var deepCount: Int = 0
    var averageDwellTimeByDepth: [ContentDepth: TimeInterval] = [:]
    var depthByTimeOfDay: [Int: ContentDepth] = [:]  // Hour → preferred depth

    var preferredDepth: ContentDepth {
        // Returns the depth setting with highest usage count
        let counts = [(ContentDepth.brief, briefCount),
                      (.standard, standardCount),
                      (.deep, deepCount)]
        return counts.max(by: { $0.1 < $1.1 })?.0 ?? .standard
    }

    var recentSummary: DepthPatternSummary {
        DepthPatternSummary(
            preferredDepth: preferredDepth,
            morningDepth: depthByTimeOfDay[8] ?? .standard,
            eveningDepth: depthByTimeOfDay[20] ?? .brief,
            averageDwellSeconds: averageDwellTimeByDepth[preferredDepth] ?? 30
        )
    }
}
```

### 7.6 Adaptation Rules

The personalization engine follows specific rules about how learned patterns influence the experience:

**Rule 1: Onboarding Never Overridden**
Behavioral learning supplements but never replaces onboarding selections. A healthcare CEO who reads a few fintech articles doesn't suddenly see their persona change. Behavioral affinity adds fintech topics as supplementary interests — it doesn't replace healthcare as primary.

**Rule 2: Decay Prevents Staleness**
Topic affinities decay exponentially without reinforcing signals. An interest that was strong three months ago but hasn't been engaged since gradually fades. This prevents the persona model from accumulating irrelevant historical noise.

**Rule 3: Explicit Overrides Behavioral**
If a user explicitly changes their preferences in Settings (e.g., removes a secondary interest), that explicit action takes precedence over any behavioral signal. User agency trumps algorithmic inference.

**Rule 4: Negative Signals Are Weaker**
Ignoring content provides a weak negative signal. The engine avoids strong conclusions from absence — the user may have been busy, not disinterested. Multiple ignores over time strengthen the negative signal.

**Rule 5: Diverse Content Preserved**
Even with strong personalization, Hermes maintains content diversity. At least 15% of content in any view comes from outside the user's primary persona profile. This prevents filter bubbles and enables serendipitous discovery.

---

## 8. Persona Context Injection

### 8.1 The Persona Context Object

Every Claude API call that benefits from personalization includes a structured persona context. This context is anonymized — it describes the executive's information world without identifying them.

```swift
struct PersonaContext: Codable {
    let primaryIndustry: IndustryContextBrief
    let secondaryInterests: [IndustryContextBrief]
    let depthPreference: ContentDepth
    let topAffinities: [AffinityBrief]
    let recentPatterns: PatternBrief

    struct IndustryContextBrief: Codable {
        let sectorName: String
        let subSectors: [String]
        let keywords: [String]
    }

    struct AffinityBrief: Codable {
        let topic: String
        let weight: Double  // Normalized 0-1
    }

    struct PatternBrief: Codable {
        let preferredDepth: ContentDepth
        let averageSessionMinutes: Double
    }

    /// Generate the persona context string for Claude prompts
    func toPromptContext() -> String {
        var context = "USER CONTEXT:\n"
        context += "Primary Industry: \(primaryIndustry.sectorName)"
        if !primaryIndustry.subSectors.isEmpty {
            context += " (Focus: \(primaryIndustry.subSectors.joined(separator: ", ")))"
        }
        context += "\n"

        if !secondaryInterests.isEmpty {
            context += "Also Monitors: \(secondaryInterests.map(\.sectorName).joined(separator: ", "))\n"
        }

        if !topAffinities.isEmpty {
            let topTopics = topAffinities.prefix(5).map(\.topic)
            context += "Recent Interests: \(topTopics.joined(separator: ", "))\n"
        }

        context += "Information Depth: \(depthPreference.displayName)\n"

        return context
    }
}
```

### 8.2 Injection Points

Persona context is injected into Claude prompts at the following points:

| Operation | Context Used | Example Impact |
|-----------|-------------|----------------|
| **Content Curation** | Industry keywords, sub-sectors | Healthcare content ranks higher for healthcare executives |
| **Summary Generation** | Industry context, depth preference | Summary uses industry-appropriate terminology and depth |
| **Key Insight Extraction** | Full persona context | "So what" is framed from the executive's industry perspective |
| **Key Takeaway Generation** | Industry context, role suggestions | Takeaways calibrated to executive's decision-making context |
| **Suggested Actions** | Industry, interests, watch list | Actions reference relevant markets, companies, and trends |
| **Morning Briefing Composition** | Full persona context | Briefing weighted toward persona-relevant developments |
| **Report Generation** | Industry context, depth preference | Reports framed through the executive's industry lens |
| **Learn More Explainers** | Industry context, expertise indicators | Explainers calibrated to expected knowledge level |
| **Related Content** | Topic affinities, interests | Connections drawn to persona-relevant content |

### 8.3 Context Injection Examples

**Example 1: Key Insight for a Healthcare CEO**

Without persona context:
> "This M&A deal consolidates two major AI infrastructure providers, potentially reducing competition in the cloud computing market."

With healthcare CEO persona context:
> "This consolidation of AI infrastructure providers could affect pricing and availability of cloud-based diagnostic AI tools that your industry increasingly depends on — worth monitoring for budget and vendor strategy implications."

**Example 2: Learn More Explainer for a CFO vs. CTO**

For a Financial CFO asking about "transformer architectures":
> "Transformer architectures are the foundation of modern AI systems like ChatGPT and Claude. For financial leaders, the key implication is cost: transformer-based models require significant compute resources, which directly affects the unit economics of AI-powered products and services. Companies investing heavily in transformer infrastructure (NVIDIA, cloud providers) are seeing this reflected in their valuations."

For a Technical CTO asking about "transformer architectures":
> "Transformer architectures use self-attention mechanisms to process sequential data in parallel rather than sequentially, enabling the scale breakthroughs behind modern LLMs. The key architectural innovation is the ability to capture long-range dependencies without recurrence. Current developments focus on efficiency improvements: sparse attention patterns, mixture-of-experts routing, and linear attention approximations that reduce the quadratic computational complexity."

### 8.4 Prompt Template with Persona Injection

```
[SYSTEM PROMPT TEMPLATE — SUMMARY GENERATION]

You are a senior intelligence analyst preparing executive briefings for
leaders in the {primaryIndustry} sector. Your audience is sophisticated,
time-constrained, and expects precision.

{personaContext.toPromptContext()}

TASK: Generate a summary of the following content.

REQUIREMENTS:
- Length: {depthPreference.summaryWordRange} words
- Tone: Professional, concise, executive-appropriate
- Frame insights through the lens of {primaryIndustry.sectorName}
- Highlight implications relevant to {primaryIndustry.subSectors}
- Use terminology appropriate for {primaryIndustry.sectorName} executives
- Depth level: {depthPreference.displayName}

SOURCE CONTENT:
{sourceContent}

OUTPUT FORMAT:
{structuredOutputSchema}
```

---

## 9. Default Presets & Smart Defaults

### 9.1 Preset Philosophy

When an executive selects their primary industry, Hermes immediately activates a curated set of defaults that make the experience feel personalized from the first content load. These presets are carefully designed by sector — not generated algorithmically — to reflect the information world each industry actually cares about.

### 9.2 Preset Categories

Each industry preset configures:

**News Sources & Priorities**
- Which RSS feeds are activated
- Which NewsAPI categories are prioritized
- Which arXiv categories are monitored
- Source priority weights for content ranking

**Market Configuration**
- Default market indexes to display
- Initial watch list companies (10-15 per industry)
- M&A relevance criteria
- Market movement alert thresholds

**Content Priorities**
- Topic weight map (which topics rank higher)
- Content type preferences (news vs. research vs. trends)
- Keyword priority list for API queries

**Notification Defaults**
- Suggested notification tier
- Breaking news thresholds calibrated to industry norms
- Default notification times

### 9.3 Selected Industry Presets

#### Technology & Software

```yaml
news_priorities:
  - AI/ML infrastructure and models
  - Enterprise software and SaaS
  - Developer tools and platforms
  - Cloud computing and infrastructure
  - Cybersecurity threats and solutions
  - Open-source developments

market_indexes:
  - symbol: "^IXIC"
    name: "NASDAQ Composite"
    note: "Primary tech index"
  - symbol: "^GSPC"
    name: "S&P 500"
    note: "Broad market context"

watch_list_companies:
  - { symbol: "NVDA", name: "NVIDIA", note: "AI chip leader" }
  - { symbol: "MSFT", name: "Microsoft", note: "Enterprise AI & cloud" }
  - { symbol: "GOOGL", name: "Alphabet", note: "AI research & cloud" }
  - { symbol: "AMZN", name: "Amazon", note: "AWS & AI services" }
  - { symbol: "META", name: "Meta Platforms", note: "AI research & social" }
  - { symbol: "AAPL", name: "Apple", note: "Consumer AI & devices" }
  - { symbol: "CRM", name: "Salesforce", note: "Enterprise AI" }
  - { symbol: "SNOW", name: "Snowflake", note: "Data infrastructure" }
  - { symbol: "PLTR", name: "Palantir", note: "AI analytics" }
  - { symbol: "NOW", name: "ServiceNow", note: "Enterprise automation" }

arxiv_categories:
  - "cs.AI"
  - "cs.LG"
  - "cs.CL"
  - "cs.CV"
  - "cs.SE"

industry_context: >
  A technology and software executive focused on AI/ML infrastructure,
  enterprise platforms, developer ecosystems, and competitive dynamics
  in the technology sector.
```

#### Healthcare & Life Sciences

```yaml
news_priorities:
  - AI in diagnostics and drug discovery
  - Digital health and telemedicine
  - FDA regulatory actions and approvals
  - Health data privacy and compliance
  - Biotech breakthroughs and clinical trials
  - Medical device innovation

market_indexes:
  - symbol: "^IXIC"
    name: "NASDAQ Composite"
    note: "Biotech-heavy index"
  - symbol: "XBI"
    name: "SPDR S&P Biotech ETF"
    note: "Biotech sector performance"

watch_list_companies:
  - { symbol: "UNH", name: "UnitedHealth", note: "Healthcare services leader" }
  - { symbol: "JNJ", name: "Johnson & Johnson", note: "Pharma & medical devices" }
  - { symbol: "LLY", name: "Eli Lilly", note: "Pharma innovation" }
  - { symbol: "PFE", name: "Pfizer", note: "Vaccines & pharma" }
  - { symbol: "ABBV", name: "AbbVie", note: "Biopharmaceuticals" }
  - { symbol: "TMO", name: "Thermo Fisher", note: "Life sciences tools" }
  - { symbol: "ISRG", name: "Intuitive Surgical", note: "Robotic surgery" }
  - { symbol: "VEEV", name: "Veeva Systems", note: "Life sciences cloud" }
  - { symbol: "TDOC", name: "Teladoc", note: "Telehealth platform" }
  - { symbol: "DOCS", name: "Doximity", note: "Digital health network" }

arxiv_categories:
  - "cs.AI"
  - "q-bio.QM"
  - "cs.LG"
  - "stat.ML"

industry_context: >
  A healthcare and life sciences executive focused on AI-driven diagnostics,
  drug discovery, regulatory compliance, digital health platforms, and the
  intersection of technology with patient outcomes.
```

#### Financial Services & FinTech

```yaml
news_priorities:
  - AI in financial services and banking
  - Cryptocurrency and blockchain developments
  - Regulatory changes (SEC, FDIC, CFPB)
  - Payment innovation and digital wallets
  - Risk management and fraud detection
  - InsurTech and wealth management technology

market_indexes:
  - symbol: "^GSPC"
    name: "S&P 500"
    note: "Broad market benchmark"
  - symbol: "^DJI"
    name: "Dow Jones Industrial"
    note: "Blue-chip indicator"
  - symbol: "XLF"
    name: "Financial Select Sector SPDR"
    note: "Financial sector performance"

watch_list_companies:
  - { symbol: "JPM", name: "JPMorgan Chase", note: "Banking & AI investment" }
  - { symbol: "GS", name: "Goldman Sachs", note: "Investment banking & tech" }
  - { symbol: "V", name: "Visa", note: "Payments infrastructure" }
  - { symbol: "MA", name: "Mastercard", note: "Payments & fraud AI" }
  - { symbol: "SQ", name: "Block", note: "FinTech payments" }
  - { symbol: "PYPL", name: "PayPal", note: "Digital payments" }
  - { symbol: "COIN", name: "Coinbase", note: "Crypto exchange" }
  - { symbol: "SOFI", name: "SoFi", note: "Digital banking" }
  - { symbol: "AFRM", name: "Affirm", note: "BNPL & lending" }
  - { symbol: "BLK", name: "BlackRock", note: "Asset management & AI" }

arxiv_categories:
  - "q-fin.CP"
  - "q-fin.ST"
  - "cs.AI"
  - "cs.CR"

industry_context: >
  A financial services executive focused on AI-driven risk management,
  payment innovation, regulatory compliance, market dynamics, and the
  competitive landscape of traditional finance versus fintech disruptors.
```

### 9.4 Preset Application Logic

```swift
func applyPresets(for persona: UserPersona) {
    guard let industry = persona.primaryIndustry else { return }

    let taxonomy = TaxonomyService.shared.currentTaxonomy
    guard let sector = taxonomy.sectors.first(where: { $0.id == industry.sectorId }) else { return }
    let preset = sector.preset

    // Apply market presets
    for index in preset.suggestedIndexes {
        let item = WatchListItem(
            symbol: index.symbol,
            name: index.name,
            type: .index,
            source: .preset,
            relevanceNote: index.relevanceNote
        )
        persona.watchListItems.append(item)
    }

    for company in preset.suggestedCompanies {
        let item = WatchListItem(
            symbol: company.symbol,
            name: company.name,
            type: .stock,
            source: .preset,
            relevanceNote: company.relevanceNote
        )
        persona.watchListItems.append(item)
    }

    // Apply content priorities as initial topic affinities
    for (topic, weight) in preset.topicPriorities {
        let affinity = TopicAffinity(
            id: topic,
            displayName: topic,
            weight: weight,
            signalCount: 0,
            lastSignalDate: .now,
            source: .onboarding
        )
        persona.topicAffinities.append(affinity)
    }

    // Apply notification defaults
    persona.notificationTier = preset.suggestedNotificationTier

    // Store industry context for prompt injection
    persona.industryContextDescription = preset.industryContext
}
```

---

## 10. Content Relevance Scoring

### 10.1 Scoring Overview

Content relevance scoring determines how content ranks within each view. The persona model is the primary input — content that aligns with the executive's industry, interests, and behavioral patterns scores higher and surfaces more prominently.

### 10.2 Relevance Score Formula

```
RelevanceScore = (IndustryMatch × 0.35) + (InterestMatch × 0.20) +
                 (AffinityMatch × 0.20) + (SourceQuality × 0.15) +
                 (RecencyBoost × 0.10)
```

**IndustryMatch (0.0 - 1.0):** How closely the content's topics align with the executive's primary industry and sub-sectors.

```swift
func calculateIndustryMatch(content: ContentItem, persona: UserPersona) -> Double {
    let primaryKeywords = Set(persona.primaryIndustry.keywords)
    let contentTopics = Set(content.topics + content.categories)

    let overlap = primaryKeywords.intersection(contentTopics)
    guard !primaryKeywords.isEmpty else { return 0.5 }

    let baseMatch = Double(overlap.count) / Double(primaryKeywords.count)

    // Boost for sub-sector alignment
    let subSectorBoost: Double
    if let matchedSubSector = persona.primaryIndustry.subSectors.first(where: {
        contentTopics.contains($0.id) || contentTopics.contains($0.name.lowercased())
    }) {
        subSectorBoost = matchedSubSector.weight * 0.3
    } else {
        subSectorBoost = 0
    }

    return min(1.0, baseMatch + subSectorBoost)
}
```

**InterestMatch (0.0 - 1.0):** Alignment with secondary interests and cross-sector tags.

**AffinityMatch (0.0 - 1.0):** Alignment with learned topic affinities from behavioral signals.

**SourceQuality (0.0 - 1.0):** Based on the content quality scoring system defined in the Content Strategy document.

**RecencyBoost (0.0 - 1.0):** Freshness factor — newer content receives a time-decay boost.

### 10.3 Diversity Preservation

To prevent filter bubbles, the ranking system enforces content diversity:

```swift
struct ContentRanker {
    let diversityFloor: Double = 0.15  // 15% minimum non-primary content

    func rankContent(_ items: [ContentItem], persona: UserPersona) -> [RankedContent] {
        // Calculate relevance scores
        var ranked = items.map { item in
            RankedContent(
                content: item,
                relevanceScore: calculateRelevance(item, persona: persona),
                isPrimaryIndustry: isInPrimaryIndustry(item, persona: persona)
            )
        }

        // Sort by relevance
        ranked.sort(by: { $0.relevanceScore > $1.relevanceScore })

        // Enforce diversity floor
        let totalCount = ranked.count
        let nonPrimaryCount = ranked.filter { !$0.isPrimaryIndustry }.count
        let currentDiversity = Double(nonPrimaryCount) / Double(totalCount)

        if currentDiversity < diversityFloor {
            // Promote diverse content to meet floor
            ranked = promoteDiverseContent(ranked, targetDiversity: diversityFloor)
        }

        return ranked
    }
}
```

---

## 11. Personalization Across Views

### 11.1 Home View Personalization

| Element | Personalization Effect |
|---------|----------------------|
| Morning Briefing | Content weighted 60% primary industry, 25% secondary interests, 15% diverse |
| Featured Intelligence | Highest-scoring item per persona relevance |
| Top Reads | Ranked by persona-weighted relevance score |
| Market Snapshot | Shows indexes and companies from persona's watch list |
| Trend Spotlight | Trends most relevant to persona's industry and interests |
| On This Day | Historical events relevant to persona's sector (when available) |

### 11.2 News View Personalization

| Element | Personalization Effect |
|---------|----------------------|
| Content ranking | Persona relevance score determines display order within date groups |
| Category defaults | Categories activated based on industry preset |
| Enrichment framing | Summaries and insights contextualized to persona's industry |
| Learn More depth | Explainers calibrated to persona's expected expertise |
| Suggested Actions | Actions reference persona-relevant markets, companies, and topics |

### 11.3 Markets View Personalization

| Element | Personalization Effect |
|---------|----------------------|
| Default indexes | Pre-populated from industry preset |
| Stock display | Industry-relevant companies surfaced first |
| Company analysis | AI-generated analysis framed for persona's industry context |
| M&A relevance | Deals ranked by relevance to persona's sectors |
| Watch list | Pre-populated from preset, user-customizable |

### 11.4 Reports View Personalization

| Element | Personalization Effect |
|---------|----------------------|
| Suggested topics | Generated from persona's industry context and recent interests |
| Report generation | Reports framed through persona's industry lens |
| Source prioritization | Sources relevant to persona's sectors prioritized in reports |
| Suggested reading | Follow-up reading recommendations aligned to persona |

### 11.5 Trends View Personalization

| Element | Personalization Effect |
|---------|----------------------|
| Content ranking | Trends relevant to persona's industries surface first |
| Product launches | AI products relevant to persona's sector highlighted |
| Research highlights | Research in persona-relevant arXiv categories prioritized |
| Multimedia | Videos and podcasts filtered for persona relevance |

---

## 12. Settings & Preference Management

### 12.1 Settings Architecture

Settings in Hermes are organized into logical sections that map to the personalization model:

```
Settings
├── Profile
│   ├── Primary Industry (change triggers reconfiguration)
│   ├── Secondary Interests (add/remove industries)
│   ├── Cross-Sector Tags (toggle tags)
│   └── Sub-Sector Refinement (adjust within primary)
│
├── Intelligence Preferences
│   ├── Default Depth (Brief / Standard / Deep)
│   ├── Content Diversity Level (slider: focused ↔ diverse)
│   └── Learn More Expertise Level (General / Technical / Expert)
│
├── Notifications
│   ├── Notification Tier (Minimal / Standard / Active / Custom)
│   ├── Morning Briefing Time
│   ├── Midday Update Time
│   ├── Evening Horizon Time
│   ├── Breaking News Alerts (toggle + thresholds)
│   └── Sound & Haptic Preferences
│
├── Voice Briefing
│   ├── Enable/Disable
│   ├── Voice Selection
│   ├── Playback Speed
│   └── Content Scope (briefing only / all content)
│
├── API Configuration
│   ├── Anthropic API Key (status, change, validate)
│   └── Usage Statistics (token count, estimated cost)
│
├── Data & Privacy
│   ├── View Stored Preferences
│   ├── Export My Data
│   ├── Reset Personalization (clear learned patterns)
│   ├── Reset All Preferences (return to onboarding)
│   └── Delete All Data
│
└── About
    ├── Content Quality Scoring Methodology
    ├── How Personalization Works
    ├── Privacy Policy
    ├── Terms of Service
    └── Version & Acknowledgments
```

### 12.2 Industry Change Flow

When an executive changes their primary industry, the impact is significant:

```swift
func changePrimaryIndustry(to newIndustry: Sector, persona: UserPersona) async {
    // 1. Confirm with user (this is a major change)
    // UI presents: "Changing your primary industry will reconfigure your
    //               Hermes experience. Your learned preferences and saved
    //               content will be preserved."

    // 2. Move old primary to secondary interests (preserves some context)
    let oldPrimary = persona.primaryIndustry
    persona.secondaryInterests.append(oldPrimary)

    // 3. Set new primary
    persona.primaryIndustry = IndustrySelection(
        sectorId: newIndustry.id,
        sectorName: newIndustry.name,
        subSectors: newIndustry.subSectors.map {
            IndustrySelection.SubSector(id: $0.id, name: $0.name, weight: $0.defaultWeight)
        },
        crossSectorTags: persona.primaryIndustry.crossSectorTags
    )

    // 4. Apply new presets (additive — doesn't remove existing watch list items)
    applyPresets(for: persona)

    // 5. Recalculate affinities with new industry weighting
    let updatedAffinities = await personalizationEngine.recalculateAffinities(
        signals: persona.interactionSignals,
        currentAffinities: persona.topicAffinities,
        persona: persona
    )
    persona.topicAffinities = updatedAffinities

    // 6. Trigger content refresh with new persona context
    await contentService.refreshAllContent(persona: persona)
}
```

### 12.3 Preference Reset Options

**Reset Personalization (Soft Reset)**
- Clears all learned behavioral patterns (Layer 3)
- Preserves onboarding selections and explicit preferences (Layers 1 & 2)
- Preserves saved content and collections
- Re-applies industry presets
- Use case: "Hermes is surfacing irrelevant content — let me start fresh without re-onboarding"

**Reset All Preferences (Hard Reset)**
- Clears all personalization data (all layers)
- Returns user to onboarding flow
- Preserves saved content and collections
- Use case: "My role has fundamentally changed — I need to reconfigure entirely"

**Delete All Data (Complete Wipe)**
- Removes all app data including saved content, collections, and cache
- Returns app to first-launch state
- Use case: "I'm done with Hermes" or "I want to start completely fresh"

---

## 13. Privacy & Data Residency

### 13.1 Privacy Architecture for Personalization

All personalization data adheres to the privacy architecture established in the Foundation Vision:

| Data | Resides | Transmitted | User Control |
|------|---------|------------|--------------|
| Primary industry | On-device (SwiftData) | As context in Claude prompts (anonymized) | Edit in Settings |
| Secondary interests | On-device (SwiftData) | As context in Claude prompts (anonymized) | Edit in Settings |
| Sub-sector selections | On-device (SwiftData) | As context in Claude prompts (anonymized) | Edit in Settings |
| Cross-sector tags | On-device (SwiftData) | As context in Claude prompts (anonymized) | Edit in Settings |
| Interaction signals | On-device (SwiftData) | Never transmitted | View, reset in Settings |
| Topic affinities | On-device (SwiftData) | Never transmitted | View, reset in Settings |
| Time/depth patterns | On-device (SwiftData) | Never transmitted | View, reset in Settings |
| Watch list | On-device (SwiftData) | Company symbols sent to market APIs | Edit directly |
| Notification preferences | On-device (UserDefaults) | Never transmitted | Edit in Settings |
| API key | On-device (Keychain) | Sent only to Anthropic API | Edit in Settings |

### 13.2 Anonymization in API Calls

When persona context is included in Claude API calls, it follows strict anonymization:

**Included:** Industry sector, sub-sectors, interest areas, depth preference, topic keywords
**Never included:** User name, email, company name, location, device identifiers, IP address

**Example of anonymized context in a Claude prompt:**
```
USER CONTEXT:
Primary Industry: Healthcare & Life Sciences (Focus: Digital Health, Biotechnology)
Also Monitors: Financial Services, Technology & Software
Recent Interests: AI diagnostics, drug discovery, FDA regulation, telehealth
Information Depth: Standard
```

This provides Claude with sufficient context to personalize output without any ability to identify the specific individual.

### 13.3 Data Export

Users can export their personalization data in a human-readable JSON format:

```swift
func exportPersonalizationData(persona: UserPersona) -> Data {
    let export = PersonalizationExport(
        exportDate: .now,
        primaryIndustry: persona.primaryIndustry,
        secondaryInterests: persona.secondaryInterests,
        topicAffinities: persona.topicAffinities,
        preferences: PreferencesExport(
            depth: persona.preferredDepth,
            notifications: persona.notificationTier,
            briefingTimes: BriefingTimesExport(
                morning: persona.morningBriefingTime,
                midday: persona.middayUpdateTime,
                evening: persona.eveningHorizonTime
            )
        ),
        interactionSummary: InteractionSummaryExport(
            totalSignals: persona.interactionSignals.count,
            signalsByType: countSignalsByType(persona.interactionSignals),
            dateRange: signalDateRange(persona.interactionSignals)
        )
    )

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    encoder.dateEncodingStrategy = .iso8601
    return try! encoder.encode(export)
}
```

---

## 14. Taxonomy Evolution & Server-Side Updates

### 14.1 Update Architecture

The industry taxonomy is designed as a living system that evolves as AI reshapes industries. Updates are delivered without requiring app releases.

```
┌─────────────────────────────────────────────────────────┐
│              TAXONOMY UPDATE FLOW                        │
├─────────────────────────────────────────────────────────┤
│                                                         │
│  Server: taxonomy.json (versioned)                      │
│           │                                             │
│           ▼                                             │
│  App checks for update on launch + every 24 hours       │
│           │                                             │
│           ▼                                             │
│  Compare server version vs. local version               │
│           │                                             │
│     ┌─────┴─────┐                                       │
│     │           │                                       │
│  Same         Newer                                     │
│  version      version                                   │
│     │           │                                       │
│  No action    Download new taxonomy                     │
│                 │                                       │
│                 ▼                                       │
│           Validate schema                               │
│                 │                                       │
│                 ▼                                       │
│           Merge with user data                          │
│           (preserve selections, add new sectors)        │
│                 │                                       │
│                 ▼                                       │
│           Update local cache                            │
│                 │                                       │
│                 ▼                                       │
│           Notify user of new options (optional)         │
│                                                         │
└─────────────────────────────────────────────────────────┘
```

### 14.2 Merge Strategy

When the taxonomy updates, existing user selections must be preserved:

```swift
func mergeTaxonomyUpdate(
    newTaxonomy: IndustryTaxonomy,
    persona: UserPersona,
    currentTaxonomy: IndustryTaxonomy
) {
    // 1. Preserve all existing selections
    // User's primary industry and secondary interests remain unchanged

    // 2. Handle renamed sectors
    for mapping in newTaxonomy.renamedSectors {
        if persona.primaryIndustry.sectorId == mapping.oldId {
            persona.primaryIndustry.sectorId = mapping.newId
            persona.primaryIndustry.sectorName = mapping.newName
        }
        // Same for secondary interests
    }

    // 3. Handle new sub-sectors within existing selections
    for sector in newTaxonomy.sectors {
        if sector.id == persona.primaryIndustry.sectorId {
            let existingSubSectorIds = Set(persona.primaryIndustry.subSectors.map(\.id))
            for newSubSector in sector.subSectors where !existingSubSectorIds.contains(newSubSector.id) {
                // New sub-sector — add as selected with default weight
                persona.primaryIndustry.subSectors.append(
                    IndustrySelection.SubSector(
                        id: newSubSector.id,
                        name: newSubSector.name,
                        weight: newSubSector.defaultWeight
                    )
                )
            }
        }
    }

    // 4. Handle removed sectors (rare)
    // If a sector the user selected is removed, keep it as a legacy selection
    // until the user actively changes their preferences

    // 5. New sectors are available for selection in Settings
    // User is notified: "New industries available in Hermes"

    // 6. Update local taxonomy cache
    TaxonomyCache.save(newTaxonomy)
}
```

### 14.3 Backward Compatibility

- New taxonomy versions must include all sectors from previous versions (or explicit rename mappings)
- Removed sectors are marked as `deprecated`, not deleted, until all users have migrated
- Minimum app version field prevents incompatible taxonomies from loading on old app versions
- Schema validation prevents malformed taxonomy updates from corrupting user data

---

## 15. Testing & Validation Strategy

### 15.1 Onboarding Testing

| Test Category | Test Cases |
|--------------|------------|
| **Flow Completion** | Complete onboarding with all steps; skip optional steps; back navigation through all steps |
| **Industry Selection** | Select each of the 15 industries; verify presets applied correctly |
| **Sub-sector Refinement** | Toggle sub-sectors on/off; verify minimum one remains |
| **Secondary Interests** | Select 0, 1, 5, and all 14 secondary interests |
| **API Key Validation** | Valid key; invalid key; malformed key; empty key; network failure during validation |
| **Data Persistence** | Kill app during onboarding, verify state on relaunch |
| **Accessibility** | Full VoiceOver walkthrough; Dynamic Type at all sizes; Reduce Motion |

### 15.2 Personalization Engine Testing

| Test Category | Test Cases |
|--------------|------------|
| **Affinity Calculation** | Known signals produce expected affinity weights |
| **Time Decay** | Old signals produce lower weights than recent signals |
| **Diversity Floor** | Content ranking never drops below 15% non-primary content |
| **Signal Recording** | All interaction types generate correct signals |
| **Pattern Analysis** | Simulated usage patterns produce expected depth/time patterns |
| **Negative Signals** | Ignored content produces appropriate negative weight |
| **Preset Application** | Each industry preset configures correct defaults |

### 15.3 Persona Context Testing

| Test Category | Test Cases |
|--------------|------------|
| **Prompt Injection** | Persona context appears correctly in Claude prompts |
| **Anonymization** | No PII in any transmitted persona context |
| **Depth Calibration** | Content at each depth level matches word count ranges |
| **Industry Framing** | Same content produces different insights for different personas |
| **Cross-Persona Consistency** | Same content quality regardless of persona |

### 15.4 Taxonomy Testing

| Test Category | Test Cases |
|--------------|------------|
| **Update Merge** | New taxonomy merges correctly with existing selections |
| **Rename Handling** | Renamed sectors preserve user selections |
| **New Sectors** | New sectors become available without disrupting existing |
| **Schema Validation** | Malformed taxonomy rejected gracefully |
| **Offline Behavior** | Taxonomy check fails gracefully when offline |

### 15.5 Test Persona Profiles

For development and testing, four reference personas are defined:

**Test Persona 1: Sarah Chen — Strategic CEO, Healthcare**
```
Primary: Healthcare & Life Sciences (Digital Health, Biotechnology)
Secondary: Technology & Software, Financial Services
Cross-Sector: AI Ethics & Governance, Data Privacy & Security
Depth: Standard
Behavior: Morning reader, saves frequently, generates weekly reports
```

**Test Persona 2: Marcus Williams — CTO, Financial Services**
```
Primary: Financial Services & FinTech (Payments, Risk Management)
Secondary: Technology & Software, Legal & RegTech
Cross-Sector: Data Privacy & Security, Digital Transformation
Depth: Deep
Behavior: Multiple daily sessions, heavy Learn More usage, deep reader
```

**Test Persona 3: Elena Rodriguez — CFO, Manufacturing**
```
Primary: Manufacturing & Industrial (Automotive, Robotics)
Secondary: Energy & Sustainability, Transportation & Logistics
Cross-Sector: Sustainability & ESG, Emerging Markets
Depth: Brief
Behavior: Quick morning scan, market-focused, saves for board prep
```

**Test Persona 4: James Park — CPO, Media & Entertainment**
```
Primary: Media & Entertainment (Streaming, Gaming)
Secondary: Technology & Software, Retail & Consumer
Cross-Sector: Startup Ecosystem, Digital Transformation
Depth: Standard
Behavior: Trends-heavy, multimedia engagement, shares frequently
```

---

## 16. Performance Considerations

### 16.1 Onboarding Performance

| Operation | Target | Approach |
|-----------|--------|----------|
| Screen transitions | <300ms | Pre-loaded views, matched geometry transitions |
| Industry grid render | <100ms | Lazy grid with pre-rendered cell content |
| API key validation | <3s | Lightweight validation call with timeout |
| Preset application | <500ms | Presets embedded in taxonomy (no API calls) |
| Initial content fetch | <10s | Background fetch with progressive UI loading |

### 16.2 Personalization Engine Performance

| Operation | Target | Approach |
|-----------|--------|----------|
| Signal recording | <10ms | Async write, never blocks UI |
| Relevance scoring (per item) | <5ms | Efficient keyword matching, cached weights |
| Ranking 100 items | <200ms | Parallel scoring, sorted merge |
| Affinity recalculation | <2s | Daily batch, background thread |
| Persona context generation | <1ms | Cached, regenerated on persona change |

### 16.3 Storage Footprint

| Data | Estimated Size | Growth Rate |
|------|---------------|-------------|
| Persona model | ~2 KB | Stable |
| Industry presets | ~50 KB per industry | Stable |
| Taxonomy cache | ~100 KB | Minor updates |
| Interaction signals (90 days) | ~500 KB for active user | Pruned quarterly |
| Topic affinities | ~10 KB | Stable after initial learning |
| Total personalization data | ~700 KB typical | Bounded by retention policy |

---

## Appendix A: Complete Industry Taxonomy

### A.1 Full Sector Definitions

| # | Sector | Sub-Sectors | SF Symbol |
|---|--------|-------------|-----------|
| 1 | Technology & Software | AI/ML Infrastructure, Enterprise SaaS, Developer Tools, Cloud Computing, Cybersecurity | `desktopcomputer` |
| 2 | Financial Services & FinTech | Banking, Investment Management, Insurance, Payments, Risk & Compliance | `banknote` |
| 3 | Healthcare & Life Sciences | Pharmaceuticals, Biotechnology, Medical Devices, Digital Health, Clinical Research | `heart.text.square` |
| 4 | Energy & Sustainability | Renewable Energy, Oil & Gas, Utilities, CleanTech, Carbon Technology | `bolt.fill` |
| 5 | Manufacturing & Industrial | Automotive, Aerospace Components, Semiconductors, Industrial Automation, Robotics | `gearshape.2` |
| 6 | Retail & Consumer | E-Commerce, Consumer Brands, Supply Chain, Retail Technology, D2C | `cart` |
| 7 | Media & Entertainment | Streaming, Gaming, Publishing, Advertising Technology, Content Creation | `play.rectangle` |
| 8 | Telecommunications | Wireless Networks, Broadband, Network Infrastructure, 5G/6G, Satellite | `antenna.radiowaves.left.and.right` |
| 9 | Transportation & Logistics | Autonomous Vehicles, Shipping, Aviation, Mobility Services, Supply Chain | `car` |
| 10 | Agriculture & Food Technology | Precision Agriculture, Food Processing, AgriTech, Sustainability, Vertical Farming | `leaf` |
| 11 | Education & EdTech | Higher Education, K-12, Corporate Training, Learning Platforms, Credentialing | `book` |
| 12 | Government & Public Sector | Defense Technology, Intelligence, Civic Technology, Regulatory Technology, Policy | `building.columns` |
| 13 | Real Estate & PropTech | Commercial Real Estate, Residential, Property Technology, Smart Buildings, Construction Tech | `building.2` |
| 14 | Legal & RegTech | Legal Technology, Regulatory Compliance, Contract Intelligence, IP Management | `text.book.closed` |
| 15 | Aerospace & Defense | Space Technology, Defense Systems, Satellite Systems, Drone Technology, Space Commerce | `airplane` |

### A.2 Cross-Sector Tags

| Tag | Description | Relevant Sectors |
|-----|-------------|-----------------|
| AI Ethics & Governance | Responsible AI, bias, fairness, regulation | All sectors |
| Data Privacy & Security | GDPR, CCPA, data protection, cybersecurity | All sectors |
| Sustainability & ESG | Environmental, social, governance metrics | Energy, Manufacturing, Finance, Agriculture |
| Digital Transformation | Legacy modernization, digital adoption | All sectors |
| Emerging Markets | Developing economies, new market entry | Finance, Retail, Telecom, Agriculture |
| Startup Ecosystem | VC funding, incubators, emerging companies | Technology, Finance, Healthcare |

---

## Appendix B: Preset Configurations per Industry

### B.1 Complete Preset Table

| Industry | Key Indexes | arXiv Categories | Breaking News Threshold | Suggested Notification Tier |
|----------|-------------|-----------------|------------------------|---------------------------|
| Technology & Software | NASDAQ, S&P 500 | cs.AI, cs.LG, cs.CL, cs.CV, cs.SE | Market: ±3%, M&A: $1B | Active |
| Financial Services | S&P 500, Dow Jones, XLF | q-fin.CP, q-fin.ST, cs.AI, cs.CR | Market: ±2%, M&A: $5B | Active |
| Healthcare & Life Sciences | NASDAQ, XBI | cs.AI, q-bio.QM, cs.LG, stat.ML | Market: ±3%, M&A: $2B | Standard |
| Energy & Sustainability | S&P 500, XLE | cs.AI, physics.ao-ph, cs.SY | Market: ±3%, M&A: $3B | Standard |
| Manufacturing & Industrial | Dow Jones, XLI | cs.RO, cs.AI, cs.SY, cs.CE | Market: ±2%, M&A: $2B | Standard |
| Retail & Consumer | S&P 500, XLY | cs.AI, cs.IR, cs.CL | Market: ±3%, M&A: $1B | Standard |
| Media & Entertainment | NASDAQ, XLC | cs.AI, cs.MM, cs.CL, cs.CV | Market: ±3%, M&A: $1B | Active |
| Telecommunications | S&P 500, XLC | cs.NI, cs.AI, cs.DC | Market: ±2%, M&A: $5B | Standard |
| Transportation & Logistics | Dow Jones, XLI, IYT | cs.RO, cs.AI, cs.SY | Market: ±3%, M&A: $2B | Standard |
| Agriculture & Food Technology | S&P 500, DBA | cs.AI, q-bio.QM, cs.CV | Market: ±3%, M&A: $500M | Minimal |
| Education & EdTech | NASDAQ | cs.AI, cs.CY, cs.CL | Market: ±3%, M&A: $500M | Minimal |
| Government & Public Sector | S&P 500, Dow Jones | cs.AI, cs.CR, cs.CY | Market: ±2%, M&A: $1B | Minimal |
| Real Estate & PropTech | S&P 500, XLRE | cs.AI, cs.SY | Market: ±2%, M&A: $1B | Standard |
| Legal & RegTech | S&P 500 | cs.AI, cs.CL, cs.CY | Market: ±3%, M&A: $500M | Minimal |
| Aerospace & Defense | S&P 500, XAR, ITA | cs.AI, cs.RO, astro-ph | Market: ±2%, M&A: $2B | Standard |

### B.2 Watch List Companies Per Industry (Top 5)

| Industry | Company 1 | Company 2 | Company 3 | Company 4 | Company 5 |
|----------|-----------|-----------|-----------|-----------|-----------|
| Technology | NVDA | MSFT | GOOGL | AMZN | META |
| Financial Services | JPM | GS | V | MA | BLK |
| Healthcare | UNH | JNJ | LLY | PFE | ISRG |
| Energy | XOM | NEE | ENPH | FSLR | OXY |
| Manufacturing | CAT | DE | HON | ABB | ROK |
| Retail | AMZN | WMT | COST | SHOP | NKE |
| Media | DIS | NFLX | GOOGL | RBLX | SPOT |
| Telecom | T | VZ | TMUS | AMT | CCI |
| Transportation | UPS | FDX | UBER | DAL | TSLA |
| Agriculture | DE | ADM | CTVA | FMC | AGFY |
| Education | CHGG | DUOL | COUR | LRN | TWOU |
| Government | PLTR | LMT | RTX | BAH | LDOS |
| Real Estate | PLD | AMT | SPG | EQIX | DLR |
| Legal | LEGALZOOM | — | — | — | — |
| Aerospace | BA | LMT | RTX | NOC | RKLB |

---

## Appendix C: Persona Context Prompt Templates

### C.1 Summary Generation Context

```
You are Hermes, an AI intelligence analyst preparing executive briefings.

USER CONTEXT:
Primary Industry: {persona.primaryIndustry.sectorName}
Sub-Sector Focus: {persona.primaryIndustry.subSectors.names.joined(", ")}
Also Monitors: {persona.secondaryInterests.names.joined(", ")}
Recent Focus Areas: {persona.topAffinities.top5.names.joined(", ")}
Depth Preference: {persona.preferredDepth.displayName}

Frame all analysis through the perspective of a senior executive in
{persona.primaryIndustry.sectorName}. Highlight implications specific to
{persona.primaryIndustry.subSectors.first.name} when relevant.
```

### C.2 Morning Briefing Context

```
You are composing a morning intelligence briefing for a
{persona.primaryIndustry.sectorName} executive.

USER CONTEXT:
{persona.personaContext.toPromptContext()}

BRIEFING REQUIREMENTS:
- Lead with the single most significant development for this executive
- Include 3-5 additional items spanning their industry and monitored sectors
- Market summary relevant to their watch list
- One forward-looking item relevant to their sector
- Total length: 500-800 words
- Tone: Authoritative, concise, executive-appropriate
```

### C.3 Learn More Explainer Context

```
You are providing a contextual explanation for a
{persona.primaryIndustry.sectorName} executive.

USER CONTEXT:
{persona.personaContext.toPromptContext()}

The user encountered the term "{tappedTerm}" while reading about
"{parentContentTitle}" and wants to understand it better.

REQUIREMENTS:
- Length: 100-200 words
- Calibrate technical depth for a {persona.primaryIndustry.sectorName} executive
- Connect the concept to the user's industry when possible
- Highlight any business or strategic implications
- Use clear, professional language
```

---

## Appendix D: Personalization Signal Weights

### D.1 Signal Weight Table

| Signal Type | Base Weight | Time Decay Half-Life | Notes |
|------------|-------------|---------------------|-------|
| `viewed` | 1.0 | 7 days | Content was expanded/tapped |
| `read` | 2.0 | 14 days | Dwell time >10 seconds |
| `deepRead` | 3.0 | 21 days | Dwell time >30 seconds |
| `saved` | 4.0 | 30 days | Explicit save action |
| `shared` | 5.0 | 30 days | Shared via share sheet |
| `learnMoreTapped` | 3.0 | 14 days | Intelligence loop activated |
| `reportGenerated` | 5.0 | 30 days | Full report on topic |
| `watchlistAdd` | 4.0 | 60 days | Added company to watch list |
| `watchlistRemove` | -3.0 | 7 days | Removed company from watch list |
| `ignored` | -0.5 | 3 days | Visible but not engaged |

### D.2 Decay Function

```
decayedWeight = baseWeight × e^(-λ × ageInDays)

Where λ = ln(2) / halfLife

Examples:
- viewed signal, 7 days old:  1.0 × e^(-0.099 × 7)  = 0.50 (half weight)
- saved signal, 14 days old:  4.0 × e^(-0.023 × 14) = 2.88 (still strong)
- ignored signal, 5 days old: -0.5 × e^(-0.231 × 5) = -0.16 (nearly gone)
```

### D.3 Affinity Normalization

After computing raw affinity scores from weighted signals:

```
normalizedAffinity = rawAffinity / maxRawAffinity

Result range: 0.0 to 1.0
Minimum threshold: 0.05 (below this, affinity is removed)
Maximum retained: 100 topic affinities
```

---

*This document defines the personalization engine that transforms Hermes from a generic intelligence application into each executive's trusted advisor. Every interaction, from the first onboarding tap to the thousandth morning briefing, is shaped by the persona model specified here.*

*Document Version: 1.0*
*Date: February 2026*
*Status: Draft — Derived from Foundation Vision v1.0*
