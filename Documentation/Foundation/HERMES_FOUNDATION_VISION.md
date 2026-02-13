# Hermes — Foundation Vision Document

**Document Type:** Strategic Foundation & Product Vision  
**Version:** 1.0  
**Date:** February 2026  
**Status:** Approved — Ready for Documentation Development  
**Classification:** Foundational Reference — All subsequent documents derive from this source

---

> *"The messenger of the gods, patron of commerce and communication — the one who translates between realms."*

---

## Table of Contents

1. [Executive Summary](#1-executive-summary)
2. [The Problem](#2-the-problem)
3. [The Vision](#3-the-vision)
4. [The Name](#4-the-name)
5. [Target Audience](#5-target-audience)
6. [Core Value Proposition](#6-core-value-proposition)
7. [Design Philosophy](#7-design-philosophy)
8. [Application Architecture Overview](#8-application-architecture-overview)
9. [Onboarding & Personalization Engine](#9-onboarding--personalization-engine)
10. [The Five Views — Detailed Specifications](#10-the-five-views--detailed-specifications)
11. [Signature Features](#11-signature-features)
12. [AI Intelligence Layer](#12-ai-intelligence-layer)
13. [Content Strategy & Source Taxonomy](#13-content-strategy--source-taxonomy)
14. [API Strategy & Data Sources](#14-api-strategy--data-sources)
15. [Apple Ecosystem Integrations](#15-apple-ecosystem-integrations)
16. [Notification Architecture](#16-notification-architecture)
17. [Offline Architecture](#17-offline-architecture)
18. [Privacy Architecture](#18-privacy-architecture)
19. [Content Quality & Trust Framework](#19-content-quality--trust-framework)
20. [Version Strategy & Build Phasing](#20-version-strategy--build-phasing)
21. [Documentation Suite — Build Sequence](#21-documentation-suite--build-sequence)
22. [Success Criteria](#22-success-criteria)
23. [Appendix A: Industry Taxonomy — Initial Framework](#appendix-a-industry-taxonomy--initial-framework)
24. [Appendix B: Content Enrichment Model — Detailed Specification](#appendix-b-content-enrichment-model--detailed-specification)
25. [Appendix C: Competitive Landscape & Differentiation](#appendix-c-competitive-landscape--differentiation)
26. [Appendix D: Glossary of Terms](#appendix-d-glossary-of-terms)

---

## 1. Executive Summary

Hermes is an AI-powered iOS application that transforms the fragmented landscape of AI and technology intelligence into a personalized, executive-grade briefing experience. It serves C-suite leaders who need clarity, not volume — signal, not noise.

The application curates, enriches, and delivers industry-relevant news, market data, scholarly research, cultural trends, and on-demand analytical reports through a persona-driven architecture powered by Anthropic's Claude API. Every piece of content that surfaces in Hermes has been filtered for relevance, enriched with contextual intelligence, and presented with the kind of precision and elegance that matches how senior executives think and work.

Hermes is not a news reader. It is not a market dashboard. It is not a report generator. It is the convergence of all three — unified by an AI intelligence layer that understands each executive's unique profile, industry context, and information needs. The result is an application that feels less like a tool and more like a trusted advisor — one that knows what matters, explains why it matters, and suggests what to do about it.

The design standard is Hermès-level craft — the French house of design, not just the Greek god. Every interaction reflects restraint, material quality, and intentional detail. The experience blends iOS-native design language with the visual grammar of financial intelligence platforms — confident, sophisticated, and built for people whose time is their most valuable asset.

---

## 2. The Problem

### 2.1 The Information Landscape

The AI and technology sector produces an extraordinary volume of information daily. News articles, research papers, market movements, M&A announcements, product launches, regulatory actions, opinion pieces, conference talks, podcast episodes, viral trends — the stream is relentless and growing.

For C-suite executives, this creates a compounding problem:

**Volume overwhelms attention.** Executives cannot process the raw throughput of AI and technology information, even when it directly affects their industry, strategy, and competitive position.

**Signal drowns in noise.** The ratio of genuinely actionable intelligence to filler, hype, and redundancy is low. Distinguishing what matters from what merely trends requires time most executives don't have.

**Sources are fragmented.** Relevant information is distributed across dozens of platforms, publications, feeds, and services. No single source covers the full spectrum from breaking news to scholarly research to market data to cultural trends.

**Context is missing.** Raw information without context is data, not intelligence. An M&A announcement means different things to a healthcare CEO versus a fintech CFO. A research breakthrough in large language models has different implications for a logistics company versus a media company. Without personalized context, information remains inert.

**Relevance is generic.** Existing solutions treat all executives the same. A one-size-fits-all news feed fails the fundamental requirement: different leaders need different intelligence, shaped by their industry, role, interests, and strategic priorities.

### 2.2 The Cost of the Problem

When executives lack efficient access to relevant AI and technology intelligence:

- Strategic decisions are made with incomplete information
- Competitive threats emerge without early warning
- Opportunities in AI adoption are missed or delayed
- Board-level conversations about AI strategy lack grounding
- Time spent hunting for information displaces time spent acting on it

### 2.3 Why Existing Solutions Fall Short

**General news aggregators** (Apple News, Google News, Flipboard) cast too wide a net. They aren't designed for executive-grade intelligence and lack the enrichment layer that transforms information into insight.

**Financial terminals** (Bloomberg, Reuters) serve traders and analysts, not executives seeking strategic intelligence. Their interfaces are optimized for data density, not executive workflows.

**AI newsletters and podcasts** provide curated perspectives but are one-directional, not personalized, and not interactive. They can't adapt to individual profiles or generate on-demand analysis.

**Enterprise intelligence platforms** (CB Insights, PitchBook) are expensive, complex, and designed for research teams rather than individual executives seeking daily briefings.

None of these solutions combine personalization, AI enrichment, multi-source curation, on-demand report generation, and elegant mobile experience in a single application designed for the way executives actually consume information.

---

## 3. The Vision

Hermes is the executive's AI-powered intelligence companion — an application that translates the sprawling, noisy landscape of AI and technology into actionable, personalized intelligence delivered through a premium mobile experience.

### 3.1 Vision Statement

**Hermes delivers the right intelligence, to the right executive, at the right depth, at the right time — every time.**

### 3.2 Core Beliefs

**Intelligence over information.** Raw data becomes valuable only when enriched with context, insight, and relevance. Hermes doesn't deliver content — it delivers understanding.

**Personalization is fundamental, not optional.** Every executive's Hermes experience should feel tailored to their world — their industry, their interests, their information appetite. Generic feeds serve no one well.

**Elegance is efficiency.** A beautifully designed interface isn't vanity — it's respect for the user's cognitive resources. Executives make decisions quickly; the interface should accelerate, not impede.

**AI should feel like competence, not spectacle.** When AI is working well, users don't think about AI. They think about how naturally the application anticipates their needs, surfaces relevant content, and explains complex topics. The technology serves the experience; it never becomes the experience.

**Trust is earned through transparency.** Executives evaluate sources before they trust conclusions. Hermes makes source provenance, quality scoring, and AI involvement visible and understandable — not because regulations require it, but because trust demands it.

**Privacy is a prerequisite.** C-suite executives handle sensitive strategic information. Hermes respects this reality at an architectural level — preferences stay on-device where possible, API calls avoid personally identifiable information, and data boundaries are clear and enforced.

### 3.3 What Success Looks Like

A successful Hermes experience:

- An executive opens Hermes with their morning coffee and, in two minutes, knows what happened overnight that matters to their world
- A CFO preparing for a board meeting generates a report on AI adoption trends in their sector and has a PDF ready to share within minutes
- A CTO notices a highlighted keyword about a new architectural pattern, taps "Learn More," and gets a clear, concise explainer that informs their next technical strategy conversation
- A CEO on a commute listens to their personalized daily briefing through the Voice Briefing mode, arriving informed without having read a single screen
- An executive saves a series of articles to a collection called "Board Prep Q2" and revisits them on a flight with full offline access

---

## 4. The Name

**Hermes** — from Greek mythology, the messenger of the gods, patron of commerce, communication, travelers, and translation between realms.

The name operates on multiple levels:

**The Messenger.** Hermes delivers intelligence — curated, contextualized, personalized — from the vast realm of AI and technology information to the focused world of executive decision-making.

**The Translator.** Hermes translates between domains: turning raw data into insight, academic research into practical implications, market movements into strategic meaning, cultural trends into business relevance.

**The Patron of Commerce.** Hermes serves those who navigate the world of business, markets, and strategic decision-making — the commercial realm where AI intelligence creates competitive advantage.

**The Design Standard.** The Hermès luxury brand — the French house of design — sets the aesthetic bar. Restraint, material quality, craftsmanship that respects both tradition and innovation. Every stitch intentional, every surface considered, every interaction reflecting care that the user feels even if they cannot articulate it.

---

## 5. Target Audience

### 5.1 Primary Audience

C-suite executives across industries who need to stay informed about AI and technology developments relevant to their strategic responsibilities.

**Core Personas:**

**The Strategic CEO**
- Needs a broad view of how AI is reshaping their industry and adjacent sectors
- Cares about competitive positioning, regulatory landscape, and market trends
- Consumes information in short, focused sessions — mornings, between meetings, commutes
- Values clarity and conciseness over exhaustive detail
- Shares insights with board members and leadership teams

**The Technical CTO / CIO**
- Needs depth on specific AI technologies, architectures, and capabilities
- Tracks research papers, open-source developments, and emerging tools
- Wants to understand both the technical and business implications of advances
- Consumes information more frequently and in more depth than other C-suite roles
- Uses intelligence to inform technology strategy and roadmap decisions

**The Financial CFO**
- Focused on market impact, M&A activity, investment trends in AI/tech
- Needs clear data on stock performance, valuation trends, and deal flow
- Values quantitative information with contextual analysis
- Prepares materials for board meetings, investor communications, earnings calls
- Needs reliable financial data alongside qualitative AI industry intelligence

**The Innovation-Focused CPO / CDO**
- Tracks product trends, consumer adoption patterns, and competitive launches
- Interested in how AI capabilities translate into product features and user experiences
- Follows cultural trends and viral patterns for product inspiration
- Needs both analytical depth and creative breadth
- Uses intelligence for product strategy and innovation roadmaps

### 5.2 Cross-Persona Characteristics

Regardless of specific role, Hermes users share:

- **Time scarcity** — information consumption must be efficient
- **Decision orientation** — information is valuable only when it informs action
- **Source sensitivity** — credibility and provenance matter
- **Cross-industry awareness** — interested in their own sector and adjacent or inspiring ones
- **Mobile-first behavior** — primary consumption on iOS devices during commutes, travel, and transitions
- **Privacy consciousness** — handling sensitive strategic information, expecting discretion
- **High design standards** — accustomed to premium experiences, intolerant of poor UX

### 5.3 Industry Coverage

Hermes serves executives across industries, with personalization adapting content relevance to each sector. The initial industry taxonomy includes but is not limited to:

- Technology & Software
- Financial Services & FinTech
- Healthcare & Life Sciences
- Energy & Sustainability
- Manufacturing & Industrial
- Retail & Consumer
- Media & Entertainment
- Telecommunications
- Transportation & Logistics
- Agriculture & Food Technology
- Education & EdTech
- Government & Public Sector
- Real Estate & PropTech
- Legal & RegTech
- Aerospace & Defense

This taxonomy is designed as a living system — updatable server-side without app releases as new intersections of AI and industry emerge (see Section 9.3).

---

## 6. Core Value Proposition

### 6.1 The Promise

**Hermes transforms the noise of AI and technology information into the signal of executive intelligence — personalized, enriched, and delivered with premium craft.**

### 6.2 Value Pillars

**Pillar 1: Intelligent Curation**
Hermes doesn't just aggregate — it curates. Using Claude's AI intelligence layer, every piece of content is evaluated for relevance to the user's profile, quality of source, timeliness, and strategic significance. What surfaces in Hermes has earned its place.

**Pillar 2: Contextual Enrichment**
Raw content is transformed into executive intelligence through AI-generated summaries, key insights, takeaways, related content connections, and suggested actions. The enrichment layer answers not just "what happened" but "what does it mean" and "what should I consider."

**Pillar 3: Persona-Driven Personalization**
Every executive's Hermes experience is shaped by their industry, role, and interests. The same news story surfaces different insights for a healthcare CEO versus a fintech CFO. Personalization permeates every layer — from content ranking to insight generation to suggested actions.

**Pillar 4: On-Demand Intelligence**
Beyond curated feeds, Hermes provides the ability to generate analytical reports on any topic, powered by Claude. When an executive needs to understand a trend, evaluate a technology, or prepare for a strategic conversation, Hermes delivers research-grade reports on demand.

**Pillar 5: Premium Craft**
The experience matches the audience. Elegant design, purposeful animation, intuitive navigation, and thoughtful detail create an application worthy of the executives it serves. Design simplicity is a core value — complexity lives in the intelligence layer, not the interface.

### 6.3 Differentiation Summary

| Dimension | Existing Solutions | Hermes |
|---|---|---|
| Content scope | Single domain (news OR markets OR research) | Unified: news, markets, research, trends, reports |
| Personalization | Generic or basic category filtering | Deep persona-driven, industry-contextual |
| AI enrichment | None or superficial summaries | Full enrichment: insights, takeaways, actions, "Learn More" |
| On-demand research | Separate tools required | Built-in report generation with Claude |
| Design quality | Utilitarian or data-dense | Premium, executive-grade craft |
| Source transparency | Often opaque | First-class provenance UI |
| Privacy | Varies, often weak | Architecture-level privacy by design |
| Offline capability | Limited or none | Cached briefings and viewed content available offline |
| Voice capability | Separate apps/services required | Integrated voice briefing mode |

---

## 7. Design Philosophy

### 7.1 The Hermès Standard

The design standard for Hermes is the French house of Hermès — an organization that has maintained uncompromising quality for nearly two centuries. Their approach to design teaches us:

**Restraint is luxury.** The absence of unnecessary elements is itself a statement of confidence. Every element that earns its place on screen does so by serving the user's needs, not by filling visual space.

**Materials matter.** In digital design, "materials" are the surfaces, animations, typography, and spatial relationships that users interact with. Each should feel considered — the weight of a font, the timing of an animation, the padding around a card, the transparency of a glass effect.

**Craft compounds.** One thoughtful detail is invisible. A hundred thoughtful details create an experience that feels qualitatively different from everything else. Users may not identify what's different, but they feel it.

**Timelessness over trend.** Design decisions should age gracefully. Follow principles, not fads. iOS design language evolves — Hermes evolves with it — but the underlying commitment to clarity, proportion, and intentionality remains constant.

### 7.2 Design Principles

**Simplicity as arrival.** Every screen should feel like there was no other way it could have been designed. Not minimal for minimalism's sake, but simple because the complexity has been deeply understood and resolved beneath the surface.

**Information architecture first.** Before considering visual treatment, establish what information the user needs, in what priority, and at what level of detail. Design flows from information architecture, not the other way around.

**Progressive disclosure.** Simple surface, power underneath. The morning briefing is scannable in 30 seconds. A tap reveals enrichment. Another tap opens the full source. Depth is available but never imposed.

**Respect for attention.** C-suite executives allocate attention in micro-decisions. Every element competes for cognitive resources. Earn that attention by delivering value instantly, not by demanding it speculatively.

**Motion with purpose.** Animations communicate state changes, guide attention, and create a sense of responsiveness and life. They never decorate or delay. Haptic feedback reinforces meaningful interactions.

### 7.3 Visual Language

**iOS-Native Foundation**
- SF Symbols as the primary iconography system
- San Francisco typeface for all text
- System-standard navigation patterns
- Glass effects and material treatments per Apple's design language
- Dynamic Type support for accessibility
- Full dark and light mode support

**Financial Intelligence Overlay**
- Clean data visualization for market information
- Number formatting conventions from financial platforms
- Color semantics from market design (green/red for directional movement)
- Card-based content containers with clear information hierarchy
- Subtle separators and grouping for scannable content streams

**Hermes-Specific Identity**
- A distinctive but restrained color accent that establishes brand within iOS conventions
- Consistent spacing system for premium spatial rhythm
- Typography scale tuned for executive content consumption (slightly larger body text for comfort reading)
- Source provenance badges with visual credibility indicators
- Content enrichment sections with clear visual treatment distinguishing AI-generated from source content

### 7.4 Interaction Design Principles

**Haptic vocabulary.** Establish a consistent haptic language: light tap for navigation, medium tap for actions (save, share), and distinctive haptic for "Learn More" intelligence loop activation. Haptics make the app feel tangible and responsive.

**Animation grammar.** Content cards expand with natural spring physics. View transitions use matched geometry for spatial continuity. Loading states communicate progress with elegant pulse animations. The "Learn More" intelligence loop activation uses a distinctive expansion animation that signals AI engagement.

**Gesture-first where natural.** Swipe to save, pull to refresh, long-press for contextual menus. Gestures should feel discoverable and natural within iOS conventions — never required for essential functions.

**State awareness.** Every view communicates its state clearly: empty, loading, loaded, error, partial. State transitions are smooth and informative. The user should never wonder what the app is doing.

---

## 8. Application Architecture Overview

### 8.1 Architecture Summary

Hermes follows a five-view architecture with a shared intelligence layer, anchored by a persona-driven personalization engine.

```
┌─────────────────────────────────────────────────────────────────┐
│                     HERMES ARCHITECTURE                          │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌─────────┐ ┌──────┐ ┌─────────┐ ┌─────────┐ ┌────────┐      │
│  │  HOME   │ │ NEWS │ │ REPORTS │ │ MARKETS │ │ TRENDS │      │
│  └────┬────┘ └──┬───┘ └────┬────┘ └────┬────┘ └───┬────┘      │
│       │         │          │           │           │            │
│  ┌────▼─────────▼──────────▼───────────▼───────────▼────┐      │
│  │              CONTENT ENRICHMENT LAYER                 │      │
│  │        (Summaries, Insights, Takeaways, Actions)      │      │
│  └──────────────────────┬───────────────────────────────┘      │
│                         │                                       │
│  ┌──────────────────────▼───────────────────────────────┐      │
│  │             AI INTELLIGENCE LAYER                     │      │
│  │              (Anthropic Claude API)                    │      │
│  │  Curation • Generation • Enrichment • Personalization │      │
│  └──────────────────────┬───────────────────────────────┘      │
│                         │                                       │
│  ┌──────────────────────▼───────────────────────────────┐      │
│  │           PERSONALIZATION ENGINE                      │      │
│  │    Industry Profile • Interest Graph • Preferences    │      │
│  └──────────────────────┬───────────────────────────────┘      │
│                         │                                       │
│  ┌──────────────────────▼───────────────────────────────┐      │
│  │              DATA SOURCES LAYER                       │      │
│  │   APIs • RSS Feeds • Apple Services • Local Cache     │      │
│  └──────────────────────────────────────────────────────┘      │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 8.2 Architectural Principles

**Persona-driven throughout.** The user's industry profile and interests influence every layer — from API queries to content ranking to Claude prompt construction to UI emphasis.

**AI as the connective tissue.** Claude's intelligence layer connects raw content sources to enriched, personalized intelligence. It is not a feature of Hermes — it is the substrate upon which the entire experience is built.

**Dual AI functions.** The system performs two distinct AI operations: (1) Curation AI — fetching, filtering, ranking, and personalizing content from external sources, and (2) Generation AI — creating summaries, reports, insights, and the enrichment layers. Both are essential, with different technical profiles, cost structures, and quality requirements.

**Local-first data.** User preferences, cached content, and personalization data reside on-device. Cloud services enhance but don't require. The app degrades gracefully without connectivity.

**Hourly refresh cadence.** Content updates every hour as the baseline cadence. Morning briefing provides a curated first-open experience. Content stays current without becoming a firehose.

### 8.3 Data Flow Overview

```
External Sources (APIs, RSS, Apple Services)
        │
        ▼
  Ingestion Layer (fetch, normalize, deduplicate)
        │
        ▼
  Curation AI (relevance scoring, persona matching, ranking)
        │
        ▼
  Content Store (local cache, organized by category and date)
        │
        ▼
  Enrichment AI (on-demand: summaries, insights, takeaways, actions)
        │
        ▼
  Presentation Layer (views, formatted for context and depth setting)
        │
        ▼
  User Interaction (read, save, share, explore, generate reports)
```

---

## 9. Onboarding & Personalization Engine

### 9.1 Onboarding Philosophy

Onboarding is not a formality — it is the seed that shapes the entire Hermes experience. The information gathered during onboarding determines what content surfaces, how it's ranked, what insights are generated, and how the experience evolves. Done well, onboarding is the moment where Hermes transforms from a generic app into a personalized intelligence companion.

The onboarding experience must be:
- **Swift** — completable in under two minutes
- **Valuable** — every question directly improves the experience
- **Elegant** — setting the design tone for the entire application
- **Scalable** — designed to accommodate additional layers without redesign

### 9.2 Two-Layer Onboarding Wizard

**Layer 1: Identity — "Your World"**
The user selects their primary industry — the sector they operate in and that shapes their strategic perspective.

This selection drives:
- Default content priorities across all views
- Industry-specific terminology in AI-generated content
- Relevant market data and company coverage
- M&A relevance filtering
- Suggested actions calibrated to sector context

**Layer 2: Interests — "Your Horizons"**
The user selects additional industries they want to monitor — adjacent sectors, emerging intersections, or areas of strategic curiosity.

This selection drives:
- Cross-industry content in the News and Trends views
- Broader market coverage for the Markets view
- Cross-pollination of insights (e.g., "This healthcare AI trend has implications for your logistics company")
- Richer, more diverse Home view aggregation

**Presets and Smart Defaults**
Each industry selection comes with curated presets:
- Default news categories activated
- Relevant market indexes and companies pre-populated in watch list
- Industry-relevant RSS feeds activated
- Suggested notification preferences based on sector norms

### 9.3 Living Industry Taxonomy

The industry taxonomy is not a static list hardcoded into the application. It is a server-updatable system that evolves as AI reshapes industries.

Design principles for the taxonomy:
- **Hierarchical** — broad sectors with specific sub-sectors (Technology > AI Infrastructure, Technology > Enterprise SaaS, etc.)
- **Intersectional** — acknowledging that many executives operate at the intersection of sectors (HealthTech, AgriTech, FinTech)
- **Evolving** — new categories can be added without app updates
- **Weighted** — users can eventually fine-tune relative importance of sectors, not just binary inclusion/exclusion

### 9.4 Progressive Personalization

Onboarding captures the initial seed, but personalization deepens over time through:

- **Interaction signals** — what the user reads, saves, shares, and ignores
- **Depth patterns** — does the user prefer Brief, Standard, or Deep content?
- **Time patterns** — when does the user engage? What content types at what times?
- **Explicit preferences** — settings adjustments and feedback mechanisms
- **Topic evolution** — interests shift as the industry evolves; the system adapts

All personalization data remains on-device (see Section 18: Privacy Architecture).

---

## 10. The Five Views — Detailed Specifications

### 10.1 Home View

**Purpose:** The executive's daily starting point — a curated aggregation of the most relevant content from across all of Hermes, personalized to their profile.

**Design Inspiration:** The Wikipedia app's home page — featuring a featured article, top reads, a highlight of the day, and a historical "on this day" section. Hermes translates this pattern into the executive intelligence domain.

**Key Sections:**

**Morning Briefing Banner**
- Appears on first open each morning
- Elegant, expandable notification-style banner at the top of the Home view
- Synthesizes the most important items across News, Markets, and Trends into a focused 2-minute intelligence brief
- Functions as the executive's daily PDB (President's Daily Brief) for AI and technology
- Collapsible after reading; revisitable from a dedicated section

**Featured Intelligence**
- The single most significant piece of content for this executive today
- Full enrichment: summary, key insight, key takeaway
- Prominent visual treatment — this is the lead story

**Top Reads**
- 4-6 highest-ranked content items across News and Trends
- Brief headlines with source badges and reading time estimates
- Tappable to expand or navigate to the source view

**Market Snapshot**
- Summary of market-relevant data from the Markets view
- Key index movements, notable stock activity, M&A highlights
- Compact visual treatment with directional indicators

**Trend Spotlight**
- One or two notable items from the Trends view
- Visual or multimedia-forward presentation
- Lighter tone appropriate to the trends content

**On This Day in Tech**
- Historical context: significant AI/tech events that occurred on this date
- Brief, engaging, and educational
- Adds depth and perspective to the daily briefing

**Navigation**
- Access to user settings and profile management
- Access to saved collections
- Contextual Depth Control toggle (Brief / Standard / Deep)
- Quick access to all five views via tab bar

### 10.2 News View

**Purpose:** The primary stream of AI and technology intelligence — headlines, articles, op-eds, and scholarly publications organized by date and category.

**Organization:**

**Date-Based Scrolling**
- Content organized chronologically: "Today" at the top, "Yesterday" below, continuing into recent history
- Date headers serve as visual anchors in the scroll
- Natural, intuitive browsing pattern

**Content Categories (Switchable)**
- **News** — breaking news, announcements, industry developments
- **Op-Eds & Analysis** — opinion pieces, analytical articles, commentary from thought leaders
- **Scholarly & Research** — academic papers, research publications, technical reports from arXiv, Semantic Scholar, etc.
- Category selection via segmented control or horizontal tab bar
- All categories share the same date-based organization

**Content Card Design**

Each item in the News feed presents as a content card displaying:
- Headline
- Source badge (with visual credibility indicator)
- Publication date and time
- Reading time estimate
- Category indicator
- Brief AI-generated one-line teaser (at Brief depth)

**Expanded Content View**

When a user selects a content card, it expands to reveal the full enrichment:
- **AI-Generated Summary** (200-400 words) — a comprehensive summary of the source material's content
- **Key Insight** — describes "so what?" — why this matters in context
- **Key Takeaways** — the main points to retain, formatted for quick scanning
- **Related Content** — navigation links to thematically similar/relevant content within Hermes
- **Suggested Actions** — actionable next steps, including "Learn More" links for keywords and technical concepts
- **Source Link** — direct link to the original source material
- **Source Provenance** — clear attribution with credibility context

**The "Learn More" Intelligence Loop**
Throughout the expanded view, keywords and key topics are highlighted. Tapping a highlighted term activates the intelligence loop — Claude generates a contextual explainer for the term, concept, or technology. This creates a recursive discovery experience, bounded to prevent endless depth but rich enough to inform understanding.

### 10.3 Report Generation View

**Purpose:** On-demand analytical report creation — enabling executives to generate research-grade reports on any AI or technology topic.

**Interface:**

**Search & Request**
- Prominent search field for entering a report topic
- Suggested topics based on trending subjects and user profile
- Recent report history for quick access to past reports

**Report Generation Process**
- User enters a topic or question
- Hermes provides a brief generation preview (what the report will cover)
- Claude generates the report in real-time with streaming progress indication
- The generation process is cancelable at any point

**Generated Report Structure**
- **Title & Executive Summary** — clear framing of the report's scope
- **Main Analysis** (rich, sourced, analytical — variable length based on topic complexity)
- **Key Insights** — the "so what" of the analysis
- **Key Takeaways** — main points distilled for retention
- **Suggested Actions** — recommended next steps or considerations
- **Source Material Links** — references to all sources informing the report
- **Suggested Reading** — additional resources for deeper exploration
- **"Learn More" Intelligence Loop** — keywords and concepts highlighted with on-tap explainers

**Export & Sharing**
- **PDF Export** — professionally formatted, branded with Hermes identity
- **Share Sheet** — iOS native sharing to email, messages, AirDrop, etc.
- **Save to Collections** — organize reports for future reference
- **Copy Text** — for pasting into other documents or presentations

**Connectivity Requirement**
Report generation requires an active internet connection. When offline, the interface clearly communicates this and offers access to previously generated and cached reports.

### 10.4 Markets View

**Purpose:** Financial intelligence focused on AI and technology markets — indexes, stocks, company profiles, and M&A activity, enriched with contextual analysis.

**Organization — Two Sub-Tabs:**

**Markets Tab**

*General Indexes*
- Key market indexes (S&P 500, NASDAQ, Dow Jones, relevant international indexes)
- Clear directional indicators with percentage change
- Compact visualization of daily movement

*AI & Technology Stocks*
- Curated list of AI/technology companies relevant to the user's industry profile
- Stock price, daily change, visual trend indicator
- Tappable for expanded company profile

*Company Profiles (Expanded)*
- When a company is selected: current price data, key financial metrics
- AI-generated company analysis (300-500 words) — contextual, not just data
- Recent news related to the company
- Relevance annotation explaining why this company matters to the user's industry
- "Learn More" intelligence loop for financial terms and concepts

*Watch List*
- User-curated list of pinned companies, stocks, and indexes
- Persistent across sessions, displayed prominently
- Quick-add from any company mention across the app

**M&A Deals Tab**

*Active & Recent Deals*
- M&A activity in the AI and technology sector
- Deal summary: companies involved, value, status, strategic rationale
- AI-generated analysis (300-500 words) — what this deal means for the industry
- Relevance annotation for the user's specific industry context

*Deal Enrichment*
- Key Insights, Key Takeaways, Suggested Actions
- Related deals and historical context
- Source material links to official filings and reporting
- "Learn More" intelligence loop for M&A terminology and concepts

**Design Considerations:**
- Content should be optimized for skimming — executives need to assess market conditions quickly
- Reports and analyses between 300-500 words, extracting the most relevant and important items
- Visual language blends iOS design with financial data presentation conventions
- Green/red directional color semantics for market movements
- Clear distinction between factual data and AI-generated contextual analysis

### 10.5 Trends View

**Purpose:** Short-form intelligence about AI culture, emerging products, usage patterns, research frontiers, and viral developments — the most dynamic and visually rich view.

**Design Tone:** The most social-media-inspired view. Lighter, more visual, more diverse in content types. Still executive-grade in quality and relevance, but with more energy and variety.

**Content Types:**

*New AI Products & Apps*
- New AI-powered applications coming to market
- Brief description, key capabilities, relevance to the user's industry
- Visual-forward cards with app icons or screenshots

*Research & Capabilities*
- New AI capabilities being researched or announced
- Emerging techniques, architectural innovations, benchmark results
- Accessible explainers for technical developments

*Features & Launches*
- New product features from major AI providers (Anthropic, OpenAI, Google, etc.)
- Platform updates, API launches, capability expansions
- Implications for the user's industry

*Usage Patterns & Viral Trends*
- How people and businesses are using AI in notable ways
- Viral applications, surprising use cases, cultural phenomena
- Consumer adoption patterns and behavioral shifts

*Media-Rich Content*
- Podcast episode highlights (with playback capability)
- Interview excerpts and conference talk clips (via YouTube integration)
- Congressional hearings and regulatory proceedings relevant to AI
- Visual and video-forward presentation

**Interaction Pattern:**
- Vertical scrolling feed of varied-size content cards
- Visual content (images, video thumbnails) given prominent placement
- Quick-read content interspersed with deeper dive opportunities
- Save, share, and "Learn More" available on all content
- Engagement feels fluid and discovery-oriented — browsing, not hunting

---

## 11. Signature Features

### 11.1 Morning Briefing / Daily Digest

The anchor of the Hermes experience — a curated intelligence brief that synthesizes the most important developments across News, Markets, and Trends into a focused, 2-minute executive summary.

**Delivery:**
- Appears as an elegant, expandable banner on first open each morning
- Composed by Claude, drawing from all content ingested since the previous evening
- Personalized to the user's industry profile and interests

**Content Structure:**
- Lead item — the single most important development
- 3-5 additional key items spanning News, Markets, and Trends
- Market status summary
- One forward-looking item (upcoming event, earnings, regulatory decision)

**Voice Briefing Integration:**
- The morning briefing is the primary use case for Voice Briefing Mode
- Audio generation optimized for commute-length consumption (3-5 minutes)
- Natural narration pace with clear section transitions

### 11.2 The "Learn More" Intelligence Loop

Hermes's signature interaction pattern — turning highlighted keywords and concepts into doorways to deeper understanding.

**How It Works:**
1. Throughout all views, Claude identifies keywords, technical terms, and significant concepts in content
2. These terms are highlighted with a subtle, distinctive visual treatment
3. When a user taps a highlighted term, a contextual card expands with an AI-generated explainer
4. The explainer is concise (100-200 words), contextual (tailored to the user's expertise level), and self-contained
5. Within the explainer, additional terms may be highlighted for further exploration
6. The depth is bounded — a user can explore 2-3 levels deep before the system gently suggests returning to the main content

**Interaction Design:**
- Activation uses a distinctive haptic pattern — the "Hermes tap"
- Expansion animation is purposeful and elegant — the card grows from the tapped term
- Dismissal is intuitive: tap outside, swipe down, or tap the close indicator
- The intelligence loop should feel alive — like having a knowledgeable advisor at your elbow

**Examples:**
- In a news article about "transformer architectures in drug discovery," tapping "transformer architectures" generates an explainer of what transformers are, how they work conceptually, and why they're relevant to the article's context
- In a market analysis mentioning "EBITDA multiples," tapping generates an explainer of what EBITDA multiples represent, current norms for AI/tech companies, and why the mentioned multiple is notable
- In a trends piece about "retrieval-augmented generation," tapping generates a plain-language explainer of RAG, its advantages, and its current adoption patterns

### 11.3 Contextual Depth Controls

A global control that adjusts the information density across all views — matching Hermes to the user's current attention budget.

**Three Levels:**

**Brief**
- Headlines and one-line summaries
- Minimal enrichment (key insight only)
- Market data without extended analysis
- Scannable in under a minute per view
- For: quick status checks, between-meeting glances

**Standard** (Default)
- Full content cards with source badges and reading times
- Complete enrichment (summary, insights, takeaways, actions)
- Market analysis at standard depth
- The primary Hermes experience
- For: morning briefing, regular information consumption

**Deep**
- Extended analysis and full reports
- Comprehensive enrichment with additional context
- Detailed market data with historical comparison
- "Learn More" intelligence loop links pre-expanded
- For: research sessions, board prep, deep dives

**UI Treatment:**
- Toggle accessible from the Home view and via a persistent UI element
- Transition between levels is animated smoothly
- The current depth level is subtly indicated in the UI without being intrusive

### 11.4 Voice Briefing Mode

Audio conversion of Hermes content for hands-free consumption.

**Primary Use Cases:**
- Morning commute briefing
- Walking between meetings
- Exercise or travel time
- Accessibility support for visual impairment

**Capabilities:**
- Full morning briefing as audio
- Individual article summaries as audio
- Market summary as audio
- Playback controls: play, pause, skip section, adjust speed
- Background audio support (continues when app is backgrounded)

**Technical Approach:**
- Text-to-speech using Apple's AVSpeechSynthesizer or enhanced speech APIs
- Natural narration pacing with section transitions
- Optimized for the content types in Hermes (proper handling of numbers, percentages, company names)

### 11.5 Saved Items & Collections

A lightweight but powerful system for organizing content for later reference.

**Features:**
- Save any content item from any view with a single gesture
- Organize saved items into user-created collections (folders)
- Default collections: "Saved Items" (catch-all), "Board Prep," "Research"
- Collections available offline (all saved content is cached)
- Search within saved items

**Use Cases:**
- Board meeting preparation
- Research on a specific topic over time
- Sharing curated sets of content (V2)
- Personal knowledge management

### 11.6 Reading Time Estimates

Every piece of content in Hermes displays an estimated reading time.

**Calculation:**
- Based on word count and content complexity
- Adjusted for the current Contextual Depth setting
- Displayed consistently across all views

**Purpose:**
- Enables micro-decisions about time allocation
- Signals respect for the executive's schedule
- Sets expectations before engagement

### 11.7 Content Quality Scoring

An internal scoring system that drives content ranking and surfacing decisions.

**Scoring Dimensions:**
- Source reputation (established credibility rating per source)
- Recency (fresher content weighted higher for news; less so for research)
- Relevance (alignment with user's industry profile and interests)
- Uniqueness (prioritizing original reporting over aggregated coverage)
- Engagement patterns (learning from what similar profiles find valuable)

**Transparency:**
- The scoring methodology is accessible to users via a dedicated UI section
- Each content item displays its primary source with a credibility indicator
- Users can understand why content surfaced and how quality is assessed
- This transparency is a trust mechanism — executives evaluate methods, not just results

---

## 12. AI Intelligence Layer

### 12.1 Core AI Provider

**Anthropic Claude API** is the exclusive AI intelligence provider for Hermes. Claude powers every intelligent function in the application:

- Content curation and relevance ranking
- Summary generation (200-400 words for news, 300-500 for markets)
- Key Insight extraction ("so what")
- Key Takeaway distillation (main points to retain)
- Suggested Action generation (actionable next steps)
- Related Content identification (thematic connections)
- "Learn More" explainer generation (contextual definitions and explanations)
- Report generation (on-demand analytical reports)
- Morning briefing composition (daily digest synthesis)
- Personalization ranking (persona-aligned content ordering)

### 12.2 Dual AI Function Model

**Curation AI**
The process of fetching raw content from external sources and transforming it into a ranked, relevant, personalized content stream.

Responsibilities:
- Evaluating incoming content against the user's persona profile
- Scoring content for relevance, quality, and timeliness
- Deduplicating coverage of the same event from multiple sources
- Ranking content for display priority within each view
- Identifying cross-view connections (a news story that has market implications)

**Generation AI**
The process of creating new content — summaries, reports, insights, explainers — from source material.

Responsibilities:
- Generating article summaries at specified length and depth
- Extracting key insights and takeaways
- Composing the daily morning briefing
- Generating on-demand reports
- Producing "Learn More" explainers
- Creating suggested actions calibrated to the user's industry

### 12.3 Prompt Engineering Strategy

All prompts to Claude incorporate:
- **User persona context** — industry, interests, role-appropriate language
- **Output format specification** — structured responses that map to UI components
- **Source attribution requirements** — maintaining provenance through the enrichment process
- **Depth calibration** — adjusting detail level based on the Contextual Depth setting
- **Tone consistency** — professional, concise, executive-appropriate language

Prompts will be version-controlled and systematically refined based on output quality assessment.

### 12.4 AI Quality Assurance

- Validation of structured output format before UI rendering
- Sanity checks on generated summaries (length, relevance, coherence)
- Graceful handling of malformed or unexpected AI responses
- Fallback to raw content display if AI enrichment fails
- Monitoring of AI response quality over time

### 12.5 Cost Management

Claude API usage is the primary variable cost for Hermes:
- Efficient prompt design to minimize token usage
- Caching of generated enrichments (same article doesn't get summarized multiple times)
- Lazy enrichment — summaries generated on-demand when a user expands content, not pre-generated for all content
- Batch processing where possible (morning briefing, periodic ranking updates)
- Token budgets per operation type
- Usage monitoring and optimization over time

---

## 13. Content Strategy & Source Taxonomy

### 13.1 Source Quality Requirements

Hermes serves C-suite executives. Every piece of content reflects on Hermes's credibility. Source selection is therefore a critical quality gate.

**Requirements for content sources:**

**Reputation** — the source must be recognized and respected in its domain. Established publications, peer-reviewed journals, regulatory bodies, major financial data providers.

**Editorial standards** — the source must maintain editorial oversight. Unmoderated, user-generated content platforms are not primary sources (they may be signals for trend detection).

**Accuracy track record** — the source must have a demonstrated commitment to factual accuracy and corrections.

**Timeliness** — the source must provide current information with clear timestamps and update practices.

**Attribution** — the source must practice proper attribution and sourcing in its own reporting.

### 13.2 Source Categories

**Tier 1: Primary Sources (Highest credibility)**
- Major wire services (Reuters, AP)
- Financial regulatory filings (SEC EDGAR)
- Academic databases (arXiv, Semantic Scholar)
- Official company announcements and press releases
- Government and regulatory body publications

**Tier 2: Established Publications (High credibility)**
- Major technology publications (TechCrunch, The Verge, Wired, Ars Technica, MIT Technology Review)
- Financial publications (Financial Times, Wall Street Journal — via summary/RSS)
- Industry-specific trade publications
- Established industry analyst reports

**Tier 3: Curated Community Sources (Moderate credibility, high signal)**
- Hacker News (community signal for trending topics)
- Product Hunt (new product launches)
- GitHub Trending (open-source project momentum)
- Selected industry newsletters and blogs from recognized experts

**Tier 4: Multimedia Sources (Contextual credibility)**
- YouTube (official channels, verified creators, conference recordings)
- Podcast directories (established tech and AI podcasts)
- Congressional/regulatory hearing recordings

### 13.3 Content Types Across Views

| Content Type | Views | Source Tiers | Enrichment Level |
|---|---|---|---|
| Breaking news | News, Home | Tier 1-2 | Full enrichment on expand |
| Analysis & opinion | News (Op-Eds) | Tier 2-3 | Full enrichment on expand |
| Scholarly research | News (Scholarly) | Tier 1 | Full enrichment on expand |
| Market data | Markets, Home | Tier 1-2 | Contextual analysis |
| Company profiles | Markets | Tier 1-2 | AI-generated analysis |
| M&A activity | Markets (M&A) | Tier 1-2 | Full enrichment |
| Product launches | Trends | Tier 2-3 | Brief enrichment |
| Cultural trends | Trends | Tier 2-4 | Brief enrichment |
| Multimedia | Trends | Tier 2-4 | Metadata + summary |
| Generated reports | Reports | Claude (Tier 1-2 sources) | Self-contained |
| Morning briefing | Home | All tiers (curated) | Synthesized |

### 13.4 RSS Feed Strategy

RSS feeds serve as a cost-free, broad-coverage content ingestion mechanism:

- Curated list of RSS feeds from reputable sources, organized by content category
- Feeds parsed and normalized into a standard content model
- Claude processes raw feed content into enriched, personalized intelligence
- Feed list is configurable server-side for updates without app releases
- Feed health monitoring — detect and handle stale or broken feeds

**Initial RSS Feed Targets:**
- Reuters Technology section
- TechCrunch
- MIT Technology Review
- Ars Technica
- The Verge
- Wired (AI/Technology sections)
- VentureBeat (AI section)
- AI-specific blogs from Anthropic, OpenAI, Google AI, Meta AI research
- Industry-specific feeds based on user taxonomy selections

---

## 14. API Strategy & Data Sources

### 14.1 Guiding Principles

**Lean integration surface.** One to two APIs per content category. Fewer, well-integrated sources produce better results than many loosely connected ones.

**No user-incurred API costs beyond Anthropic.** The business model ensures users pay only for Claude's intelligence layer. All other data sources use free tiers, free APIs, or cost-absorbed integrations.

**Free first.** Where free sources provide adequate quality, use them. Paid sources are reserved for capabilities that free alternatives cannot match.

**Scalable foundation.** The API abstraction layer supports adding new sources in future versions without architectural changes.

### 14.2 API Integrations by Category

#### News & Content Sources

**NewsAPI**
- Role: Primary news aggregation for technology and AI headlines
- Capabilities: Keyword search, category filtering, source filtering, date range queries
- Coverage: 80,000+ sources globally, strong tech/AI coverage
- Tier: Free (100 requests/day for development; paid plans for production)
- Integration priority: Essential for V1 Core

**arXiv API**
- Role: Academic and research paper access for scholarly content in the News view
- Capabilities: Full-text search, category browsing, metadata access
- Coverage: Comprehensive AI/ML research paper repository
- Tier: Free, no authentication required
- Integration priority: Essential for V1 Core — differentiates Hermes with scholarly depth

#### Markets & Financial Data

**Alpha Vantage**
- Role: Stock data, company fundamentals, economic indicators
- Capabilities: Real-time and historical prices, company overview, income statements, balance sheets, economic indicators
- Coverage: US and international markets
- Tier: Free (25 requests/day); premium tiers available
- Integration priority: Essential for V1 Core

**Finnhub**
- Role: Real-time quotes, company profiles, M&A news, SEC filings
- Capabilities: Real-time prices, company profiles, M&A data, financial news, SEC filings
- Coverage: Global markets with strong US coverage
- Tier: Free (60 calls/minute)
- Integration priority: Essential for V1 Core

#### Trends & Culture

**Product Hunt API**
- Role: New AI product and app launches
- Capabilities: Product listings, descriptions, categories, upvotes, maker information
- Coverage: Comprehensive for tech product launches
- Tier: Free with authentication
- Integration priority: V1 Complete

**YouTube Data API**
- Role: Surfacing relevant video content — interviews, hearings, conference talks
- Capabilities: Search, video metadata, channel information, thumbnails
- Coverage: Comprehensive video content
- Tier: Free (10,000 units/day)
- Integration priority: V1 Complete

#### AI Intelligence Layer

**Anthropic Claude API**
- Role: The core intelligence engine for all AI functions
- Capabilities: Text generation, summarization, analysis, structured output, long-context processing
- Coverage: Comprehensive language understanding and generation
- Tier: Usage-based pricing (the single user-incurred API cost)
- Integration priority: Essential — foundational to all features

#### Supplementary / Apple Ecosystem

**Apple WeatherKit**
- Role: Location and climate context for industry-relevant intelligence
- Capabilities: Current weather, forecasts, historical normals, severe weather alerts
- Coverage: Global
- Tier: Free tier (500,000 calls/month with Apple Developer membership)
- Integration priority: V1 Complete

**Apple MapKit**
- Role: Geographic context for company operations, M&A deal locations
- Capabilities: Location display, geocoding, region information
- Tier: Included with Apple Developer membership
- Integration priority: V1 Complete

**Apple EventKit**
- Role: Calendar-aware intelligence — surfacing relevant content before meetings
- Capabilities: Calendar event access (with user permission), company name extraction
- Tier: System framework, no API cost
- Integration priority: V1 Complete

### 14.3 API Abstraction Architecture

All external data sources connect through a unified abstraction layer:

```
┌─────────────────────────────────────────────────────┐
│                  Content Service                     │
│          (Unified interface for all content)         │
└────────────┬───────────────────────────┬────────────┘
             │                           │
    ┌────────▼────────┐        ┌────────▼────────┐
    │  News Provider   │        │ Market Provider  │
    │  Protocol        │        │ Protocol         │
    └────────┬────────┘        └────────┬────────┘
             │                           │
    ┌────────▼────────┐        ┌────────▼────────┐
    │  NewsAPI Impl.   │        │ AlphaVantage Impl│
    │  arXiv Impl.     │        │ Finnhub Impl.    │
    │  RSS Impl.       │        │                  │
    └─────────────────┘        └──────────────────┘
```

This abstraction enables:
- Adding new providers without changing consuming code
- Swapping providers if business needs change
- Testing with mock providers
- Graceful fallback if a provider is unavailable

---

## 15. Apple Ecosystem Integrations

### 15.1 Strategy

Apple's ecosystem provides powerful capabilities that enhance Hermes without additional API costs. These integrations make Hermes feel like a native member of the iOS ecosystem rather than a standalone application.

### 15.2 System Integrations

**WeatherKit**
- Provides location-based climate context
- Use case: Agriculture tech CEO sees weather impacts on operational regions
- Use case: Energy sector executive sees weather patterns affecting renewable generation
- Use case: Any executive with location-sensitive operations gets contextual alerts

**MapKit**
- Geographic visualization of company operations and M&A activity
- Use case: M&A deal visualization showing geographic overlap or expansion
- Use case: Company profile enrichment with operational geography

**EventKit**
- Calendar-aware intelligence with user permission
- Use case: "You have a meeting with [Company] tomorrow — here's recent intelligence"
- Use case: Pre-meeting briefing generated from calendar context
- Privacy-sensitive: requires explicit user opt-in, data processed locally

**Siri / Shortcuts Integration**
- "Hey Siri, give me my Hermes briefing"
- Shortcuts actions: get daily brief, generate report on topic, check markets
- Deepens system integration and hands-free utility

**Share Extensions**
- Share from any app to save content to Hermes collections
- Share from Hermes to any app (reports, summaries, articles)

**Spotlight Integration**
- Hermes content searchable via system Spotlight
- Saved items, recent reports, and collections indexed
- Deep links back into specific Hermes content

**Widget Support**
- Home Screen widget with daily briefing summary
- Lock Screen widget with market snapshot
- Multiple widget sizes for different information density preferences

---

## 16. Notification Architecture

### 16.1 Philosophy

Notifications are interruptions. Every notification must justify its interruption by delivering value that couldn't wait. For C-suite executives, unsolicited interruptions are particularly costly — every notification competes with strategic thought, important conversations, and focused work.

Hermes earns notification trust by being restrained, valuable, and configurable.

### 16.2 Default Notification Schedule — Three Curated Touchpoints

**Morning Brief** (configurable time, default 7:00 AM)
- The daily intelligence digest — the anchor notification
- Summarizes overnight developments, market openings, and the day's most significant content
- Rich notification with preview content — valuable even without opening the app
- The most important notification; the one most users will keep even if they reduce others

**Midday Update** (configurable time, default 12:30 PM)
- Notable developments since the morning briefing
- Mid-session market update
- Any new high-relevance content that surfaced since morning
- Shorter than morning brief — a checkpoint, not a full briefing

**Evening Horizon** (configurable time, default 6:00 PM)
- End-of-day market summary with directional indicators
- Forward-looking items: upcoming earnings, regulatory decisions, events
- Preview of developing stories to watch
- Closes the information loop for the day

### 16.3 User-Configurable Tiers

**Minimal**
- Morning brief only
- One notification per day
- For executives who check Hermes proactively

**Standard** (Default)
- Three curated touchpoints (morning, midday, evening)
- The recommended balance of informed and uninterrupted

**Active**
- Three touchpoints plus breaking news alerts
- Breaking news triggers are specifically defined:
  - Major market index movements beyond a defined threshold percentage
  - Significant M&A deals in the user's watched industries above a defined valuation
  - Major regulatory actions affecting AI/technology
  - Significant company events for watched companies
- For executives who want maximum awareness

**Custom**
- Full control over which notifications are active
- Individual time configuration for each touchpoint
- Category-level control (e.g., market alerts but not news)
- Frequency options beyond the three defaults

### 16.4 Notification Design

Every notification is a self-contained micro-briefing:
- Rich notification with preview content
- Valuable at a glance — scanning the notification provides intelligence
- Tap to go deeper — opens directly to the relevant content in Hermes
- Never a vague teaser ("You have updates!") — always specific and informative

---

## 17. Offline Architecture

### 17.1 Philosophy

Executives travel. They're on flights, in areas with poor connectivity, between meetings in buildings with spotty reception. Hermes should remain useful in these conditions.

### 17.2 What Works Offline

- **Morning briefing** — cached on generation, available until refreshed
- **Previously viewed content** — any content the user has expanded/read is cached
- **Saved collections** — all saved items are available offline
- **Previously generated reports** — cached after generation
- **User preferences and profile** — stored on-device, always available

### 17.3 What Requires Connectivity

- **New content refresh** — fetching fresh content from APIs and RSS feeds
- **Report generation** — requires Claude API access
- **"Learn More" intelligence loop** — requires Claude API for new explainers (previously generated explainers are cached)
- **Real-time market data** — requires API access
- **Voice briefing generation** — if using cloud-based speech synthesis

### 17.4 Offline UX

- Clear but non-intrusive indication of offline status
- Cached content displays normally with a subtle "cached" indicator
- Attempting connectivity-required features shows helpful messaging with retry option
- Automatic refresh when connectivity is restored

---

## 18. Privacy Architecture

### 18.1 Core Principle

**"Hermes knows your preferences but doesn't know your identity."**

Privacy is a prerequisite for Hermes, not a feature. C-suite executives handle sensitive strategic information, and the application that serves them must be architected to respect this reality at every level.

### 18.2 Privacy Design Rules

**On-device first.** Personalization data — industry profile, interests, interaction patterns, saved items — resides on the user's device. This data shapes the Hermes experience locally and is not transmitted to Hermes servers.

**Minimal data in API calls.** When content is sent to Claude for enrichment, the prompt includes persona context (industry, interests) but not personally identifiable information. The API sees "a healthcare executive interested in AI-driven diagnostics," not "Jane Smith, CEO of MedTech Corp."

**No tracking.** Hermes does not track users across sessions for advertising, profiling, or data monetization purposes. Usage analytics, if implemented, are aggregated and anonymized.

**User control.** Users can view, modify, and delete all stored preferences and data. Data deletion is immediate and complete.

**Transparent data practices.** A clear, non-legalistic privacy explanation is accessible within the app. Users understand what data exists, where it resides, and how it's used.

### 18.3 Data Classification

| Data Type | Storage | Transmission | User Control |
|---|---|---|---|
| Industry profile | On-device | As context in API prompts (anonymized) | View, edit, delete |
| Interest selections | On-device | As context in API prompts (anonymized) | View, edit, delete |
| Interaction patterns | On-device | Never transmitted | View, reset |
| Saved collections | On-device | Never transmitted | View, edit, delete |
| Notification preferences | On-device | Never transmitted | View, edit, reset |
| Generated reports | On-device (cached) | Content sent for generation (anonymized) | View, delete |
| API credentials | On-device (Keychain) | Sent only to respective API providers | View, delete |

---

## 19. Content Quality & Trust Framework

### 19.1 The Trust Equation

Trust in Hermes = Source Quality × Transparency × Consistency

**Source quality** ensures what surfaces is credible. **Transparency** ensures users can verify credibility for themselves. **Consistency** ensures the experience is reliable over time.

### 19.2 Source Provenance as First-Class UI

Every piece of content in Hermes displays its source with visual credibility indicators:
- Source name and logo/icon
- Source tier indicator (subtle visual treatment)
- Publication timestamp
- Direct link to original source material

Users can always evaluate the underlying source. Hermes curates and enriches, but never obscures origin.

### 19.3 AI Transparency

When content is AI-generated or AI-enriched, the UI clearly distinguishes between:
- **Source material** — content from the original publication
- **AI-generated enrichment** — summaries, insights, takeaways, and actions produced by Claude

This distinction is visual (different section treatments, subtle labeling) and consistent across all views. The user always knows what came from a source and what Hermes's AI intelligence contributed.

### 19.4 Quality Scoring Transparency

The content quality scoring system is accessible to users:
- A dedicated section in Settings or an information panel explains how content is scored
- Scoring dimensions are described in plain language
- Users understand why certain content surfaces above others
- This transparency turns the algorithm into a feature rather than a mystery

---

## 20. Version Strategy & Build Phasing

### 20.1 Phasing Philosophy

Hermes V1 is ambitious by design — the vision demands breadth across five views, depth through AI enrichment, and polish through premium interaction design. To manage this ambition responsibly, V1 is subdivided into two internal phases: V1 Core and V1 Complete.

Both phases ship as V1. The distinction is internal — a practical build sequence that ensures we achieve functional value before layering in polish and secondary features.

### 20.2 V1 Core — Functional and Valuable

V1 Core delivers the essential Hermes experience: all five views, Claude enrichment, onboarding, core personalization, and fundamental reliability.

**Included in V1 Core:**
- Onboarding wizard (two-layer: industry + interests)
- Home view with morning briefing and aggregated content
- News view with date-based organization, content categories, and full enrichment model
- Markets view with both Markets and M&A sub-tabs, company profiles
- Report generation with PDF export and sharing
- Trends view with short-form content and multimedia
- Anthropic Claude API integration (all enrichment functions)
- NewsAPI integration
- arXiv API integration
- Alpha Vantage integration
- Finnhub integration
- RSS feed ingestion and processing
- Basic notification support (morning briefing notification)
- Offline caching for viewed content and briefings
- Source provenance display on all content
- Light/dark mode support
- Fundamental accessibility (VoiceOver, Dynamic Type)

### 20.3 V1 Complete — Polish and Secondary Features

V1 Complete adds the features that elevate Hermes from functional to exceptional.

**Added in V1 Complete:**
- Voice Briefing Mode
- Contextual Depth Controls (Brief / Standard / Deep)
- Saved Items & Collections
- Watch List (Markets)
- "Learn More" intelligence loop with full animation treatment
- Content Quality Scoring with transparency UI
- Reading time estimates on all content
- Full notification architecture (three touchpoints + configurable tiers)
- Apple WeatherKit integration
- Apple MapKit integration
- Apple EventKit integration
- Product Hunt API integration
- YouTube Data API integration
- Widget support (Home Screen and Lock Screen)
- Siri / Shortcuts integration
- Share Extensions
- Spotlight integration
- Advanced haptic vocabulary
- Full animation and motion design
- On This Day in Tech (Home view section)

### 20.4 V2 — Expansion

**Planned for V2:**
- Team sharing and collaborative capabilities
- Multi-user organizational features
- Shared collections and briefings
- Team-level personalization and administration
- Additional API integrations based on V1 learnings
- Industry taxonomy expansion based on user patterns

### 20.5 Build Sequence Rationale

The V1 Core → V1 Complete sequence ensures:
1. Core value is achievable and testable early
2. AI enrichment pipeline is validated before adding complexity
3. API integrations are stable before adding supplementary sources
4. The fundamental UX is right before layering premium interactions
5. Each phase is independently valuable — if V1 Core ships, users get genuine value

---

## 21. Documentation Suite — Build Sequence

The following documents will be developed in sequence, each building on the last. Together, they form the complete specification for implementing Hermes.

### Document 1: Product Context & Vision
The strategic "why" document. Captures the problem, vision, audience, value proposition, and design philosophy. Serves as the North Star for all subsequent documents.

### Document 2: Product Requirements Document (PRD)
Detailed feature specifications with acceptance criteria. User stories capturing key workflows. Prioritization framework aligning to V1 Core / V1 Complete / V2. Success metrics and measurement approach.

### Document 3: Content Strategy & Source Taxonomy
What Hermes ingests and how it qualifies content. Source evaluation criteria, content categories, RSS feed specifications, content quality scoring methodology. The intelligence that distinguishes Hermes from a news reader.

### Document 4: Technical Architecture Document
System design, component architecture, data flow, state management, caching strategy, offline architecture. Technology stack decisions with rationale. Architecture Decision Records for all significant choices.

### Document 5: API Integration Specification
Concrete integration details for each data source. Authentication flows, request/response formats, rate limiting, error handling, cost management. Mock data structures for development and testing.

### Document 6: Data & AI Pipeline Architecture
The intelligence layer specification. How content flows from raw source to enriched, personalized intelligence. Prompt engineering strategy, curation algorithms, generation templates, quality assurance. Claude API usage patterns and cost optimization.

### Document 7: Onboarding & Personalization Engine Specification
The persona system specification. Industry taxonomy structure, onboarding flow design, preference model, progressive personalization logic, default presets per industry.

### Document 8: UI/UX Design Specification
View-by-view design specification. Screen inventory, component library, interaction patterns, animation specifications, design constants, state designs (empty, loading, error, loaded). Accessibility annotations. Design system documentation.

### Document 9: Implementation Guide & Development Roadmap
Phased build plan with V1 Core / V1 Complete milestones. Segment breakdown, dependency mapping, file structure, key implementation patterns, verification checkpoints. The actionable blueprint for Antigravity code generation.

---

## 22. Success Criteria

### 22.1 Product Success

- Executives report that Hermes saves them 30+ minutes daily in information gathering
- Morning briefing becomes part of daily routine (>5 days/week usage)
- Report generation is used at least weekly for board prep or strategic research
- Users maintain and reference their saved collections actively
- Source trust is high — users are confident in content credibility

### 22.2 Technical Success

- App launches to interactive state in under 2 seconds
- Content refresh completes within hourly cadence reliably
- Claude API integration operates at >95% success rate
- Offline mode provides full functionality for cached content
- Memory usage remains within iOS best practices
- No crash-inducing bugs in production

### 22.3 Design Success

- Users describe the experience as "premium," "elegant," or "sophisticated"
- Navigation is intuitive — users find content without training
- The "Learn More" intelligence loop is used regularly and valued
- Contextual Depth Controls match users to their current attention budget
- Voice Briefing Mode is adopted for commute and travel use

### 22.4 Business Success

- User acquisition through word-of-mouth referral
- Low churn — users who onboard remain active
- Positive App Store reviews emphasizing quality and intelligence
- Foundation established for V2 team and enterprise features

---

## Appendix A: Industry Taxonomy — Initial Framework

The following taxonomy represents the initial set of industries available during onboarding. This is a living system designed for server-side updates.

**Primary Sectors:**

| Sector | Sub-Sectors (Examples) |
|---|---|
| Technology & Software | AI/ML Infrastructure, Enterprise SaaS, Developer Tools, Cloud Computing, Cybersecurity |
| Financial Services | Banking, Investment Management, Insurance, Payments, FinTech |
| Healthcare & Life Sciences | Pharmaceuticals, Biotechnology, Medical Devices, Digital Health, HealthTech |
| Energy & Sustainability | Renewable Energy, Oil & Gas, Utilities, CleanTech, Carbon Technology |
| Manufacturing & Industrial | Automotive, Aerospace, Semiconductors, Industrial Automation, Robotics |
| Retail & Consumer | E-Commerce, Consumer Brands, Supply Chain, Retail Technology |
| Media & Entertainment | Streaming, Gaming, Publishing, Advertising Technology |
| Telecommunications | Wireless, Broadband, Network Infrastructure, 5G/6G |
| Transportation & Logistics | Autonomous Vehicles, Shipping, Aviation, Mobility, Supply Chain |
| Agriculture & Food Technology | Precision Agriculture, Food Processing, AgriTech, Sustainability |
| Education & EdTech | Higher Education, K-12, Corporate Training, Learning Platforms |
| Government & Public Sector | Defense, Intelligence, Civic Technology, RegTech, Policy |
| Real Estate & PropTech | Commercial Real Estate, Residential, Property Technology, Smart Buildings |
| Legal & RegTech | Legal Technology, Regulatory Compliance, Contract Intelligence |
| Aerospace & Defense | Space Technology, Defense Systems, Satellite, Drone Technology |

**Cross-Sector Tags:**
- AI Ethics & Governance
- Data Privacy & Security
- Sustainability & ESG
- Digital Transformation
- Emerging Markets
- Startup Ecosystem

---

## Appendix B: Content Enrichment Model — Detailed Specification

### The Enrichment Stack

Every piece of content in Hermes, regardless of source or view, can receive the following enrichment layers:

**Layer 1: AI-Generated Summary** (200-400 words for news; 300-500 for markets)
A comprehensive summary that captures the essential substance of the source material. Written in executive-appropriate language. Structured for skimmability.

**Layer 2: Key Insight** ("So What?")
A single, focused statement that answers "Why should this executive care?" Calibrated to the user's industry profile — the same article generates different key insights for different personas.

**Layer 3: Key Takeaways** (3-5 bullet points)
The main points to retain. Actionable, specific, and ordered by importance. Not just a summary of the summary — each takeaway stands independently as a retainable fact or conclusion.

**Layer 4: Related Content**
Navigation links to thematically similar or contextually connected content within Hermes. Enables discovery and connection-making across sources and content types.

**Layer 5: Suggested Actions**
Actionable next steps the executive might consider:
- "Learn more about [technical concept]" — triggers the intelligence loop
- "Watch [company] stock performance" — links to Markets view
- "Review [related topic] trends" — links to Trends view
- "Generate a report on [topic]" — links to Report Generation
- "Save for board prep" — adds to collections

**Layer 6: Source Attribution**
Complete provenance information:
- Original publication name and credibility indicator
- Author (when available)
- Publication date and time
- Direct link to original source
- Source tier classification

### Enrichment Triggers

Not all content is enriched at all times — enrichment is a resource that requires Claude API calls:

- **Pre-enriched:** Morning briefing items, featured content on Home view
- **On-demand enriched:** Content expanded by the user (tap to reveal full enrichment)
- **Cached enrichment:** Once generated, enrichment is cached and reused
- **Depth-responsive:** Enrichment depth adjusts to the Contextual Depth setting

---

## Appendix C: Competitive Landscape & Differentiation

### Key Competitors and How Hermes Differs

**Apple News / Google News / Flipboard**
- Broad general news aggregation
- No AI enrichment or intelligence layer
- No persona-driven executive personalization
- No on-demand report generation
- No market data integration
- **Hermes differentiator:** AI intelligence layer, executive personalization, unified intelligence across content types

**Bloomberg Terminal / Reuters Eikon**
- Professional-grade financial data
- Designed for traders and financial analysts, not general C-suite
- Expensive ($20,000+/year)
- Dense interfaces optimized for data, not executive workflows
- **Hermes differentiator:** Executive-friendly design, cross-domain intelligence (not just financial), mobile-first, accessible pricing

**CB Insights / PitchBook**
- Research-grade business intelligence
- Designed for research teams, not individual executives
- Enterprise pricing and complex interfaces
- Strong data but limited AI-driven personalization
- **Hermes differentiator:** Individual executive personalization, AI-powered enrichment, mobile-first, daily briefing model

**AI Newsletters (The Batch, TLDR, Import AI)**
- Curated AI content from expert perspectives
- One-directional, not interactive
- Not personalized to individual executive profiles
- No on-demand report generation or market data
- **Hermes differentiator:** Interactive, personalized, multi-source, cross-domain, on-demand intelligence

**Perplexity AI / ChatGPT**
- Powerful Q&A and research capabilities
- General-purpose, not executive-tuned
- No proactive intelligence delivery (user must query)
- No market data integration or industry personalization
- **Hermes differentiator:** Proactive daily intelligence, persona-driven without prompting, structured executive experience, market data integration

---

## Appendix D: Glossary of Terms

| Term | Definition |
|---|---|
| **AI Enrichment** | The process of transforming raw content into intelligence through AI-generated summaries, insights, takeaways, and actions |
| **Content Card** | The UI component displaying a single content item in any view |
| **Contextual Depth** | The user-selectable level of information density (Brief / Standard / Deep) |
| **Curation AI** | The AI function of fetching, filtering, ranking, and personalizing content |
| **Daily Digest** | See Morning Briefing |
| **Generation AI** | The AI function of creating new content (summaries, reports, explainers) |
| **Intelligence Loop** | See "Learn More" Intelligence Loop |
| **"Learn More" Intelligence Loop** | Hermes's signature interaction where highlighted terms generate contextual AI explainers |
| **Morning Briefing** | The curated daily intelligence summary presented on first open each morning |
| **Persona** | The combination of industry profile, interests, and preferences that shapes a user's Hermes experience |
| **Provenance** | The source attribution and credibility information displayed for all content |
| **Quality Score** | The internal metric combining source reputation, relevance, recency, and uniqueness |
| **V1 Core** | The first internal build phase delivering essential Hermes functionality |
| **V1 Complete** | The second internal build phase adding polish and secondary features |
| **Watch List** | User-curated list of pinned companies, stocks, and M&A targets in the Markets view |

---

*This document serves as the foundational reference for all subsequent Hermes documentation. Every architectural decision, feature specification, and design choice in the documentation suite traces back to the vision, principles, and decisions captured here.*

*Document Version: 1.0*  
*Date: February 2026*  
*Status: Approved — Ready for Documentation Development*
