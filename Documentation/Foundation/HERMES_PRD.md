# Hermes — Product Requirements Document

**Document Type:** Product Requirements Document (PRD)
**Version:** 1.0
**Date:** February 2026
**Status:** Draft — Derived from Foundation Vision v1.0
**Parent Document:** HERMES_FOUNDATION_VISION.md
**Classification:** Implementation Reference — Defines what Hermes must do and how success is measured

---

> *"Requirements are not merely what the system does. They are what the system is."*

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Product Overview](#2-product-overview)
3. [User Personas & Stories](#3-user-personas--stories)
4. [Prioritization Framework](#4-prioritization-framework)
5. [Functional Requirements — Onboarding & Personalization](#5-functional-requirements--onboarding--personalization)
6. [Functional Requirements — Home View](#6-functional-requirements--home-view)
7. [Functional Requirements — News View](#7-functional-requirements--news-view)
8. [Functional Requirements — Report Generation View](#8-functional-requirements--report-generation-view)
9. [Functional Requirements — Markets View](#9-functional-requirements--markets-view)
10. [Functional Requirements — Trends View](#10-functional-requirements--trends-view)
11. [Functional Requirements — Signature Features](#11-functional-requirements--signature-features)
12. [Functional Requirements — AI Intelligence Layer](#12-functional-requirements--ai-intelligence-layer)
13. [Functional Requirements — Notifications](#13-functional-requirements--notifications)
14. [Functional Requirements — Offline & Caching](#14-functional-requirements--offline--caching)
15. [Functional Requirements — Settings & User Management](#15-functional-requirements--settings--user-management)
16. [Functional Requirements — Apple Ecosystem Integrations](#16-functional-requirements--apple-ecosystem-integrations)
17. [Non-Functional Requirements](#17-non-functional-requirements)
18. [Data Requirements](#18-data-requirements)
19. [Privacy & Security Requirements](#19-privacy--security-requirements)
20. [Accessibility Requirements](#20-accessibility-requirements)
21. [Success Metrics & Measurement](#21-success-metrics--measurement)
22. [Constraints & Assumptions](#22-constraints--assumptions)
23. [Out of Scope](#23-out-of-scope)
24. [Dependencies](#24-dependencies)
25. [Risks & Mitigations](#25-risks--mitigations)
26. [Appendix A: Requirement Traceability Matrix](#appendix-a-requirement-traceability-matrix)
27. [Appendix B: Acceptance Criteria Glossary](#appendix-b-acceptance-criteria-glossary)

---

## 1. Purpose & Scope

### 1.1 Document Purpose

This Product Requirements Document translates the strategic vision established in the Hermes Foundation Vision into concrete, implementable, and testable requirements. Every requirement in this document traces back to a vision statement, design principle, or architectural decision in the Foundation Vision.

This document answers the question: **"What exactly must Hermes do, and how do we know it's done correctly?"**

### 1.2 Document Scope

This PRD covers the complete Hermes V1 release, encompassing both V1 Core and V1 Complete internal phases. Requirements are tagged with their phase assignment to support incremental development and verification.

Phase tags used throughout:

| Tag | Meaning |
|-----|---------|
| **[V1-CORE]** | Required for V1 Core — essential functionality |
| **[V1-COMPLETE]** | Required for V1 Complete — polish and secondary features |
| **[V2]** | Deferred to V2 — documented for architectural consideration |

### 1.3 Audience

This document serves developers, designers, QA engineers, and AI partners implementing Hermes. It is designed to be:

- **Precise** — each requirement is specific enough to implement without ambiguity
- **Testable** — each requirement has acceptance criteria that define "done"
- **Traceable** — each requirement links to its origin in the Foundation Vision
- **Prioritized** — each requirement is tagged for its build phase

### 1.4 Conventions

Requirements follow this format throughout:

> **REQ-[AREA]-[NUMBER]:** [Requirement statement]
> **Phase:** [V1-CORE | V1-COMPLETE | V2]
> **Priority:** [Must | Should | Could]
> **Acceptance Criteria:**
> - AC1: [Testable criterion]
> - AC2: [Testable criterion]
> **Traces to:** [Foundation Vision section reference]

---

## 2. Product Overview

### 2.1 Product Definition

Hermes is an AI-powered iOS application that transforms the fragmented landscape of AI and technology intelligence into a personalized, executive-grade briefing experience. It serves C-suite leaders who need clarity over volume — signal over noise — delivered through a premium mobile experience worthy of the executives it serves.

### 2.2 Core Product Capabilities

Hermes provides five primary capabilities:

1. **Intelligent Curation** — AI-driven content filtering, ranking, and personalization across news, markets, research, and trends
2. **Contextual Enrichment** — AI-generated summaries, insights, takeaways, actions, and explainers that transform raw content into executive intelligence
3. **Persona-Driven Personalization** — Industry and role-specific content adaptation driven by onboarding and progressive learning
4. **On-Demand Intelligence** — Report generation powered by Claude for any AI or technology topic
5. **Premium Craft** — Hermès-level design quality with purposeful animation, intuitive navigation, and thoughtful micro-interactions

### 2.3 Target Platform

- **Primary:** iOS (iPhone)
- **Minimum Deployment Target:** iOS 17.0
- **Recommended Target:** iOS 18.0+
- **Device Support:** All iPhone models supporting the minimum deployment target
- **iPad Support:** Adaptive layout (V1 Complete consideration, V2 dedicated optimization)

### 2.4 Technology Stack Summary

| Component | Technology |
|-----------|------------|
| UI Framework | SwiftUI |
| Persistence | SwiftData |
| Concurrency | Swift Concurrency (async/await, actors) |
| AI Intelligence | Anthropic Claude API |
| Language | Swift 6 |
| Networking | URLSession with async/await |
| Local Storage | SwiftData + FileManager for cache |

---

## 3. User Personas & Stories

### 3.1 Persona Definitions

**Persona 1: The Strategic CEO — "Sarah"**

| Attribute | Detail |
|-----------|--------|
| Role | CEO, mid-to-large enterprise |
| Industry | Varies — needs broad view of AI landscape |
| Information Need | Competitive positioning, regulatory landscape, market trends |
| Session Pattern | Short, focused — mornings, between meetings, commutes |
| Depth Preference | Brief to Standard — values conciseness |
| Key Actions | Morning briefing, save for board prep, share with leadership |
| Device Usage | iPhone primarily, iPad occasionally |

**Persona 2: The Technical CTO/CIO — "Marcus"**

| Attribute | Detail |
|-----------|--------|
| Role | CTO or CIO, technology-driven organization |
| Industry | Technology, but tracks cross-sector AI adoption |
| Information Need | Deep technical detail, research papers, architecture trends |
| Session Pattern | More frequent, longer sessions — morning, lunch, evening |
| Depth Preference | Standard to Deep — wants technical substance |
| Key Actions | Read research, Learn More exploration, generate reports, track companies |
| Device Usage | iPhone and iPad equally |

**Persona 3: The Financial CFO — "Diana"**

| Attribute | Detail |
|-----------|--------|
| Role | CFO, enterprise with AI exposure |
| Industry | Financial services, but tracks AI across sectors |
| Information Need | M&A activity, market impact, quantitative analysis, valuation |
| Session Pattern | Morning markets check, board prep sessions, earnings week deep dives |
| Depth Preference | Standard — values data with context |
| Key Actions | Markets monitoring, report generation for board, collection management |
| Device Usage | iPhone primarily |

**Persona 4: The Innovation CPO/CDO — "Alex"**

| Attribute | Detail |
|-----------|--------|
| Role | Chief Product or Digital Officer |
| Industry | Consumer-facing sectors — retail, media, healthcare |
| Information Need | Product trends, consumer adoption, competitive launches, cultural signals |
| Session Pattern | Morning scan, midday trend check, inspiration browsing |
| Depth Preference | Standard — values breadth and variety |
| Key Actions | Trends browsing, save inspiration, share with product team |
| Device Usage | iPhone primarily |

### 3.2 User Stories — Onboarding

| ID | Story | Persona | Phase |
|----|-------|---------|-------|
| US-ONB-01 | As a new user, I want to select my primary industry so that Hermes understands my professional context | All | V1-CORE |
| US-ONB-02 | As a new user, I want to select additional industries of interest so that I receive cross-sector intelligence | All | V1-CORE |
| US-ONB-03 | As a new user, I want to complete onboarding in under two minutes so that I reach value quickly | All | V1-CORE |
| US-ONB-04 | As a new user, I want smart defaults applied based on my industry so that Hermes is immediately relevant | All | V1-CORE |
| US-ONB-05 | As a returning user, I want to modify my industry and interest selections at any time so that my experience evolves with my needs | All | V1-CORE |

### 3.3 User Stories — Daily Intelligence

| ID | Story | Persona | Phase |
|----|-------|---------|-------|
| US-INT-01 | As an executive, I want a personalized morning briefing so that I know what happened overnight in under 2 minutes | Sarah, All | V1-CORE |
| US-INT-02 | As an executive, I want to see the single most important development for my world prominently featured so that I never miss what matters most | Sarah | V1-CORE |
| US-INT-03 | As a CTO, I want to read AI research papers with executive-grade summaries so that I understand technical developments without reading full papers | Marcus | V1-CORE |
| US-INT-04 | As a CFO, I want to see M&A activity enriched with deal analysis so that I can assess strategic implications quickly | Diana | V1-CORE |
| US-INT-05 | As a CPO, I want to browse AI product trends and cultural signals so that I spot opportunities for product innovation | Alex | V1-CORE |
| US-INT-06 | As an executive, I want to tap highlighted terms for instant explanations so that I learn in context without leaving the content | Marcus, All | V1-CORE |
| US-INT-07 | As an executive, I want to generate an analytical report on any topic so that I can prepare for strategic conversations on demand | Diana, All | V1-CORE |
| US-INT-08 | As an executive, I want to adjust the information depth globally so that Hermes matches my current attention budget | All | V1-COMPLETE |
| US-INT-09 | As an executive, I want to listen to my morning briefing as audio so that I stay informed during commutes | Sarah | V1-COMPLETE |
| US-INT-10 | As an executive, I want to save content to organized collections so that I build reference libraries for board prep and research | Diana, All | V1-COMPLETE |

### 3.4 User Stories — Markets & Finance

| ID | Story | Persona | Phase |
|----|-------|---------|-------|
| US-MKT-01 | As a CFO, I want to see key market indexes with directional indicators so that I assess market conditions in seconds | Diana | V1-CORE |
| US-MKT-02 | As an executive, I want to view AI/tech stock performance personalized to my industry so that I track companies that matter to me | Diana, Sarah | V1-CORE |
| US-MKT-03 | As an executive, I want AI-generated company analysis for any listed company so that I understand context beyond raw numbers | All | V1-CORE |
| US-MKT-04 | As a CFO, I want to track M&A deals with AI enrichment explaining strategic rationale so that I evaluate deal significance quickly | Diana | V1-CORE |
| US-MKT-05 | As an executive, I want to maintain a personal watch list of companies and indexes so that I monitor what matters most | Diana, Marcus | V1-COMPLETE |

### 3.5 User Stories — Trust & Transparency

| ID | Story | Persona | Phase |
|----|-------|---------|-------|
| US-TRU-01 | As an executive, I want to see the source and credibility indicator for every piece of content so that I can evaluate provenance before acting on intelligence | All | V1-CORE |
| US-TRU-02 | As an executive, I want clear visual distinction between source material and AI-generated enrichment so that I know what is original reporting versus AI analysis | All | V1-CORE |
| US-TRU-03 | As an executive, I want access to the original source link for every item so that I can verify information directly | All | V1-CORE |
| US-TRU-04 | As an executive, I want to understand how content quality is scored so that I trust the curation methodology | All | V1-COMPLETE |

### 3.6 User Stories — Privacy & Control

| ID | Story | Persona | Phase |
|----|-------|---------|-------|
| US-PRI-01 | As an executive, I want my preferences stored on-device so that my strategic interests aren't exposed to cloud services | All | V1-CORE |
| US-PRI-02 | As an executive, I want API calls to anonymize my identity so that my AI queries aren't linked to me personally | All | V1-CORE |
| US-PRI-03 | As an executive, I want to view, modify, and delete all my stored data so that I maintain full control over my information | All | V1-CORE |
| US-PRI-04 | As an executive, I want a clear, non-legalistic privacy explanation within the app so that I understand exactly how my data is handled | All | V1-CORE |

---

## 4. Prioritization Framework

### 4.1 MoSCoW Framework Applied

All requirements use the MoSCoW prioritization method:

| Priority | Definition | Guideline |
|----------|------------|-----------|
| **Must** | Non-negotiable for release. Without this, Hermes doesn't fulfill its core promise | Blocks release if not complete |
| **Should** | Important and expected. Absence would be noticed but wouldn't prevent core value delivery | Strong candidate for inclusion; defer only with clear justification |
| **Could** | Desirable enhancement. Adds polish or secondary value | Include if time and resources permit |
| **Won't (this version)** | Explicitly excluded from this version. Documented for V2 planning | Prevents scope creep by making exclusions visible |

### 4.2 Phase-Priority Mapping

| Phase | Must | Should | Could |
|-------|------|--------|-------|
| V1 Core | All five views with basic enrichment, Claude integration, onboarding, offline caching, source provenance, light/dark mode, fundamental accessibility | Full enrichment model on all content, date-based organization in News, all four API integrations | RSS feed ingestion, basic notification (morning briefing) |
| V1 Complete | Voice Briefing, Depth Controls, Saved Collections, full notification architecture | Watch List, Content Quality Scoring UI, Reading Time Estimates, Widget support | Siri/Shortcuts, Share Extensions, Spotlight, advanced haptics, On This Day |
| V2 | Team sharing, collaborative collections | Multi-user organization features | Additional API integrations, taxonomy expansion |

---

## 5. Functional Requirements — Onboarding & Personalization

### 5.1 Onboarding Flow

**REQ-ONB-001:** The application shall present a two-layer onboarding wizard on first launch before displaying any content.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: First launch presents the onboarding wizard before any other screen
- AC2: Onboarding consists of exactly two layers: Industry Selection (Layer 1) and Interest Selection (Layer 2)
- AC3: Onboarding cannot be skipped — both layers require at least one selection
- AC4: The complete onboarding flow is completable in under 120 seconds
**Traces to:** Foundation Vision §9.1, §9.2

**REQ-ONB-002:** Layer 1 shall present the user with a selectable list of primary industries from the Hermes industry taxonomy.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: All 15 primary sectors from the industry taxonomy are displayed
- AC2: User must select exactly one primary industry
- AC3: Each industry displays its name and representative sub-sectors
- AC4: Selection provides immediate visual feedback (haptic + visual state change)
- AC5: The selected industry is persisted to the on-device user profile
**Traces to:** Foundation Vision §9.2 (Layer 1), Appendix A

**REQ-ONB-003:** Layer 2 shall present the user with a selectable list of additional industries to monitor, pre-populated based on Layer 1 selection.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: All industries except the one selected in Layer 1 are available for selection
- AC2: User may select zero or more additional industries
- AC3: Suggested interests are pre-highlighted based on common cross-sector pairings with the primary industry
- AC4: Selections are persisted to the on-device user profile
**Traces to:** Foundation Vision §9.2 (Layer 2)

**REQ-ONB-004:** Upon onboarding completion, the system shall apply industry-specific presets including default news categories, relevant market indexes and companies, industry-relevant RSS feeds, and suggested notification preferences.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Each primary industry maps to a defined preset configuration
- AC2: Presets populate the Markets view with relevant indexes and companies
- AC3: Presets activate industry-relevant content categories in the News view
- AC4: Presets configure RSS feeds appropriate to the selected industry
- AC5: Presets are applied immediately upon onboarding completion — the Home view reflects personalized content on first display
**Traces to:** Foundation Vision §9.2 (Presets and Smart Defaults)

### 5.2 Industry Taxonomy

**REQ-ONB-005:** The industry taxonomy shall be a hierarchical system with broad sectors and specific sub-sectors, updatable server-side without requiring an app update.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Taxonomy supports at minimum the 15 primary sectors defined in the Foundation Vision
- AC2: Each sector contains at least 3 sub-sectors
- AC3: Taxonomy data is fetched from a remote configuration on first launch and cached locally
- AC4: Taxonomy updates are checked on each app launch with a maximum 24-hour cache TTL
- AC5: If the remote taxonomy is unavailable, the app falls back to a bundled default taxonomy
**Traces to:** Foundation Vision §9.3

**REQ-ONB-006:** The taxonomy shall support cross-sector tags that span multiple industries for intersectional intelligence.
**Phase:** V1-CORE
**Priority:** Should
**Acceptance Criteria:**
- AC1: Cross-sector tags (AI Ethics & Governance, Data Privacy & Security, Sustainability & ESG, Digital Transformation, Emerging Markets, Startup Ecosystem) are available
- AC2: Cross-sector tags influence content ranking across all views
- AC3: Tags are selectable during onboarding Layer 2 alongside industry selections
**Traces to:** Foundation Vision Appendix A (Cross-Sector Tags)

### 5.3 Progressive Personalization

**REQ-ONB-007:** The system shall progressively refine personalization based on user interaction patterns without requiring explicit user action.
**Phase:** V1-CORE
**Priority:** Should
**Acceptance Criteria:**
- AC1: The system tracks which content items the user expands, reads fully, saves, and shares
- AC2: Content engagement signals influence future relevance ranking (more engagement with a topic increases its ranking weight)
- AC3: The system tracks preferred depth patterns (Brief, Standard, Deep usage frequency)
- AC4: All interaction data is stored exclusively on-device
- AC5: The user can reset progressive personalization data from Settings
**Traces to:** Foundation Vision §9.4

**REQ-ONB-008:** The user shall be able to modify their industry profile and interest selections at any time through Settings.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Settings contains a "Your Profile" section with editable industry and interest selections
- AC2: Changes to profile immediately trigger a content re-ranking across all views
- AC3: Presets are updated to reflect new industry selections
- AC4: Previously cached content is re-scored against the new profile
**Traces to:** Foundation Vision §9.2, User Story US-ONB-05

---

## 6. Functional Requirements — Home View

### 6.1 Home View Structure

**REQ-HOME-001:** The Home view shall serve as the application's primary landing screen, presenting a personalized aggregation of the most relevant content across all domains (News, Markets, Trends).
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Home is the default tab displayed when the app launches
- AC2: Home aggregates content from News, Markets, and Trends into a single scrollable view
- AC3: All content on Home is influenced by the user's persona profile
- AC4: Home is accessible via the primary tab bar navigation
**Traces to:** Foundation Vision §10.1

**REQ-HOME-002:** The Home view shall contain the following sections in order: Morning Briefing Banner, Featured Intelligence, Top Reads, Market Snapshot, Trend Spotlight, and On This Day in Tech.
**Phase:** V1-CORE (Morning Briefing through Trend Spotlight), V1-COMPLETE (On This Day)
**Priority:** Must (core sections), Could (On This Day)
**Acceptance Criteria:**
- AC1: Morning Briefing Banner appears at the top of the Home view on first open each day
- AC2: Featured Intelligence displays the single highest-ranked content item with full enrichment
- AC3: Top Reads displays 4–6 highest-ranked items from News and Trends with headlines, source badges, and reading time estimates
- AC4: Market Snapshot displays key index movements, notable stock activity, and M&A highlights in a compact format
- AC5: Trend Spotlight displays 1–2 notable items from Trends with visual-forward presentation
- AC6: On This Day in Tech displays a historical AI/tech event for the current date [V1-COMPLETE]
**Traces to:** Foundation Vision §10.1 (Key Sections)

### 6.2 Morning Briefing

**REQ-HOME-003:** The Morning Briefing shall appear as an expandable banner on the first app open each day, synthesizing overnight developments into a 2-minute executive intelligence brief.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Morning Briefing appears on the first app open after midnight local time
- AC2: The briefing is composed by Claude using all content ingested since the previous evening
- AC3: The briefing is personalized to the user's industry profile and interests
- AC4: The briefing structure includes: lead item (most important development), 3–5 key items spanning News/Markets/Trends, market status summary, one forward-looking item
- AC5: The briefing is scannable in under 2 minutes at Standard depth
- AC6: The banner is expandable (tap to reveal full briefing) and collapsible (tap to minimize after reading)
- AC7: The briefing is revisitable from a dedicated section in the Home view after collapse
- AC8: The briefing is cached on generation and available offline until the next briefing replaces it
**Traces to:** Foundation Vision §11.1

**REQ-HOME-004:** The Morning Briefing shall support Voice Briefing Mode for audio consumption.
**Phase:** V1-COMPLETE
**Priority:** Must
**Acceptance Criteria:**
- AC1: A play button on the Morning Briefing banner initiates audio playback
- AC2: Audio is generated using Apple's speech synthesis frameworks (AVSpeechSynthesizer or enhanced APIs)
- AC3: Audio playback continues when the app is backgrounded
- AC4: Playback controls include: play, pause, skip section, adjust speed (0.75x, 1.0x, 1.25x, 1.5x, 2.0x)
- AC5: Audio duration targets 3–5 minutes for the full morning briefing
- AC6: Audio narration properly handles numbers, percentages, company names, and acronyms
**Traces to:** Foundation Vision §11.4

### 6.3 Featured Intelligence

**REQ-HOME-005:** Featured Intelligence shall display the single most significant content item for the user today, with full AI enrichment visible.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Exactly one item is featured, selected by Claude based on relevance to user profile, source quality, timeliness, and strategic significance
- AC2: The featured item displays: headline, source badge with credibility indicator, publication timestamp, AI-generated summary (200–400 words), Key Insight, Key Takeaways
- AC3: The featured item has prominent visual treatment — larger card, richer typography, distinguished from Top Reads
- AC4: Tapping the featured item navigates to the full expanded content view with complete enrichment
**Traces to:** Foundation Vision §10.1 (Featured Intelligence)

### 6.4 Top Reads

**REQ-HOME-006:** Top Reads shall display the 4–6 highest-ranked content items across News and Trends, personalized to the user's profile.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: 4–6 items are displayed, ranked by the content quality scoring algorithm
- AC2: Each item displays: headline, source badge, reading time estimate, one-line AI-generated teaser
- AC3: Items are tappable — tap navigates to the source view (News or Trends) with the item expanded
- AC4: Items span both News and Trends views to ensure breadth
**Traces to:** Foundation Vision §10.1 (Top Reads)

### 6.5 Market Snapshot

**REQ-HOME-007:** Market Snapshot shall display a compact summary of market-relevant data from the Markets view.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Displays key market indexes (S&P 500, NASDAQ, Dow Jones minimum) with current value and directional change
- AC2: Displays 1–2 notable stock movements relevant to the user's industry
- AC3: Displays 0–1 M&A highlights if significant activity occurred
- AC4: Uses green/red directional color semantics for movements
- AC5: Tapping any element navigates to the corresponding section in the Markets view
**Traces to:** Foundation Vision §10.1 (Market Snapshot)

---

## 7. Functional Requirements — News View

### 7.1 News View Structure

**REQ-NEWS-001:** The News view shall serve as the primary stream of AI and technology intelligence, organized by date and filterable by content category.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: News view is accessible via the primary tab bar
- AC2: Content is organized chronologically — "Today" at top, "Yesterday" below, continuing into recent history
- AC3: Date headers serve as visual anchors in the scroll
- AC4: Content can be filtered by category: News, Op-Eds & Analysis, Scholarly & Research
- AC5: Category selection is via a segmented control or horizontal tab bar at the top of the view
- AC6: All categories share the same date-based organization
**Traces to:** Foundation Vision §10.2

### 7.2 Content Cards

**REQ-NEWS-002:** Each content item in the News view shall be presented as a content card displaying key metadata for scan-and-decide reading.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Each content card displays: headline, source badge (with visual credibility indicator), publication date and time, reading time estimate, category indicator
- AC2: At Brief depth, the card also displays a one-line AI-generated teaser
- AC3: At Standard and Deep depths, the card displays a 2–3 line summary preview
- AC4: Cards are tappable to reveal the expanded content view
- AC5: Cards support swipe-to-save gesture [V1-COMPLETE]
**Traces to:** Foundation Vision §10.2 (Content Card Design)

### 7.3 Expanded Content View

**REQ-NEWS-003:** When a content card is selected, it shall expand to reveal the full AI enrichment stack.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Expanded view displays the complete enrichment: AI-Generated Summary (200–400 words), Key Insight ("So What?"), Key Takeaways (3–5 points), Related Content (links to thematically connected items), Suggested Actions, Source Link (to original material), Source Provenance (attribution with credibility context)
- AC2: Enrichment is generated on-demand when the user first expands the card (lazy enrichment)
- AC3: A loading state is shown during enrichment generation with estimated wait time
- AC4: Generated enrichment is cached — re-expanding the same card does not re-generate
- AC5: If enrichment fails, the raw content is displayed with an error indicator and retry option
- AC6: Keywords and technical terms within the enrichment are highlighted for the "Learn More" intelligence loop
**Traces to:** Foundation Vision §10.2 (Expanded Content View), Appendix B

**REQ-NEWS-004:** The enrichment summary shall be personalized to the user's industry profile, generating different Key Insights and Suggested Actions based on the user's persona.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: The same article generates different Key Insights for different industry profiles (e.g., a healthcare CEO sees healthcare implications, a fintech CFO sees financial implications)
- AC2: Suggested Actions are calibrated to the user's industry and role context
- AC3: Industry-specific terminology is used in summaries when appropriate to the user's profile
**Traces to:** Foundation Vision §12.3 (Prompt Engineering Strategy)

### 7.4 Content Categories

**REQ-NEWS-005:** The News view shall support three content categories, each sourcing from appropriate data providers.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: **News** category displays breaking news, announcements, and industry developments sourced from NewsAPI and RSS feeds
- AC2: **Op-Eds & Analysis** category displays opinion pieces, analytical articles, and commentary sourced from RSS feeds and curated sources
- AC3: **Scholarly & Research** category displays academic papers and technical reports sourced from arXiv API
- AC4: Each category maintains independent content ranking based on the user's profile
- AC5: Category selection persists within a session but resets to "News" on fresh app launch
**Traces to:** Foundation Vision §10.2 (Content Categories), §13.3

---

## 8. Functional Requirements — Report Generation View

### 8.1 Report Request

**REQ-RPT-001:** The Report Generation view shall enable users to generate analytical reports on any AI or technology topic.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: A prominent search field allows the user to enter a report topic or question
- AC2: Suggested topics are displayed based on trending subjects and the user's profile
- AC3: Recent report history is accessible for quick access to past reports
- AC4: The search field supports natural language input — topics, questions, and company names
**Traces to:** Foundation Vision §10.3

**REQ-RPT-002:** Upon topic entry, the system shall display a generation preview before initiating the full report.
**Phase:** V1-CORE
**Priority:** Should
**Acceptance Criteria:**
- AC1: The preview briefly describes what the report will cover (scope, key areas)
- AC2: The user confirms or modifies the scope before generation begins
- AC3: Preview generation completes in under 5 seconds
**Traces to:** Foundation Vision §10.3 (Report Generation Process)

### 8.2 Report Generation

**REQ-RPT-003:** Reports shall be generated by Claude in real-time with streaming progress indication and cancellation support.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Report content streams to the screen as it is generated
- AC2: A progress indicator shows generation status
- AC3: The user can cancel generation at any point, preserving any content already generated
- AC4: An active internet connection is required — offline state shows a clear message and offers access to cached reports
**Traces to:** Foundation Vision §10.3 (Report Generation Process)

### 8.3 Report Structure

**REQ-RPT-004:** Generated reports shall follow a consistent, executive-grade structure.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Every report includes: Title & Executive Summary (scope framing), Main Analysis (rich, sourced, variable length), Key Insights (the "so what"), Key Takeaways (distilled points), Suggested Actions (recommended considerations), Source Material Links (references), Suggested Reading (additional resources)
- AC2: Reports include "Learn More" intelligence loop highlights on keywords and concepts
- AC3: Report length is proportional to topic complexity — minimum 500 words, maximum 3,000 words
- AC4: Reports are personalized to the user's industry profile
**Traces to:** Foundation Vision §10.3 (Generated Report Structure)

### 8.4 Report Export & Sharing

**REQ-RPT-005:** Reports shall be exportable and shareable through multiple channels.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: PDF Export generates a professionally formatted document with Hermes branding
- AC2: Share Sheet enables iOS native sharing (email, messages, AirDrop, etc.)
- AC3: Copy Text allows the user to copy the full report text to clipboard
- AC4: Save to Collections stores the report for offline access and future reference [V1-COMPLETE]
**Traces to:** Foundation Vision §10.3 (Export & Sharing)

---

## 9. Functional Requirements — Markets View

### 9.1 Markets View Structure

**REQ-MKT-001:** The Markets view shall provide financial intelligence through two sub-tabs: Markets and M&A Deals.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Markets view is accessible via the primary tab bar
- AC2: Two sub-tabs are available: "Markets" and "M&A"
- AC3: Default sub-tab is "Markets"
- AC4: Sub-tab selection persists within a session
**Traces to:** Foundation Vision §10.4

### 9.2 Markets Sub-Tab

**REQ-MKT-002:** The Markets sub-tab shall display general indexes, AI/technology stocks, and expandable company profiles.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: General Indexes section displays S&P 500, NASDAQ, and Dow Jones at minimum, with current value, directional indicator, and percentage change
- AC2: AI & Technology Stocks section displays a curated list personalized to the user's industry profile, with stock price, daily change, and visual trend indicator
- AC3: Tapping any company opens an expanded company profile
- AC4: Data sources are Alpha Vantage and Finnhub
- AC5: Market data is refreshed at the hourly refresh cadence with a visual "last updated" timestamp
**Traces to:** Foundation Vision §10.4 (Markets Tab)

**REQ-MKT-003:** Expanded company profiles shall include financial data enriched with AI-generated contextual analysis.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Profile displays current price, key financial metrics (market cap, P/E ratio, 52-week range)
- AC2: AI-generated company analysis (300–500 words) provides contextual insight beyond raw data
- AC3: Recent news related to the company is displayed
- AC4: A relevance annotation explains why this company matters to the user's industry
- AC5: "Learn More" intelligence loop highlights are present on financial terms and concepts
**Traces to:** Foundation Vision §10.4 (Company Profiles)

### 9.3 M&A Deals Sub-Tab

**REQ-MKT-004:** The M&A sub-tab shall display active and recent M&A deals in the AI and technology sector, enriched with AI analysis.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Each deal displays: companies involved, deal value (when public), deal status, strategic rationale
- AC2: Each deal includes AI-generated analysis (300–500 words) explaining industry implications
- AC3: Each deal includes the full enrichment stack: Key Insights, Key Takeaways, Suggested Actions
- AC4: A relevance annotation personalizes the deal's significance to the user's industry
- AC5: Source material links to official filings and reporting are provided
- AC6: "Learn More" intelligence loop is available on M&A terminology and concepts
**Traces to:** Foundation Vision §10.4 (M&A Deals Tab)

### 9.4 Watch List

**REQ-MKT-005:** Users shall be able to maintain a personal Watch List of pinned companies, stocks, and indexes.
**Phase:** V1-COMPLETE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Watch List is prominently displayed in the Markets sub-tab
- AC2: Users can add items to the Watch List from any company mention across the app
- AC3: Watch List persists across sessions
- AC4: Watch List items display real-time data when online and cached data when offline
- AC5: Users can remove items from the Watch List
**Traces to:** Foundation Vision §10.4 (Watch List)

---

## 10. Functional Requirements — Trends View

### 10.1 Trends View Structure

**REQ-TRD-001:** The Trends view shall display short-form intelligence about AI culture, emerging products, usage patterns, research frontiers, and viral developments.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Trends view is accessible via the primary tab bar
- AC2: Content is presented as a vertical scrolling feed of varied-size content cards
- AC3: Visual content (images, video thumbnails) is given prominent placement
- AC4: The feed is discovery-oriented — browsing, not hunting
- AC5: The design tone is the most social-media-inspired view while maintaining executive-grade quality
**Traces to:** Foundation Vision §10.5

### 10.2 Trends Content Types

**REQ-TRD-002:** The Trends view shall support multiple content types with appropriate visual treatment for each.
**Phase:** V1-CORE (basic types), V1-COMPLETE (multimedia)
**Priority:** Must (basic), Should (multimedia)
**Acceptance Criteria:**
- AC1: **New AI Products & Apps** — displays new AI-powered applications with brief description, key capabilities, industry relevance, and visual-forward cards with app icons or screenshots
- AC2: **Research & Capabilities** — displays emerging AI capabilities, architectural innovations, and benchmark results with accessible explainers
- AC3: **Features & Launches** — displays product features from major AI providers (Anthropic, OpenAI, Google, etc.) with implications for the user's industry
- AC4: **Usage Patterns & Viral Trends** — displays notable AI usage patterns, viral applications, surprising use cases, and behavioral shifts
- AC5: **Media-Rich Content** [V1-COMPLETE] — displays podcast episode highlights, interview excerpts, conference talk clips, and congressional hearings with playback capability via YouTube integration
**Traces to:** Foundation Vision §10.5 (Content Types)

**REQ-TRD-003:** All Trends content shall support Save, Share, and "Learn More" interactions.
**Phase:** V1-CORE (Learn More), V1-COMPLETE (Save, Share)
**Priority:** Must
**Acceptance Criteria:**
- AC1: "Learn More" intelligence loop highlights are available on all Trends content
- AC2: Save gesture stores content to Saved Items [V1-COMPLETE]
- AC3: Share sheet is available for all content items [V1-COMPLETE]
**Traces to:** Foundation Vision §10.5 (Interaction Pattern)

---

## 11. Functional Requirements — Signature Features

### 11.1 "Learn More" Intelligence Loop

**REQ-SIG-001:** Hermes shall implement the "Learn More" Intelligence Loop as a signature interaction pattern across all views.
**Phase:** V1-CORE (basic functionality), V1-COMPLETE (full animation and haptic treatment)
**Priority:** Must
**Acceptance Criteria:**
- AC1: Throughout all views, Claude identifies keywords, technical terms, and significant concepts in displayed content
- AC2: Identified terms are highlighted with a subtle, distinctive visual treatment (color + underline style that is visually distinct from standard links)
- AC3: Tapping a highlighted term triggers an API call to Claude, generating a contextual explainer
- AC4: The explainer is concise (100–200 words), contextual to the user's expertise level, and self-contained
- AC5: The explainer displays in an expanding card that grows from the tapped term's position
- AC6: Within the explainer, additional terms may be highlighted for further exploration
- AC7: Exploration depth is bounded at 2–3 levels — the system gently suggests returning to main content beyond this
- AC8: Dismissal is via tap outside, swipe down, or close indicator
- AC9: Previously generated explainers are cached — re-tapping a term doesn't re-generate
- AC10: Activation triggers a distinctive haptic ("Hermes tap") [V1-COMPLETE]
- AC11: Expansion animation is purposeful and polished [V1-COMPLETE]
**Traces to:** Foundation Vision §11.2

### 11.2 Contextual Depth Controls

**REQ-SIG-002:** A global Contextual Depth Control shall adjust information density across all views.
**Phase:** V1-COMPLETE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Three levels are available: Brief, Standard (default), and Deep
- AC2: **Brief** mode shows: headlines and one-line summaries, minimal enrichment (Key Insight only), market data without extended analysis. Scannable in under 1 minute per view
- AC3: **Standard** mode shows: full content cards with source badges and reading times, complete enrichment stack (summary, insights, takeaways, actions), market analysis at standard depth
- AC4: **Deep** mode shows: extended analysis and full reports, comprehensive enrichment with additional context, detailed market data with historical comparison, "Learn More" links pre-expanded
- AC5: The control is accessible from the Home view and via a persistent UI element
- AC6: Transitioning between levels uses smooth animation
- AC7: Current depth level is subtly indicated in the UI without intrusiveness
- AC8: Depth selection persists across sessions
**Traces to:** Foundation Vision §11.3

### 11.3 Voice Briefing Mode

**REQ-SIG-003:** Hermes shall provide audio conversion of content for hands-free consumption.
**Phase:** V1-COMPLETE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Full morning briefing is available as audio
- AC2: Individual article summaries can be played as audio
- AC3: Market summary is available as audio
- AC4: Playback controls: play, pause, skip section, adjust speed
- AC5: Background audio support — playback continues when the app is backgrounded
- AC6: Text-to-speech uses Apple's AVSpeechSynthesizer or enhanced speech APIs
- AC7: Narration pacing is natural with clear section transitions
- AC8: Proper handling of numbers, percentages, company names, and technical acronyms
**Traces to:** Foundation Vision §11.4

### 11.4 Saved Items & Collections

**REQ-SIG-004:** Users shall be able to save content items and organize them into collections.
**Phase:** V1-COMPLETE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Any content item from any view can be saved with a single gesture (swipe or tap)
- AC2: Saved items are organized into user-created collections (folders)
- AC3: Default collections are pre-created: "Saved Items" (catch-all), "Board Prep," "Research"
- AC4: Users can create, rename, and delete custom collections
- AC5: All saved content is cached for offline access
- AC6: Search within saved items is supported
- AC7: Saved collections are accessible from the Home view navigation
**Traces to:** Foundation Vision §11.5

### 11.5 Reading Time Estimates

**REQ-SIG-005:** Every piece of content in Hermes shall display an estimated reading time.
**Phase:** V1-COMPLETE
**Priority:** Should
**Acceptance Criteria:**
- AC1: Reading time is calculated based on word count and content complexity
- AC2: Estimate is adjusted for the current Contextual Depth setting
- AC3: Display format is "X min read" consistently across all views
- AC4: Estimates are displayed on content cards and in expanded views
**Traces to:** Foundation Vision §11.6

### 11.6 Content Quality Scoring

**REQ-SIG-006:** The content quality scoring system shall drive content ranking and provide transparency to users.
**Phase:** V1-CORE (scoring engine), V1-COMPLETE (transparency UI)
**Priority:** Must (engine), Should (transparency)
**Acceptance Criteria:**
- AC1: Content is scored across five dimensions: source reputation, recency, relevance to user profile, uniqueness (original vs. aggregated), and engagement patterns from similar profiles
- AC2: Scores determine content ranking and surfacing decisions across all views
- AC3: Each content item displays its primary source with a credibility indicator [V1-CORE]
- AC4: A dedicated UI section in Settings explains the scoring methodology in plain language [V1-COMPLETE]
- AC5: Users can understand why specific content surfaced and how quality is assessed [V1-COMPLETE]
**Traces to:** Foundation Vision §11.7, §19.4

---

## 12. Functional Requirements — AI Intelligence Layer

### 12.1 Claude API Integration

**REQ-AI-001:** Anthropic Claude API shall serve as the exclusive AI intelligence provider for all intelligent functions in Hermes.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: All AI functions (curation, generation, enrichment, personalization) use Claude exclusively
- AC2: Claude API credentials are stored securely in the iOS Keychain
- AC3: The user enters their own Claude API key through a guided setup process in Settings
- AC4: API key validity is verified upon entry with a test call
- AC5: Clear status indication shows whether the API key is configured and valid
**Traces to:** Foundation Vision §12.1

### 12.2 Curation AI Functions

**REQ-AI-002:** The Curation AI shall evaluate, score, rank, and personalize incoming content.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Incoming content is evaluated against the user's persona profile for relevance
- AC2: Content is scored for quality using the five-dimension scoring system
- AC3: Duplicate coverage of the same event from multiple sources is deduplicated (highest-quality source retained with others available)
- AC4: Content is ranked for display priority within each view
- AC5: Cross-view connections are identified (a news story with market implications flags both views)
- AC6: Curation runs automatically on each content refresh cycle
**Traces to:** Foundation Vision §12.2 (Curation AI)

### 12.3 Generation AI Functions

**REQ-AI-003:** The Generation AI shall create all AI-generated content: summaries, insights, reports, explainers, and briefings.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Article summaries are generated at 200–400 words for news, 300–500 words for markets
- AC2: Key Insights answer "So what?" calibrated to the user's industry
- AC3: Key Takeaways deliver 3–5 independent, actionable points
- AC4: "Learn More" explainers are 100–200 words, contextual, and self-contained
- AC5: Morning briefings synthesize all ingested content into a 2-minute executive summary
- AC6: Reports are generated at 500–3,000 words based on topic complexity
- AC7: All generated content uses professional, executive-appropriate language
**Traces to:** Foundation Vision §12.2 (Generation AI)

### 12.4 Prompt Engineering

**REQ-AI-004:** All Claude prompts shall incorporate structured context for consistent, high-quality output.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Every prompt includes user persona context (industry, interests, role-appropriate language)
- AC2: Every prompt specifies the expected output format (structured for UI rendering)
- AC3: Every prompt includes source attribution requirements
- AC4: Prompts adjust detail level based on the current Contextual Depth setting
- AC5: Prompts maintain a consistent professional, concise, executive-appropriate tone
- AC6: Prompts are version-controlled and systematically refinable
**Traces to:** Foundation Vision §12.3

### 12.5 AI Quality Assurance

**REQ-AI-005:** AI output shall be validated before rendering in the UI.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Structured output format is validated before UI rendering (correct fields, appropriate lengths)
- AC2: Generated summaries are sanity-checked for length, relevance, and coherence
- AC3: Malformed or unexpected AI responses are handled gracefully
- AC4: Fallback to raw content display occurs if AI enrichment fails
- AC5: AI response quality is monitored with logging for systematic improvement
**Traces to:** Foundation Vision §12.4

### 12.6 Cost Management

**REQ-AI-006:** Claude API usage shall be managed for cost efficiency without compromising user experience.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Prompts are designed for token efficiency — minimal but sufficient context
- AC2: Generated enrichments are cached — the same article is not summarized multiple times
- AC3: Enrichment is lazy — generated on-demand when a user expands content, not pre-generated for all content
- AC4: Batch processing is used where appropriate (morning briefing, ranking updates)
- AC5: Token budgets are defined per operation type
- AC6: Usage metrics are trackable (total tokens used, calls per day, cost estimate)
**Traces to:** Foundation Vision §12.5

---

## 13. Functional Requirements — Notifications

### 13.1 Notification Architecture

**REQ-NOT-001:** Hermes shall support a restrained, valuable notification system with configurable touchpoints.
**Phase:** V1-CORE (morning briefing), V1-COMPLETE (full architecture)
**Priority:** Must
**Acceptance Criteria:**
- AC1: [V1-CORE] Morning Brief notification is delivered at a configurable time (default 7:00 AM local time) summarizing overnight developments
- AC2: [V1-COMPLETE] Three curated touchpoints: Morning Brief (default 7:00 AM), Midday Update (default 12:30 PM), Evening Horizon (default 6:00 PM)
- AC3: Each notification is a self-contained micro-briefing — valuable at a glance
- AC4: Notifications use rich notification format with preview content
- AC5: Tapping a notification deep-links to the relevant content in Hermes
- AC6: Notifications never use vague teasers — always specific and informative
**Traces to:** Foundation Vision §16.1, §16.2, §16.4

### 13.2 Notification Tiers

**REQ-NOT-002:** Users shall be able to configure notification frequency across four tiers.
**Phase:** V1-COMPLETE
**Priority:** Must
**Acceptance Criteria:**
- AC1: **Minimal** tier: Morning briefing only (one notification/day)
- AC2: **Standard** tier (default): Three curated touchpoints
- AC3: **Active** tier: Three touchpoints plus breaking news alerts for major market movements, significant M&A deals, major regulatory actions, and significant events for watched companies
- AC4: **Custom** tier: Full control over which notifications are active, individual time configuration, category-level control
- AC5: Tier selection is accessible from Settings
**Traces to:** Foundation Vision §16.3

---

## 14. Functional Requirements — Offline & Caching

### 14.1 Offline Architecture

**REQ-OFF-001:** Hermes shall provide meaningful functionality without an internet connection.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Morning briefing is available offline (cached on generation)
- AC2: All previously expanded/read content is cached and available offline with full enrichment
- AC3: User preferences and profile data are always available (stored on-device)
- AC4: Previously generated reports are cached and accessible offline
- AC5: Saved collections are fully available offline [V1-COMPLETE]
**Traces to:** Foundation Vision §17.2

**REQ-OFF-002:** Features requiring connectivity shall communicate their status clearly and gracefully.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: New content refresh requires connectivity — the app shows a clear but non-intrusive offline indicator
- AC2: Report generation requires connectivity — the interface shows a clear message and offers access to cached reports
- AC3: "Learn More" intelligence loop requires connectivity for new explainers — previously generated explainers are cached and available
- AC4: Real-time market data requires connectivity — cached data displays with a "last updated" timestamp
- AC5: Automatic refresh occurs when connectivity is restored
**Traces to:** Foundation Vision §17.3, §17.4

### 14.2 Caching Strategy

**REQ-OFF-003:** Content caching shall be efficient, space-aware, and transparent.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Cache storage uses a defined maximum size (configurable, default 500 MB)
- AC2: Cache eviction follows LRU (least recently used) policy with saved items protected from eviction
- AC3: Cached content displays normally with a subtle "cached" indicator showing the cache timestamp
- AC4: Users can clear the cache from Settings, with saved collections optionally preserved
**Traces to:** Foundation Vision §17.1

---

## 15. Functional Requirements — Settings & User Management

### 15.1 Settings Structure

**REQ-SET-001:** Settings shall provide comprehensive control over the Hermes experience.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Settings is accessible from the Home view via a profile/settings icon
- AC2: Settings is organized into logical sections: Profile, API Configuration, Notifications, Appearance, Privacy, About
- AC3: All setting changes take effect immediately — no "save" button required
**Traces to:** Foundation Vision §9.2 (Profile Management), §18.2 (User Control)

### 15.2 Profile Settings

**REQ-SET-002:** Profile settings shall allow full management of the user's personalization profile.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Primary industry selection is viewable and editable
- AC2: Secondary interest selections are viewable and editable
- AC3: Cross-sector tags are viewable and editable
- AC4: Progressive personalization data is viewable and resettable
- AC5: Changes to industry/interests trigger immediate content re-ranking
**Traces to:** Foundation Vision §9.2, §9.4

### 15.3 API Configuration

**REQ-SET-003:** API configuration shall support secure management of the Claude API key.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: A guided setup flow walks users through obtaining and entering their Claude API key
- AC2: The API key is stored in the iOS Keychain
- AC3: API key validity is verified with a test call upon entry
- AC4: Clear status indicator shows whether the key is configured, valid, or expired
- AC5: The key can be updated or removed at any time
- AC6: Usage metrics (tokens used, estimated cost) are visible
**Traces to:** Foundation Vision §14.2 (Anthropic Claude API), §12.5

### 15.4 Appearance Settings

**REQ-SET-004:** Appearance settings shall support system appearance preferences.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Light, Dark, and System (automatic) appearance modes are supported
- AC2: System mode follows the device's appearance setting
- AC3: All views render correctly and maintain visual quality in both light and dark modes
- AC4: Transition between modes is smooth and immediate
**Traces to:** Foundation Vision §7.3 (Visual Language — Full dark and light mode support)

### 15.5 Privacy Settings

**REQ-SET-005:** Privacy settings shall provide full user control over stored data.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Users can view all categories of stored data
- AC2: Users can delete all stored data (full reset)
- AC3: Users can delete specific data categories (interaction history, cache, saved items)
- AC4: A non-legalistic privacy explanation is accessible describing what data is stored, where, and how it is used
- AC5: Data deletion is immediate and complete
**Traces to:** Foundation Vision §18.2

---

## 16. Functional Requirements — Apple Ecosystem Integrations

### 16.1 System Integrations

**REQ-APL-001:** Hermes shall integrate with Apple ecosystem services to enhance the native experience.
**Phase:** V1-COMPLETE
**Priority:** Varies (see sub-requirements)
**Traces to:** Foundation Vision §15

**REQ-APL-002:** Widget Support — Hermes shall provide Home Screen and Lock Screen widgets.
**Phase:** V1-COMPLETE
**Priority:** Should
**Acceptance Criteria:**
- AC1: Home Screen widget displays a summary of the daily briefing
- AC2: Lock Screen widget displays a market snapshot
- AC3: Multiple widget sizes are supported for different information density
- AC4: Widgets update at the hourly refresh cadence
- AC5: Tapping a widget deep-links into the relevant Hermes content
**Traces to:** Foundation Vision §15.2 (Widget Support)

**REQ-APL-003:** Siri / Shortcuts Integration.
**Phase:** V1-COMPLETE
**Priority:** Could
**Acceptance Criteria:**
- AC1: "Hey Siri, give me my Hermes briefing" triggers Voice Briefing of the morning briefing
- AC2: Shortcuts actions available: get daily brief, generate report on [topic], check markets
- AC3: Shortcut actions are visible in the Shortcuts app
**Traces to:** Foundation Vision §15.2 (Siri / Shortcuts)

**REQ-APL-004:** Share Extensions.
**Phase:** V1-COMPLETE
**Priority:** Could
**Acceptance Criteria:**
- AC1: Share from Hermes to any app via the iOS share sheet (reports, summaries, articles)
- AC2: Share from any app to Hermes to save content to collections
**Traces to:** Foundation Vision §15.2 (Share Extensions)

**REQ-APL-005:** Spotlight Integration.
**Phase:** V1-COMPLETE
**Priority:** Could
**Acceptance Criteria:**
- AC1: Saved items, recent reports, and collections are indexed for Spotlight search
- AC2: Spotlight results deep-link into specific Hermes content
**Traces to:** Foundation Vision §15.2 (Spotlight Integration)

**REQ-APL-006:** Apple WeatherKit, MapKit, and EventKit Integrations.
**Phase:** V1-COMPLETE
**Priority:** Could
**Acceptance Criteria:**
- AC1: WeatherKit provides location-based context for industry-relevant intelligence (agriculture, energy, logistics)
- AC2: MapKit provides geographic visualization for M&A deals and company operations
- AC3: EventKit (with user permission) provides calendar-aware intelligence — surfacing relevant content before meetings with specific companies
- AC4: EventKit integration requires explicit user opt-in and processes data locally
**Traces to:** Foundation Vision §15.2

---

## 17. Non-Functional Requirements

### 17.1 Performance

**REQ-NFR-001:** App launch to interactive state shall complete in under 2 seconds on supported devices.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Cold launch to interactive Home view in under 2 seconds
- AC2: Warm launch to interactive Home view in under 1 second
- AC3: Measured on the oldest supported device running the minimum deployment target
**Traces to:** Foundation Vision §22.2

**REQ-NFR-002:** UI interactions shall maintain 60fps rendering.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Scrolling in all views maintains 60fps
- AC2: View transitions complete within 200–300ms
- AC3: User-initiated operations provide visual feedback within 100ms
- AC4: Operations exceeding 500ms display a progress indicator
**Traces to:** Development Standards §17 (Performance Standards)

**REQ-NFR-003:** Content refresh shall complete within the hourly cadence reliably.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Background content refresh completes all API calls, processing, and caching within the hourly window
- AC2: Refresh does not block or degrade UI responsiveness
- AC3: Partial refresh succeeds if some API sources fail — available content is updated
**Traces to:** Foundation Vision §8.2 (Hourly refresh cadence)

### 17.2 Memory & Resources

**REQ-NFR-004:** Memory usage shall remain within iOS best practices.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Idle memory usage under 100 MB
- AC2: Active usage memory under 500 MB during typical use
- AC3: No memory leaks during extended use sessions
- AC4: Images and media are loaded lazily and released when off-screen
**Traces to:** Foundation Vision §22.2, Development Standards §17.3

### 17.3 Reliability

**REQ-NFR-005:** Hermes shall achieve high reliability in production.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Crash-free session rate of 99.5% or higher
- AC2: Claude API integration success rate of 95% or higher
- AC3: No crash-inducing bugs in production
- AC4: Graceful degradation when external services are unavailable
**Traces to:** Foundation Vision §22.2

### 17.4 Scalability

**REQ-NFR-006:** The architecture shall support future growth in content volume, user features, and platform expansion.
**Phase:** V1-CORE
**Priority:** Should
**Acceptance Criteria:**
- AC1: Content processing scales to handle 10x current volume without architectural changes
- AC2: New API providers can be added without modifying consuming code (provider abstraction)
- AC3: New content categories can be added without view layer changes
- AC4: The architecture supports future iPad and multi-platform optimization
**Traces to:** Foundation Vision §14.3, §20.4

---

## 18. Data Requirements

### 18.1 Data Model

**REQ-DAT-001:** The data model shall support all content types, user data, and cached intelligence using SwiftData.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Content items are modeled with: unique ID, title, source, URL, publication date, category, content body, enrichment data (summary, insights, takeaways, actions), quality score, cache timestamp
- AC2: User profile is modeled with: primary industry, secondary interests, cross-sector tags, depth preference, notification preferences
- AC3: Collections are modeled with: name, creation date, associated content items
- AC4: Enrichment cache is modeled with: content item reference, enrichment type, generated text, generation timestamp, Claude model version
- AC5: Market data is modeled with: ticker symbol, company name, current price, change, percentage change, last updated timestamp
- AC6: Reports are modeled with: topic, generated content, generation date, source references, associated collection
**Traces to:** Foundation Vision §8.1, Development Standards §14

### 18.2 Data Refresh

**REQ-DAT-002:** Content data shall refresh on an hourly cadence with manual refresh capability.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Automatic background refresh triggers hourly when the app is in the foreground or background
- AC2: Pull-to-refresh triggers an immediate content refresh in any view
- AC3: Refresh fetches from all configured API sources and RSS feeds
- AC4: New content is processed through the Curation AI before display
- AC5: A "last updated" timestamp is visible in each view
**Traces to:** Foundation Vision §8.2

---

## 19. Privacy & Security Requirements

### 19.1 Data Privacy

**REQ-SEC-001:** User personalization data shall be stored exclusively on-device.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Industry profile, interest selections, and interaction patterns are stored using SwiftData on-device
- AC2: No personalization data is transmitted to Hermes servers (no Hermes servers exist for user data)
- AC3: API calls to Claude include anonymized persona context (industry, interests) but never personally identifiable information
- AC4: API calls to content providers (NewsAPI, Alpha Vantage, etc.) do not include user persona data
**Traces to:** Foundation Vision §18.1, §18.2

### 19.2 Credential Security

**REQ-SEC-002:** All API credentials shall be stored securely using the iOS Keychain.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: Claude API key is stored in the iOS Keychain with appropriate access controls
- AC2: No credentials are hardcoded in the application source
- AC3: Credentials are not logged or included in error reports
- AC4: Credentials can be securely removed by the user
**Traces to:** Foundation Vision §18.2, Development Standards §20.2

### 19.3 Data Classification Compliance

**REQ-SEC-003:** Data handling shall comply with the data classification defined in the Foundation Vision.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: On-Device Only data (preferences, collections, reading history) never leaves the device
- AC2: Anonymized context (industry, interests) transmitted only to Claude API as prompt context
- AC3: User identity is never transmitted to any external service
- AC4: No tracking of user behavior for advertising or profiling purposes
**Traces to:** Foundation Vision §18.3 (Data Classification table)

---

## 20. Accessibility Requirements

### 20.1 VoiceOver

**REQ-ACC-001:** All interactive elements shall be fully accessible via VoiceOver.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: All buttons, controls, and interactive elements have meaningful accessibility labels
- AC2: Content cards are navigable and expandable via VoiceOver
- AC3: Navigation follows a logical order
- AC4: VoiceOver announces state changes (loading, error, content updated)
- AC5: The "Learn More" intelligence loop is accessible via VoiceOver
**Traces to:** Development Standards §21.2

### 20.2 Dynamic Type

**REQ-ACC-002:** All text shall support Dynamic Type for user-controlled sizing.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: All text elements use Dynamic Type-compatible text styles
- AC2: Layout adapts gracefully to all Dynamic Type sizes including Accessibility sizes
- AC3: No text is truncated at any Dynamic Type size
- AC4: Content remains readable and usable at all sizes
**Traces to:** Foundation Vision §7.3 (Dynamic Type support)

### 20.3 Visual Accessibility

**REQ-ACC-003:** Visual design shall meet accessibility standards.
**Phase:** V1-CORE
**Priority:** Must
**Acceptance Criteria:**
- AC1: All text meets WCAG AA contrast ratio requirements (4.5:1 for body text, 3:1 for large text and UI components)
- AC2: Color is never the sole carrier of information (directional indicators in markets use shape + color)
- AC3: High Contrast mode is supported and tested
- AC4: Reduce Motion setting is respected — essential animations remain functional, decorative animations are suppressed
**Traces to:** Development Standards §21.2

### 20.4 Keyboard Navigation

**REQ-ACC-004:** Full functionality shall be available via keyboard navigation (for iPad with external keyboard and AssistiveTouch).
**Phase:** V1-CORE
**Priority:** Should
**Acceptance Criteria:**
- AC1: Tab order follows a logical flow through each view
- AC2: All interactive elements are reachable and activatable via keyboard
- AC3: Focus indicators are visible
**Traces to:** Development Standards §21.2

---

## 21. Success Metrics & Measurement

### 21.1 Product Success Metrics

| Metric | Target | Measurement Method |
|--------|--------|-------------------|
| Daily information gathering time saved | 30+ minutes | User survey / comparative study |
| Morning briefing usage frequency | >5 days/week | On-device engagement logging |
| Report generation frequency | Weekly for active users | On-device generation logging |
| Collection management activity | Active use by 60%+ of users | On-device interaction logging |
| Source trust confidence | High (user survey) | Periodic in-app survey |

### 21.2 Technical Success Metrics

| Metric | Target | Measurement Method |
|--------|--------|-------------------|
| Cold launch to interactive | < 2 seconds | Time Profiler |
| Warm launch to interactive | < 1 second | Time Profiler |
| Content refresh reliability | Within hourly cadence | Background task logging |
| Claude API success rate | > 95% | API call logging |
| Offline content availability | 100% for cached content | Functional testing |
| Memory usage (idle) | < 100 MB | Memory Profiler |
| Memory usage (active) | < 500 MB | Memory Profiler |
| Crash-free session rate | > 99.5% | Crash reporting |

### 21.3 Design Success Metrics

| Metric | Target | Measurement Method |
|--------|--------|-------------------|
| User experience perception | "Premium," "elegant," "sophisticated" | User survey / App Store reviews |
| Navigation intuitiveness | No training required | Usability testing |
| "Learn More" usage | Regular use by 50%+ of users | On-device interaction logging |
| Depth Controls adoption | Used by 40%+ of users | On-device preference logging |
| Voice Briefing adoption | Used by 30%+ of users for commute/travel | On-device playback logging |

### 21.4 Business Success Metrics

| Metric | Target | Measurement Method |
|--------|--------|-------------------|
| User acquisition source | Word-of-mouth primary | Attribution tracking |
| Post-onboarding retention | >70% at 30 days | On-device retention logging |
| App Store rating | 4.5+ stars | App Store Connect |
| Review sentiment | Quality and intelligence emphasis | Review analysis |

---

## 22. Constraints & Assumptions

### 22.1 Constraints

| Constraint | Impact | Mitigation |
|-----------|--------|------------|
| Claude API is usage-based billing | Variable cost per user | Lazy enrichment, caching, token budgets |
| Free API tier rate limits (NewsAPI: 100/day, Alpha Vantage: 25/day) | Content refresh frequency limited during development | Batch requests, caching, intelligent request scheduling |
| On-device processing for privacy | Cannot use server-side infrastructure for personalization | Leverage device capabilities (SwiftData, background tasks) |
| iOS-only platform | No Android or web users | Focus enables platform depth; cross-platform planned for future |
| Single developer (AI-assisted) | Development velocity dependent on AI partnership quality | Rigorous documentation, phased approach, verification gates |

### 22.2 Assumptions

| Assumption | Risk if Invalid | Validation Approach |
|-----------|----------------|---------------------|
| Users will provide their own Claude API key | No AI functionality without valid key | Guided setup flow; explore pre-provisioned key model for future |
| Executive users have iOS devices | Excludes Android executives | Market research validates iOS adoption in C-suite |
| Hourly refresh cadence is sufficient | Users may expect real-time updates | Configurable cadence in future versions |
| Free API tiers are adequate for V1 | Rate limits may constrain experience | Production API plans budgeted for scale |
| Claude API quality remains consistent | Degraded AI output affects all features | Quality monitoring, prompt versioning, fallback patterns |

---

## 23. Out of Scope

The following are explicitly excluded from Hermes V1 to prevent scope creep and maintain focus:

| Item | Rationale | Future Version |
|------|-----------|----------------|
| Team sharing and collaboration | V2 feature — requires server infrastructure | V2 |
| Multi-user accounts | V2 feature — requires authentication system | V2 |
| Android version | Platform focus enables depth | V2+ |
| Web version | Mobile-first strategy | V2+ |
| Real-time push notifications from APIs | Hourly cadence is sufficient for V1 | V1 Complete (Active tier alerts) |
| Custom AI model fine-tuning | Claude API used as-is; prompt engineering provides customization | V2+ |
| Social features (comments, reactions) | Individual executive tool, not a social platform | V2 (team features) |
| Content creation / publishing | Hermes consumes and enriches; it does not create original content for publication | Not planned |
| Direct financial trading | Hermes is intelligence, not a trading platform | Not planned |
| User-generated content | Quality control requires editorial curation | Not planned |

---

## 24. Dependencies

### 24.1 External Dependencies

| Dependency | Type | Risk Level | Mitigation |
|-----------|------|------------|------------|
| Anthropic Claude API | Core | High — all AI functions depend on it | Caching, offline mode, graceful degradation |
| NewsAPI | Content | Medium — primary news source | RSS feeds as supplementary source |
| arXiv API | Content | Low — free, stable, no auth | Minimal risk; cache aggressively |
| Alpha Vantage | Data | Medium — rate limited | Finnhub as supplementary source, caching |
| Finnhub | Data | Medium — rate limited | Alpha Vantage as supplementary source, caching |
| Apple Developer Program | Platform | Low — standard requirement | Standard iOS development dependency |

### 24.2 Internal Dependencies

| Dependency | Depends On | Impact |
|-----------|-----------|--------|
| All views | Curation AI + Content Store | No content without curation pipeline |
| Enrichment | Claude API integration | No enrichment without working API |
| Morning Briefing | All content sources + Generation AI | Briefing quality depends on content breadth |
| Personalization | Onboarding completion | No personalization without initial profile |
| Offline mode | Caching infrastructure | No offline without cache |
| Reports | Claude API + active connectivity | No generation offline |

---

## 25. Risks & Mitigations

| Risk | Likelihood | Impact | Mitigation Strategy |
|------|-----------|--------|---------------------|
| Claude API rate limiting or outage | Medium | High — all AI functions affected | Aggressive caching, graceful degradation to raw content, offline mode |
| Free API tier rate limits constrain content freshness | High | Medium — content may be stale during development | Batch requests, intelligent scheduling, production tier budgeted |
| Prompt engineering produces inconsistent output | Medium | Medium — variable enrichment quality | Structured prompts, output validation, versioned prompt library |
| User API key management friction | Medium | High — blocks core functionality | Guided setup, clear validation, consider future key provisioning |
| Content source quality degrades | Low | Medium — trust undermined | Source monitoring, quality scoring, manual review process |
| Scope creep during development | Medium | High — delays delivery | Strict phase boundaries, PRD as contract, explicit out-of-scope list |
| Performance degradation with content volume | Medium | Medium — user experience suffers | Lazy loading, pagination, cache management, performance profiling |

---

## Appendix A: Requirement Traceability Matrix

| Requirement Area | V1-CORE Count | V1-COMPLETE Count | Total |
|-----------------|--------------|-------------------|-------|
| Onboarding & Personalization (ONB) | 8 | 0 | 8 |
| Home View (HOME) | 6 | 2 | 8 |
| News View (NEWS) | 5 | 1 | 6 |
| Report Generation (RPT) | 4 | 1 | 5 |
| Markets View (MKT) | 4 | 1 | 5 |
| Trends View (TRD) | 2 | 1 | 3 |
| Signature Features (SIG) | 2 | 5 | 7 |
| AI Intelligence Layer (AI) | 6 | 0 | 6 |
| Notifications (NOT) | 1 | 1 | 2 |
| Offline & Caching (OFF) | 3 | 0 | 3 |
| Settings (SET) | 5 | 0 | 5 |
| Apple Integrations (APL) | 0 | 5 | 5 |
| Non-Functional (NFR) | 6 | 0 | 6 |
| Data (DAT) | 2 | 0 | 2 |
| Privacy & Security (SEC) | 3 | 0 | 3 |
| Accessibility (ACC) | 4 | 0 | 4 |
| **Totals** | **61** | **17** | **78** |

---

## Appendix B: Acceptance Criteria Glossary

| Term | Definition |
|------|------------|
| **Content card** | The UI component displaying a single content item in a list view |
| **Expanded content view** | The detailed view shown when a content card is selected, revealing full enrichment |
| **Enrichment stack** | The full set of AI-generated layers: Summary, Key Insight, Key Takeaways, Related Content, Suggested Actions, Source Attribution |
| **Lazy enrichment** | Enrichment generated on-demand when the user first accesses it, not pre-generated |
| **Cached enrichment** | Previously generated enrichment stored locally to avoid redundant API calls |
| **Quality score** | The composite ranking metric combining source reputation, recency, relevance, uniqueness, and engagement |
| **Persona profile** | The user's combined industry, interests, and progressive personalization data |
| **Directional indicator** | Visual treatment (color + icon) showing positive/negative movement in market data |
| **Deep link** | A URL or navigation action that opens the app to a specific content item |
| **Micro-briefing** | A self-contained notification with enough information to be valuable without opening the app |

---

*This Product Requirements Document defines the complete scope of Hermes V1. Every feature, interaction, and behavior specified here has been validated against the Foundation Vision. Requirements not listed here are explicitly out of scope for V1.*

*Document Version: 1.0*
*Date: February 2026*
*Status: Draft — Derived from Foundation Vision v1.0*
