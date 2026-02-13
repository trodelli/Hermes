# Hermes — Content Strategy & Source Taxonomy

**Document Type:** Content Strategy & Source Taxonomy
**Version:** 1.0
**Date:** February 2026
**Status:** Draft — Derived from Foundation Vision v1.0
**Parent Document:** HERMES_FOUNDATION_VISION.md
**Classification:** Intelligence Reference — Defines what Hermes ingests, how it qualifies content, and the taxonomies that organize intelligence

---

> *"The quality of intelligence is determined before the first word is summarized — at the moment a source is admitted or rejected."*

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Content Philosophy](#2-content-philosophy)
3. [Source Evaluation Framework](#3-source-evaluation-framework)
4. [Source Tier System](#4-source-tier-system)
5. [Source Registry — News & Analysis](#5-source-registry--news--analysis)
6. [Source Registry — Scholarly & Research](#6-source-registry--scholarly--research)
7. [Source Registry — Markets & Financial](#7-source-registry--markets--financial)
8. [Source Registry — Trends & Culture](#8-source-registry--trends--culture)
9. [Source Registry — Multimedia](#9-source-registry--multimedia)
10. [RSS Feed Strategy & Specifications](#10-rss-feed-strategy--specifications)
11. [Content Type Taxonomy](#11-content-type-taxonomy)
12. [Industry Taxonomy — Complete Specification](#12-industry-taxonomy--complete-specification)
13. [Content Quality Scoring Methodology](#13-content-quality-scoring-methodology)
14. [Content Lifecycle Management](#14-content-lifecycle-management)
15. [Content Deduplication Strategy](#15-content-deduplication-strategy)
16. [Content Freshness & Cadence](#16-content-freshness--cadence)
17. [Source Health Monitoring](#17-source-health-monitoring)
18. [Content Governance & Editorial Standards](#18-content-governance--editorial-standards)
19. [Future Content Expansion](#19-future-content-expansion)
20. [Appendix A: Initial RSS Feed Registry](#appendix-a-initial-rss-feed-registry)
21. [Appendix B: Source Credibility Scoring Rubric](#appendix-b-source-credibility-scoring-rubric)
22. [Appendix C: Content Normalization Schema](#appendix-c-content-normalization-schema)

---

## 1. Purpose & Scope

### 1.1 Document Purpose

This document defines the intelligence that flows into Hermes — what content is admitted, how it is evaluated, how it is categorized, and the standards it must meet. If the Foundation Vision is the "why" of Hermes and the PRD is the "what," this document is the "which" — which information earns the right to reach an executive's attention.

Content strategy is not an afterthought. It is the foundation upon which Hermes's credibility rests. Every piece of content that surfaces in the application reflects on Hermes's judgment. A single unreliable source undermines the trust that makes the entire product valuable.

### 1.2 Document Scope

This document covers:

- Source evaluation and admission criteria
- The four-tier source classification system
- Complete source registries by content domain
- RSS feed specifications and management
- Content type and industry taxonomies
- Quality scoring methodology
- Content lifecycle, deduplication, and freshness policies
- Source health monitoring and governance

### 1.3 Relationship to Other Documents

| Document | Relationship |
|----------|-------------|
| Foundation Vision | Source of all content strategy decisions — this document expands and operationalizes |
| PRD | Defines requirements this document fulfills — content types, refresh cadence, quality scoring |
| API Integration Specification | Implements the technical connections to sources defined here |
| Data & AI Pipeline Architecture | Processes content according to the rules defined here |

---

## 2. Content Philosophy

### 2.1 The Trust Imperative

Hermes serves C-suite executives — individuals who make high-stakes decisions based on the intelligence they consume. The content Hermes delivers must meet the standard these executives apply to their most trusted advisors: accurate, timely, sourced, contextual, and honest about uncertainty.

This creates a simple but demanding principle: **every source must earn admission, and every piece of content must justify its presence.**

### 2.2 Guiding Principles

**Intelligence Over Volume**
More content is not better content. Hermes's value proposition is curation — surfacing what matters and suppressing what doesn't. The content strategy optimizes for signal density, not content count.

**Provenance Is Non-Negotiable**
Every piece of content in Hermes displays its source. Users can always trace intelligence back to its origin. This transparency means source quality is always visible — there is nowhere for weak sources to hide.

**Breadth With Depth**
Hermes covers a spectrum from breaking news to academic research to market data to cultural trends. This breadth is intentional — it enables the cross-domain connections that create executive insight. But breadth never comes at the cost of depth. Each content domain is sourced from the best available providers.

**Living System**
Content sources evolve. Publications emerge and decline. APIs launch and deprecate. The content strategy is a living system — monitored, evaluated, and updated continuously.

### 2.3 Content Domains

Hermes operates across five content domains, each serving a distinct intelligence function:

| Domain | Intelligence Function | Views Served |
|--------|----------------------|-------------|
| **News & Analysis** | What is happening in AI and technology | News, Home |
| **Scholarly & Research** | What is being discovered and developed | News (Scholarly), Home |
| **Markets & Financial** | How markets are responding and valuing | Markets, Home |
| **Trends & Culture** | How AI is being adopted and perceived | Trends, Home |
| **Multimedia** | Expert perspectives and regulatory proceedings | Trends |

---

## 3. Source Evaluation Framework

### 3.1 Evaluation Dimensions

Every source considered for Hermes is evaluated across six dimensions before admission. This evaluation is documented and reviewed periodically.

**Dimension 1: Reputation**
Is the source recognized and respected in its domain?

| Rating | Criteria |
|--------|----------|
| Excellent | Industry-leading publication, globally recognized, cited by other major sources |
| Good | Well-established publication, recognized within its domain, consistent readership |
| Adequate | Known publication, acceptable quality, may have limited reach |
| Insufficient | Unknown, unproven, or poor reputation — not admitted |

**Dimension 2: Editorial Standards**
Does the source maintain editorial oversight and accountability?

| Rating | Criteria |
|--------|----------|
| Excellent | Professional editorial team, published standards, corrections policy, bylined articles |
| Good | Identifiable editorial process, named editors, responsive to corrections |
| Adequate | Some editorial oversight, may rely partly on community moderation |
| Insufficient | No editorial oversight, unmoderated user-generated content — not admitted as primary source |

**Dimension 3: Accuracy Track Record**
Does the source demonstrate commitment to factual accuracy?

| Rating | Criteria |
|--------|----------|
| Excellent | Documented fact-checking process, minimal retractions, corrections published prominently |
| Good | Generally accurate, occasional errors handled responsibly |
| Adequate | Mostly accurate, some concerns about verification practices |
| Insufficient | History of inaccuracies, misleading content, or uncorrected errors — not admitted |

**Dimension 4: Timeliness**
Does the source provide current information with clear temporal context?

| Rating | Criteria |
|--------|----------|
| Excellent | Real-time or near-real-time publication, clear timestamps, breaking news capability |
| Good | Same-day publication, consistent update schedule |
| Adequate | Regular publication schedule (daily or weekly), clear dating |
| Insufficient | Irregular updates, stale content, unclear dating — conditional admission |

**Dimension 5: Attribution Practices**
Does the source properly attribute its own information?

| Rating | Criteria |
|--------|----------|
| Excellent | Comprehensive sourcing, links to primary sources, transparent methodology |
| Good | Regular attribution, named sources, source diversity |
| Adequate | Some attribution, may rely on anonymous sources appropriately |
| Insufficient | Regular unattributed claims, single-source reliance — not admitted |

**Dimension 6: Technical Accessibility**
Can Hermes reliably ingest content from this source?

| Rating | Criteria |
|--------|----------|
| Excellent | Stable API with documentation, structured data, reliable uptime |
| Good | RSS feed with consistent formatting, reasonable uptime |
| Adequate | Web content parseable with reasonable effort, occasionally inconsistent |
| Insufficient | No API/RSS, inconsistent format, behind paywalls without API access — deferred |

### 3.2 Admission Decision Matrix

| Minimum Ratings | Decision |
|----------------|----------|
| All dimensions Good or Excellent | Admitted — Tier 1 or Tier 2 |
| Most Good, some Adequate | Admitted — Tier 2 or Tier 3 |
| Mix of Good and Adequate | Admitted conditionally — Tier 3, monitor closely |
| Any Insufficient on Reputation, Accuracy, or Attribution | Not admitted |
| Insufficient only on Timeliness or Technical | Deferred — re-evaluate when conditions improve |

### 3.3 Periodic Re-Evaluation

All admitted sources undergo quarterly re-evaluation:

- Has quality changed since last evaluation?
- Have there been notable accuracy failures?
- Has the source's technical reliability degraded?
- Is the source still relevant to Hermes's content domains?
- Should the tier assignment be adjusted?

---

## 4. Source Tier System

### 4.1 Tier Definitions

Sources are classified into four tiers that influence content ranking, visual treatment, and quality scoring.

**Tier 1: Primary Sources — Highest Credibility**

These are the foundation of Hermes's intelligence. Content from Tier 1 sources receives the highest base credibility score and the most prominent visual treatment.

Characteristics:
- Original reporting from established wire services and agencies
- Official filings and regulatory publications
- Peer-reviewed academic databases
- Direct corporate announcements
- Government and regulatory body publications

Examples: Reuters, Associated Press, SEC EDGAR, arXiv, official company press releases

**Tier 2: Established Publications — High Credibility**

The authoritative voice of technology and business journalism. Content from Tier 2 sources receives a high credibility score and standard visual treatment.

Characteristics:
- Major technology and business publications
- Financial news outlets
- Industry-specific trade publications
- Established analyst reports

Examples: TechCrunch, MIT Technology Review, Financial Times, The Verge, Wired

**Tier 3: Curated Community Sources — Moderate Credibility, High Signal**

These sources provide signal about emerging trends, community consensus, and early indicators. Content from Tier 3 receives a moderate credibility score but may receive a high relevance score for trend detection.

Characteristics:
- Curated technology communities with editorial moderation
- Product launch platforms
- Expert-authored newsletters and blogs
- Industry-specific forums with reputation systems

Examples: Hacker News, Product Hunt, recognized AI/tech newsletters, expert blogs

**Tier 4: Multimedia Sources — Contextual Credibility**

Audio and video content from verified sources. Credibility inherits from the speaker/channel rather than the platform. Content from Tier 4 receives variable credibility based on the specific channel.

Characteristics:
- Official YouTube channels of recognized organizations
- Established technology podcasts
- Conference recordings from recognized events
- Government hearing recordings

Examples: Official Anthropic/OpenAI/Google AI channels, verified conference recordings, government proceedings

### 4.2 Tier Influence on Quality Scoring

| Tier | Base Credibility Score | Score Multiplier | Visual Treatment |
|------|----------------------|------------------|-----------------|
| Tier 1 | 90-100 | 1.0x | Full source badge with Tier 1 indicator |
| Tier 2 | 70-89 | 0.9x | Standard source badge with publication name |
| Tier 3 | 50-69 | 0.75x | Source badge with community indicator |
| Tier 4 | 40-80 (variable) | 0.7x | Media badge with channel verification |

### 4.3 Tier Assignment Process

New sources proceed through:
1. **Nomination** — identified as potentially valuable for Hermes users
2. **Evaluation** — assessed against the six-dimension framework
3. **Trial Period** — 30-day monitored inclusion at proposed tier
4. **Confirmation** — tier assignment confirmed or adjusted
5. **Ongoing Monitoring** — quarterly re-evaluation

---

## 5. Source Registry — News & Analysis

### 5.1 Tier 1 News Sources

| Source | Coverage Focus | Ingestion Method | Refresh Rate | Notes |
|--------|---------------|-----------------|-------------|-------|
| Reuters Technology | Breaking technology news, global coverage | RSS Feed | Hourly | Wire service quality, global perspective |
| Associated Press Technology | Breaking news, factual reporting | RSS Feed | Hourly | Wire service accuracy standard |
| SEC EDGAR | Regulatory filings, corporate disclosures | API | Daily | Official filings — primary for regulatory content |

### 5.2 Tier 2 News Sources

| Source | Coverage Focus | Ingestion Method | Refresh Rate | Notes |
|--------|---------------|-----------------|-------------|-------|
| TechCrunch | Technology startups, AI developments, funding | RSS Feed + NewsAPI | Hourly | Strong startup/VC coverage |
| MIT Technology Review | Deep technology analysis, research implications | RSS Feed | Hourly | Academic-adjacent quality |
| The Verge | Consumer technology, AI products, industry shifts | RSS Feed + NewsAPI | Hourly | Strong consumer tech perspective |
| Wired | Long-form technology analysis, AI culture | RSS Feed | Hourly | Cultural + analytical depth |
| Ars Technica | Technical depth, science/technology intersection | RSS Feed | Hourly | Strong technical accuracy |
| VentureBeat (AI section) | AI industry coverage, enterprise AI | RSS Feed | Hourly | Enterprise AI focus |
| Financial Times (Technology) | Business/financial angle on technology | RSS Feed (summary) | Hourly | Premium business perspective |
| Wall Street Journal (Technology) | Business technology, market impact | RSS Feed (summary) | Hourly | Business leadership audience |

### 5.3 Tier 2 AI-Specific Sources

| Source | Coverage Focus | Ingestion Method | Refresh Rate | Notes |
|--------|---------------|-----------------|-------------|-------|
| Anthropic Blog | Anthropic research, Claude updates, safety research | RSS Feed | Daily | Primary AI provider — essential |
| OpenAI Blog | OpenAI research, GPT developments, policy | RSS Feed | Daily | Major AI provider |
| Google AI Blog | Google research, Gemini developments, DeepMind | RSS Feed | Daily | Major AI provider |
| Meta AI Research | Meta's AI research publications | RSS Feed | Daily | Open-source AI leader |
| Microsoft AI Blog | Microsoft AI integrations, Azure AI | RSS Feed | Daily | Enterprise AI platform |

### 5.4 Tier 3 News Sources

| Source | Coverage Focus | Ingestion Method | Refresh Rate | Notes |
|--------|---------------|-----------------|-------------|-------|
| Hacker News (front page) | Community-curated technology signal | RSS Feed / API | Hourly | High signal-to-noise when curated to top stories |
| Import AI Newsletter | Weekly AI industry analysis | RSS Feed | Weekly | Expert-curated AI intelligence |
| The Batch (deeplearning.ai) | Weekly AI/ML developments | RSS Feed | Weekly | Andrew Ng-curated perspective |
| Stratechery | Technology strategy analysis | RSS Feed | As published | Ben Thompson's strategic lens |

---

## 6. Source Registry — Scholarly & Research

### 6.1 Primary Research Sources

| Source | Coverage Focus | Ingestion Method | Refresh Rate | Notes |
|--------|---------------|-----------------|-------------|-------|
| arXiv (cs.AI, cs.LG, cs.CL) | AI/ML/NLP research papers | arXiv API | Daily | Preprint server — largest AI research repository |
| arXiv (cs.CV, cs.RO, stat.ML) | Computer vision, robotics, statistical ML | arXiv API | Daily | Extended coverage for technical personas |

### 6.2 Research Content Processing

Academic content requires special handling for an executive audience:

**Paper Selection Criteria:**
- Published within the last 30 days
- Matches user's industry interests or AI sub-domains
- From recognized institutions or authors with established publication history
- Above a minimum citation velocity threshold (for papers older than 7 days)

**Enrichment Approach:**
- Claude generates an executive-accessible summary (300-400 words) focusing on practical implications
- Technical jargon is identified for "Learn More" intelligence loop
- Industry relevance is annotated ("What this means for [user's industry]")
- Original paper link is always provided

**Filtering Strategy:**
- The arXiv API returns high volume — Claude's Curation AI applies aggressive relevance filtering
- Papers are scored for: topic relevance (to user profile), institutional reputation, novelty (vs. incremental work), practical applicability
- Only the top 5-10 papers per day survive curation for most users
- Technical CTOs may see 10-20 with deeper filtering controls

---

## 7. Source Registry — Markets & Financial

### 7.1 Financial Data Sources

| Source | Data Type | Ingestion Method | Refresh Rate | Notes |
|--------|-----------|-----------------|-------------|-------|
| Alpha Vantage | Stock prices, fundamentals, economic indicators | REST API | Hourly (free: 25 req/day) | Primary financial data source |
| Finnhub | Real-time quotes, M&A data, SEC filings, company profiles | REST API | Hourly (free: 60 calls/min) | Supplementary financial data |

### 7.2 Market Data Categories

**Index Data:**
- S&P 500, NASDAQ Composite, Dow Jones Industrial Average (minimum)
- Russell 2000 (small-cap technology)
- International: FTSE 100, Nikkei 225, DAX (for global perspective)
- AI-specific: Indxx Artificial Intelligence & Big Data Index (if available via free APIs)

**Company Data:**
- AI-focused companies: NVDA, MSFT, GOOGL, META, AMZN, AAPL, CRM, PLTR, AI (C3.ai), SNOW, MDB, PATH, SMCI
- Industry-specific companies populated from onboarding presets
- User watch list companies (custom additions)

**M&A Data:**
- Active and recently completed deals in AI and technology sectors
- Deal metadata: companies, value, status, date, sector
- AI-enriched analysis for each significant deal

**Economic Indicators:**
- Federal Funds Rate
- CPI / Inflation data
- GDP growth
- Unemployment rate
- Tech-specific: Semiconductor industry indicators, VC funding trends

### 7.3 Financial Data Quality Rules

- All price data must include a timestamp indicating when it was last updated
- Delayed data must be labeled (e.g., "Delayed 15 min" for free-tier data)
- Historical data used in comparisons must specify the comparison period
- Currency is always displayed explicitly (USD assumed for US markets)
- Percentage changes display to two decimal places
- M&A deal values display in appropriate scale (millions/billions) with currency

---

## 8. Source Registry — Trends & Culture

### 8.1 Product & Launch Sources

| Source | Content Type | Ingestion Method | Refresh Rate | Phase |
|--------|-------------|-----------------|-------------|-------|
| Product Hunt | New AI product launches, descriptions, community votes | API (GraphQL) | Daily | V1-COMPLETE |
| Company blogs (major AI providers) | Feature launches, capability announcements | RSS Feed | Daily | V1-CORE |

### 8.2 Cultural & Behavioral Sources

| Source | Content Type | Ingestion Method | Notes |
|--------|-------------|-----------------|-------|
| Social signal aggregation | Viral AI use cases, adoption patterns | Via news coverage (Tier 2-3 sources) | Not direct social media scraping |
| Industry survey publications | Adoption rates, behavioral data | RSS/manual curation | McKinsey, Gartner, Stanford HAI Annual Report |
| Conference proceedings | Talks, demos, announcements | RSS/YouTube API | NeurIPS, ICML, WWDC, Google I/O, Build |

### 8.3 Trends Content Principles

Trends content occupies a unique position — it is the most dynamic, social-media-inspired domain while maintaining executive-grade quality. Rules for Trends content:

- **No direct social media scraping.** Trends about social media activity are sourced through journalistic reporting about those trends, not through direct platform ingestion.
- **Verification before surfacing.** Viral claims are verified through multiple sources before appearing as Trends content.
- **Executive relevance filter.** Every Trends item must pass the test: "Would a C-suite executive find this valuable?" Novelty alone is not sufficient.
- **Visual quality standard.** Trends cards use images and visual elements — these must meet quality standards (no low-resolution images, no screenshots of tweets without context).

---

## 9. Source Registry — Multimedia

### 9.1 Video Sources

| Source | Content Type | Ingestion Method | Refresh Rate | Phase |
|--------|-------------|-----------------|-------------|-------|
| YouTube (official AI channels) | Research talks, product demos, executive interviews | YouTube Data API | Daily | V1-COMPLETE |
| YouTube (conference recordings) | NeurIPS, ICML, AAAI, WWDC, industry conferences | YouTube Data API | As published | V1-COMPLETE |
| YouTube (regulatory proceedings) | Congressional hearings on AI, regulatory testimony | YouTube Data API | As available | V1-COMPLETE |

### 9.2 Video Content Processing

Video content requires different enrichment than text:

**Metadata Extraction:**
- Title, channel, publish date, duration, view count
- Thumbnail for visual display
- Description text for relevance scoring

**Claude Enrichment for Video:**
- Summary based on title, description, and channel context (not transcript analysis in V1)
- Relevance annotation to user's industry profile
- "Learn More" highlights on concepts mentioned in the description
- Direct playback link within the Trends view

### 9.3 Podcast Sources

| Source | Content Type | Ingestion Method | Phase |
|--------|-------------|-----------------|-------|
| Lex Fridman Podcast | Long-form AI/tech interviews | RSS Feed (metadata only) | V1-COMPLETE |
| a16z Podcast | Technology and business analysis | RSS Feed (metadata only) | V1-COMPLETE |
| Hard Fork (NYT) | Technology news and analysis | RSS Feed (metadata only) | V1-COMPLETE |
| The Vergecast | Technology industry analysis | RSS Feed (metadata only) | V1-COMPLETE |

Podcast integration in V1 is metadata-based — episode titles, descriptions, and links. Full transcript-based enrichment is a V2 consideration.

---

## 10. RSS Feed Strategy & Specifications

### 10.1 RSS Strategy

RSS feeds are a cornerstone of Hermes's content ingestion — free, standardized, widely available, and independent of API rate limits. They provide broad coverage that complements the targeted API integrations.

**RSS Advantages:**
- Zero cost (no API key required)
- Standardized format (RSS 2.0 / Atom)
- No rate limiting
- Wide availability across publications
- Server-side configurability without app updates

**RSS Limitations (and mitigations):**
- Content may be abbreviated (mitigation: use as signal, fetch full content via link if needed)
- Inconsistent formatting across feeds (mitigation: normalization pipeline)
- Feed health can degrade without notice (mitigation: health monitoring)

### 10.2 Feed Processing Pipeline

```
RSS Feed URL
    │
    ▼
Fetch & Parse (RSS 2.0 / Atom support)
    │
    ▼
Normalize to Standard Content Model
    │
    ▼
Deduplication Check (vs. existing content from all sources)
    │
    ▼
Curation AI — Relevance Scoring against User Profile
    │
    ▼
Content Store (if score meets threshold)
    │
    ▼
Available for Enrichment (on-demand when user accesses)
```

### 10.3 Feed Content Normalization

Every RSS item is normalized to the Hermes content model:

| RSS Field | Hermes Field | Mapping Notes |
|-----------|-------------|---------------|
| `<title>` | `title` | Direct mapping; HTML entities decoded |
| `<link>` | `sourceURL` | Original article URL |
| `<description>` | `rawExcerpt` | May contain HTML; stripped to plain text |
| `<content:encoded>` | `rawContent` | Full content if available; falls back to description |
| `<pubDate>` | `publishedAt` | Parsed to ISO 8601; timezone-normalized to UTC |
| `<dc:creator>` or `<author>` | `author` | Author name when available |
| `<category>` | `sourceCategories` | Source-provided categories; mapped to Hermes taxonomy |
| `<source>` / feed identity | `sourceName`, `sourceTier` | Mapped to Hermes source registry |

### 10.4 Feed Health Monitoring

Each RSS feed is monitored for:

| Health Metric | Threshold | Action on Failure |
|---------------|-----------|-------------------|
| Feed accessibility | HTTP 200 response | Alert after 3 consecutive failures; disable after 24h downtime |
| Content freshness | New items within expected cadence | Alert if no new items for 2x the expected cadence |
| Format consistency | Parseable RSS/Atom | Alert on parse errors; disable if persistent |
| Content quality | Normalized items pass basic validation | Alert on repeated validation failures |

### 10.5 Feed Configuration

Feed configuration is stored as a JSON registry that can be updated server-side:

```json
{
  "feeds": [
    {
      "id": "reuters-technology",
      "name": "Reuters Technology",
      "url": "https://www.reuters.com/technology/rss",
      "tier": 1,
      "category": "news",
      "refreshIntervalMinutes": 60,
      "industries": ["all"],
      "enabled": true,
      "lastHealthCheck": "2026-02-08T00:00:00Z",
      "healthStatus": "healthy"
    }
  ]
}
```

---

## 11. Content Type Taxonomy

### 11.1 Primary Content Types

Each piece of content in Hermes is classified into exactly one primary content type. This classification drives view placement, enrichment approach, and visual treatment.

| Content Type | Definition | View(s) | Enrichment Depth | Phase |
|-------------|------------|---------|-----------------|-------|
| **Breaking News** | Time-sensitive announcements, developments, and events | News, Home | Full enrichment on expand | V1-CORE |
| **Analysis** | Opinion pieces, analytical articles, expert commentary | News (Op-Eds) | Full enrichment on expand | V1-CORE |
| **Research Paper** | Academic publications, technical reports, preprints | News (Scholarly) | Full enrichment on expand | V1-CORE |
| **Market Data** | Index values, stock prices, economic indicators | Markets, Home | Contextual analysis | V1-CORE |
| **Company Profile** | Company-specific financial and strategic information | Markets | AI-generated analysis | V1-CORE |
| **M&A Deal** | Merger and acquisition activity and analysis | Markets (M&A) | Full enrichment | V1-CORE |
| **Product Launch** | New AI products, features, and platform updates | Trends | Brief enrichment | V1-CORE |
| **Cultural Trend** | Viral patterns, adoption behaviors, societal impact | Trends | Brief enrichment | V1-CORE |
| **Video Content** | Interviews, talks, demos, hearings | Trends | Metadata + summary | V1-COMPLETE |
| **Podcast Episode** | Audio content from recognized podcasts | Trends | Metadata + summary | V1-COMPLETE |
| **Generated Report** | On-demand analytical report from Claude | Reports | Self-contained | V1-CORE |
| **Morning Briefing** | Synthesized daily intelligence digest | Home | Synthesized | V1-CORE |

### 11.2 Content Type to Enrichment Mapping

| Content Type | Summary Length | Key Insight | Key Takeaways | Suggested Actions | Learn More | Source Link |
|-------------|---------------|-------------|---------------|-------------------|------------|-------------|
| Breaking News | 200-400 words | Yes | 3-5 points | Yes | Yes | Yes |
| Analysis | 200-400 words | Yes | 3-5 points | Yes | Yes | Yes |
| Research Paper | 300-400 words | Yes | 3-5 points | Yes | Yes (dense) | Yes |
| Market Data | N/A (structured) | Contextual | N/A | Watch/Monitor | Yes | N/A |
| Company Profile | 300-500 words | Yes | 3-5 points | Yes | Yes | Yes |
| M&A Deal | 300-500 words | Yes | 3-5 points | Yes | Yes | Yes |
| Product Launch | 100-200 words | Brief | 2-3 points | Try/Watch | Yes | Yes |
| Cultural Trend | 100-200 words | Brief | 2-3 points | Watch/Consider | Yes | Yes |
| Video Content | 100-150 words | Brief | 2-3 points | Watch | Minimal | Yes (link) |
| Podcast Episode | 100-150 words | Brief | 2-3 points | Listen | Minimal | Yes (link) |
| Generated Report | 500-3,000 words | Yes (exec summary) | 3-5 points | Yes | Yes (dense) | References |
| Morning Briefing | 400-600 words | Synthesized | 5-7 points | Yes | Yes | Multiple |

---

## 12. Industry Taxonomy — Complete Specification

### 12.1 Taxonomy Architecture

The industry taxonomy is the backbone of Hermes's personalization system. It is:

- **Hierarchical** — broad sectors with specific sub-sectors enabling granular personalization
- **Intersectional** — cross-sector tags acknowledge that many executives work at industry intersections
- **Living** — updatable server-side without app releases as new AI-industry intersections emerge
- **Weighted** — future versions allow users to fine-tune relative importance, not just binary inclusion

### 12.2 Complete Sector Definitions

**Sector 1: Technology & Software**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| AI/ML Infrastructure | Compute, training platforms, model serving | Core AI industry |
| Enterprise SaaS | Business software platforms and services | AI-augmented products |
| Developer Tools | IDEs, APIs, frameworks, code intelligence | AI-powered development |
| Cloud Computing | AWS, Azure, GCP, infrastructure services | AI compute substrate |
| Cybersecurity | Threat detection, security operations, compliance | AI-driven security |
| Consumer Software | Apps, platforms, digital services | AI-enhanced experiences |
| Semiconductors & Hardware | Chips, GPUs, custom AI silicon | AI hardware enablement |

**Sector 2: Financial Services**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Banking | Retail and commercial banking | AI risk, fraud, automation |
| Investment Management | Asset management, hedge funds, PE | AI-driven investment strategies |
| Insurance | Insurance products and risk management | AI underwriting, claims |
| Payments & FinTech | Payment processing, digital finance | AI fraud detection, personalization |
| Capital Markets | Trading, brokerage, market making | Algorithmic trading, AI analytics |

**Sector 3: Healthcare & Life Sciences**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Pharmaceuticals | Drug development and distribution | AI drug discovery, trials |
| Biotechnology | Biological research and products | AI protein folding, genomics |
| Medical Devices | Diagnostic and therapeutic devices | AI-assisted diagnostics |
| Digital Health | Telehealth, health platforms | AI health monitoring, triage |
| Healthcare IT | EHR, health data management | AI clinical decision support |

**Sector 4: Energy & Sustainability**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Renewable Energy | Solar, wind, hydroelectric | AI grid optimization |
| Oil & Gas | Exploration, production, refining | AI predictive maintenance |
| Utilities | Power generation and distribution | AI demand forecasting |
| CleanTech | Environmental technology solutions | AI environmental monitoring |
| Carbon Technology | Carbon capture, credits, accounting | AI carbon footprint analysis |

**Sector 5: Manufacturing & Industrial**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Automotive | Vehicle manufacturing and technology | Autonomous driving, AI production |
| Aerospace | Aircraft and space systems | AI design, predictive maintenance |
| Semiconductors | Chip design and fabrication | AI chip design, process control |
| Industrial Automation | Factory automation, process control | AI quality control, optimization |
| Robotics | Industrial and service robotics | AI perception, manipulation |

**Sector 6: Retail & Consumer**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| E-Commerce | Online retail platforms | AI recommendation, personalization |
| Consumer Brands | Consumer product companies | AI marketing, demand forecasting |
| Supply Chain | Logistics and distribution | AI route optimization, forecasting |
| Retail Technology | In-store and omnichannel technology | AI analytics, computer vision |

**Sector 7: Media & Entertainment**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Streaming | Video and audio streaming platforms | AI content recommendation |
| Gaming | Video game development and platforms | AI game design, procedural generation |
| Publishing | Digital and print media | AI content creation, curation |
| Advertising Technology | Ad platforms and marketing technology | AI targeting, creative optimization |

**Sector 8: Telecommunications**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Wireless | Mobile networks and services | AI network optimization |
| Broadband | Fixed-line internet services | AI capacity planning |
| Network Infrastructure | Equipment and infrastructure | AI-driven network management |
| 5G/6G | Next-generation wireless technology | AI edge computing |

**Sector 9: Transportation & Logistics**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Autonomous Vehicles | Self-driving technology | Core AI application |
| Shipping & Maritime | Ocean and ground freight | AI route optimization |
| Aviation | Airlines and air freight | AI operations, maintenance |
| Mobility | Ride-sharing, micro-mobility | AI demand prediction |
| Supply Chain Management | End-to-end logistics | AI visibility, forecasting |

**Sector 10: Agriculture & Food Technology**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Precision Agriculture | Technology-enhanced farming | AI crop monitoring, yield prediction |
| Food Processing | Food manufacturing and safety | AI quality control |
| AgriTech | Agricultural technology platforms | AI pest detection, soil analysis |
| Sustainability | Sustainable food systems | AI resource optimization |

**Sector 11: Education & EdTech**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Higher Education | Universities and colleges | AI research, tutoring |
| K-12 | Primary and secondary education | AI personalized learning |
| Corporate Training | Workplace learning | AI skills assessment, content |
| Learning Platforms | EdTech products and services | AI-adaptive learning paths |

**Sector 12: Government & Public Sector**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Defense | Military and defense technology | AI surveillance, autonomous systems |
| Intelligence | National security intelligence | AI analysis, pattern recognition |
| Civic Technology | Government services technology | AI citizen services |
| RegTech | Regulatory compliance technology | AI compliance monitoring |
| Policy | Technology policy and governance | AI regulation, ethics |

**Sector 13: Real Estate & PropTech**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Commercial Real Estate | Office, retail, industrial properties | AI valuation, occupancy optimization |
| Residential | Housing markets and development | AI pricing, market prediction |
| Property Technology | Real estate technology platforms | AI property management |
| Smart Buildings | Building automation and efficiency | AI energy management, security |

**Sector 14: Legal & RegTech**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Legal Technology | Legal practice management tools | AI contract analysis, research |
| Regulatory Compliance | Compliance management systems | AI monitoring, reporting |
| Contract Intelligence | Contract analysis and management | AI clause extraction, risk assessment |

**Sector 15: Aerospace & Defense**

| Sub-Sector | Description | AI Relevance |
|-----------|-------------|--------------|
| Space Technology | Satellite, launch, space infrastructure | AI orbital mechanics, Earth observation |
| Defense Systems | Weapons, defense platforms | AI targeting, autonomous systems |
| Satellite | Communication and observation satellites | AI image analysis, signal processing |
| Drone Technology | UAV platforms and services | AI navigation, inspection |

### 12.3 Cross-Sector Tags

Cross-sector tags span multiple industries and represent themes that executives across sectors need to monitor:

| Tag | Description | Relevant Sectors |
|-----|-------------|-----------------|
| **AI Ethics & Governance** | Responsible AI, bias, fairness, regulation | All |
| **Data Privacy & Security** | Privacy regulation, data protection, cybersecurity | All |
| **Sustainability & ESG** | Environmental, social, governance considerations | All |
| **Digital Transformation** | Enterprise digitalization, modernization | All |
| **Emerging Markets** | Growth markets, regional AI adoption | All |
| **Startup Ecosystem** | VC funding, new entrants, disruption | All |

### 12.4 Taxonomy Update Protocol

1. **Trigger:** New AI-industry intersection reaches significance (multiple sources covering, executive interest evident)
2. **Proposal:** New sub-sector or cross-sector tag defined with description and AI relevance
3. **Validation:** At least 3 Tier 1-2 sources cover the intersection regularly
4. **Addition:** Taxonomy JSON updated server-side
5. **Propagation:** Apps fetch updated taxonomy on next launch (24-hour cache TTL)
6. **Preset Update:** Onboarding presets updated to include new sub-sector where relevant

---

## 13. Content Quality Scoring Methodology

### 13.1 Scoring Architecture

Every piece of content in Hermes receives a composite quality score (0-100) that determines its ranking and surfacing priority. The score is computed from five weighted dimensions.

### 13.2 Scoring Dimensions

**Dimension 1: Source Reputation (Weight: 25%)**

The base credibility of the content's source, determined by its tier assignment and specific source credibility rating.

| Source Tier | Base Score Range |
|-------------|-----------------|
| Tier 1 | 90-100 |
| Tier 2 | 70-89 |
| Tier 3 | 50-69 |
| Tier 4 | 40-80 (per channel) |

**Dimension 2: Recency (Weight: 20%)**

How recently the content was published, weighted differently by content type.

| Content Type | Recency Weighting |
|-------------|-------------------|
| Breaking News | Highest — score decays significantly after 24 hours |
| Analysis | High — score decays moderately over 48 hours |
| Research | Moderate — score decays slowly over 30 days |
| Market Data | Highest — real-time relevance |
| Trends | High — score decays over 72 hours |

Scoring formula:
```
recency_score = 100 × e^(-decay_rate × hours_since_publication)
```
Where `decay_rate` varies by content type.

**Dimension 3: Relevance (Weight: 30%)**

How well the content matches the user's persona profile. This is the highest-weighted dimension because personalization is Hermes's primary value proposition.

Relevance is scored by Claude's Curation AI considering:
- Match to primary industry (strong weight)
- Match to secondary interests (moderate weight)
- Match to cross-sector tags (light weight)
- Historical engagement with similar content (progressive personalization weight)

| Relevance Level | Score Range |
|----------------|-------------|
| Direct industry match | 80-100 |
| Adjacent industry match | 60-79 |
| Cross-sector relevance | 40-59 |
| General AI/tech relevance | 20-39 |
| Low relevance | 0-19 |

**Dimension 4: Uniqueness (Weight: 15%)**

Whether this content represents original reporting or is aggregated/derivative coverage of an already-surfaced event.

| Uniqueness Level | Score |
|-----------------|-------|
| Original reporting / first to cover | 90-100 |
| Unique analysis of known event | 70-89 |
| Additional perspective on covered event | 40-69 |
| Aggregated / derivative coverage | 10-39 |
| Duplicate of already-surfaced content | 0 (filtered by deduplication) |

**Dimension 5: Engagement Patterns (Weight: 10%)**

Learning from how similar persona profiles interact with similar content. This dimension grows in influence as the system collects more interaction data.

Note: In V1, this dimension uses minimal data (the individual user's own engagement history). V2 may incorporate anonymized, aggregated engagement patterns across similar profiles.

| Signal | Influence |
|--------|-----------|
| User previously engaged with this topic | Positive |
| User previously ignored this topic repeatedly | Slight negative |
| Content type matches user's preferred depth | Positive |
| Time of day matches user's engagement patterns | Slight positive |

### 13.3 Composite Score Calculation

```
quality_score = (source_reputation × 0.25) +
                (recency × 0.20) +
                (relevance × 0.30) +
                (uniqueness × 0.15) +
                (engagement × 0.10)
```

### 13.4 Score Thresholds

| Threshold | Action |
|-----------|--------|
| 70-100 | Featured candidate — eligible for Home view and Morning Briefing |
| 50-69 | Standard display — appears in view-specific feeds |
| 30-49 | Low priority — appears deeper in feeds |
| 0-29 | Filtered — does not appear (may be available via search) |

---

## 14. Content Lifecycle Management

### 14.1 Content States

```
INGESTED → CURATED → STORED → ENRICHED → DISPLAYED → ARCHIVED
    │          │         │         │           │           │
    │          │         │         │           │           └─ After 30 days
    │          │         │         │           └─ User viewed
    │          │         │         └─ On-demand enrichment generated
    │          │         └─ Passed quality threshold
    │          └─ Curation AI scored and ranked
    └─ Raw content fetched from source
```

### 14.2 Retention Policy

| Content Category | Retention Period | Storage Type | Notes |
|-----------------|-----------------|-------------|-------|
| Active content (< 7 days) | Always available | In-memory + SwiftData | Highest access priority |
| Recent content (7-30 days) | Available, lower priority | SwiftData | Available in date-based scroll |
| Archived content (> 30 days) | Evicted unless saved | Evicted from cache | Saved items exempt |
| Saved items | Indefinite | SwiftData + cache | Protected from eviction |
| Generated reports | Indefinite | SwiftData + cache | Protected from eviction |
| Morning briefings | 7 days (most recent 7) | SwiftData + cache | Rolling window |
| Enrichment cache | Tied to parent content | SwiftData | Evicted with parent |

### 14.3 Cache Management

- Maximum cache size: 500 MB (configurable in Settings)
- Eviction policy: LRU (least recently used) with saved items protected
- Cache includes: content text, enrichment data, image thumbnails
- Full article images loaded on-demand, not pre-cached
- User can manually clear cache from Settings

---

## 15. Content Deduplication Strategy

### 15.1 The Deduplication Problem

Major events generate coverage from multiple sources. An acquisition might produce articles from Reuters, TechCrunch, The Verge, and multiple RSS feeds — all covering the same event. Without deduplication, a user's feed becomes a wall of redundant coverage.

### 15.2 Deduplication Approach

**Stage 1: URL Deduplication**
Identical URLs from multiple ingestion paths are collapsed immediately.

**Stage 2: Semantic Deduplication**
Claude's Curation AI identifies content covering the same event:
- Headlines and content are compared for semantic similarity
- Content published within a 24-hour window covering the same entities and events is grouped
- The highest-quality source (by tier and source score) becomes the primary
- Additional coverage sources are noted as "Also covered by: [sources]"

**Stage 3: Perspective Preservation**
Not all coverage of the same event is duplicate — different sources provide different perspectives:
- Original reporting (first to cover) is always preserved
- Unique analysis that adds new insight is preserved as a separate item
- Me-too coverage that adds no new information is suppressed

### 15.3 Deduplication Rules

| Rule | Behavior |
|------|----------|
| Identical URL | Collapse to single item |
| Same event, same perspective | Keep highest-tier source; note others |
| Same event, unique analysis | Keep as separate items with cross-reference |
| Same event, different domain | Keep both (e.g., a news article AND a market analysis of the same event) |

---

## 16. Content Freshness & Cadence

### 16.1 Refresh Cadence

| Content Domain | Refresh Frequency | Method |
|---------------|-------------------|--------|
| News & Analysis | Hourly | API + RSS fetch |
| Scholarly & Research | Daily (6:00 AM UTC) | arXiv API batch |
| Market Data | Hourly (during market hours), 4x daily (off-hours) | API fetch |
| Trends | Every 2 hours | RSS + API fetch |
| Multimedia | Daily | YouTube API + RSS |

### 16.2 Morning Briefing Generation

The morning briefing has a specific generation cadence:

1. **5:00 AM local time:** Content aggregation begins — all sources ingested
2. **5:30 AM local time:** Curation AI ranks and selects briefing items
3. **6:00 AM local time:** Generation AI composes the briefing
4. **6:30 AM local time:** Briefing cached and notification scheduled
5. **7:00 AM local time (default):** Notification delivered

These times adjust based on user's configured morning briefing time.

### 16.3 Pull-to-Refresh Behavior

Manual pull-to-refresh in any view triggers:
- Immediate fetch from all relevant API sources
- RSS feed check for new items
- Curation AI re-ranking with new content
- UI update with fresh content and "Just updated" indicator

---

## 17. Source Health Monitoring

### 17.1 Monitoring Framework

Every content source is continuously monitored for health:

| Health Dimension | Check Frequency | Failure Threshold | Response |
|-----------------|----------------|-------------------|----------|
| Availability | Every fetch cycle | 3 consecutive failures | Disable source, alert, use cached content |
| Latency | Every fetch cycle | > 10 seconds average | Log warning, consider alternative source |
| Content freshness | Daily | No new content for 2x expected cadence | Alert, investigate feed health |
| Format consistency | Every parse cycle | Repeated parse failures | Alert, investigate format change |
| Rate limit status | Every API call | Approaching limit (80%+) | Reduce call frequency, batch requests |

### 17.2 Degradation Behavior

When sources fail:
- The affected view continues to display cached content with a "Limited updates" indicator
- Other healthy sources continue operating normally
- Failed sources are retried with exponential backoff
- Users are not shown error messages for individual source failures — the system degrades gracefully

---

## 18. Content Governance & Editorial Standards

### 18.1 Editorial Principles

While Hermes does not create original content, its curation decisions constitute an editorial function. The following principles govern curation:

**Accuracy First:** Content accuracy is weighted above novelty, engagement, or entertainment value.

**Balance:** When a topic has multiple credible perspectives, Hermes surfaces coverage from different viewpoints rather than reinforcing a single narrative.

**Transparency:** The user can always see why content appeared (source, quality score) and can access the original material.

**No Sensationalism:** Headlines and summaries use measured, factual language. Claude's enrichment never amplifies sensationalism from source material.

### 18.2 Prohibited Content

The following content types are never admitted regardless of source quality:

- Misinformation or disinformation from any source
- Content promoting financial fraud or manipulation
- Content with undisclosed conflicts of interest
- Sponsored content presented as editorial (unless clearly labeled as sponsored)
- Content from state-sponsored propaganda sources without independent verification
- Personal data or doxxing content

### 18.3 Sensitive Content Handling

Some legitimate content requires careful handling:

| Content Type | Handling |
|-------------|----------|
| Rumored M&A activity | Label as "Unconfirmed" with source context |
| Pre-publication research | Label as "Preprint — Not Peer Reviewed" |
| Single-source claims | Note "Single Source" in provenance |
| Corrected/updated articles | Display correction notice prominently |
| AI-generated analysis (Claude) | Always visually distinguished from source material |

---

## 19. Future Content Expansion

### 19.1 V2 Content Considerations

| Content Expansion | Description | Prerequisite |
|-------------------|------------|--------------|
| Patent database | AI patent filings and analysis | Patent API integration |
| Earnings call transcripts | AI company earnings analysis | Transcript API |
| Government procurement | Federal AI spending and contracts | Gov API integration |
| International sources | Non-English source translation | Claude translation capability |
| Private market data | Pre-IPO company intelligence | Data partnership |

### 19.2 Expansion Criteria

New content sources are added when:
1. User demand is demonstrated (requested features, survey data)
2. A reliable, accessible data source exists
3. The content type passes the executive relevance test
4. Integration effort is justified by the intelligence value
5. The source meets the evaluation framework standards

---

## Appendix A: Initial RSS Feed Registry

| Feed ID | Source Name | URL | Tier | Category | Industries |
|---------|-----------|-----|------|----------|------------|
| reuters-tech | Reuters Technology | reuters.com/technology/rss | 1 | News | All |
| techcrunch | TechCrunch | techcrunch.com/feed | 2 | News | Technology, All |
| mit-tech-review | MIT Technology Review | technologyreview.com/feed | 2 | News | All |
| verge | The Verge | theverge.com/rss/index.xml | 2 | News | Technology, Consumer |
| ars-technica | Ars Technica | feeds.arstechnica.com/arstechnica/index | 2 | News | Technology |
| wired-ai | Wired AI | wired.com/feed/tag/ai/latest/rss | 2 | News | All |
| venturebeat-ai | VentureBeat AI | venturebeat.com/category/ai/feed | 2 | News | Enterprise, Technology |
| anthropic-blog | Anthropic Blog | anthropic.com/blog/rss | 2 | AI Provider | All |
| openai-blog | OpenAI Blog | openai.com/blog/rss | 2 | AI Provider | All |
| google-ai-blog | Google AI Blog | blog.google/technology/ai/rss | 2 | AI Provider | All |
| meta-ai | Meta AI Research | ai.meta.com/blog/rss | 2 | AI Provider | All |
| hacker-news | Hacker News (Front Page) | news.ycombinator.com/rss | 3 | Community | Technology |

---

## Appendix B: Source Credibility Scoring Rubric

| Dimension | Weight | 90-100 | 70-89 | 50-69 | Below 50 |
|-----------|--------|--------|-------|-------|----------|
| Reputation | 30% | Global authority | Well-established | Known, credible | Unknown/poor |
| Editorial Standards | 25% | Professional team, published standards | Named editors, corrections | Some oversight | No oversight |
| Accuracy | 25% | Documented fact-checking | Generally accurate | Mostly accurate | History of errors |
| Timeliness | 10% | Real-time capability | Same-day | Regular schedule | Irregular |
| Attribution | 10% | Comprehensive sourcing | Regular attribution | Some attribution | Frequent gaps |

---

## Appendix C: Content Normalization Schema

Every piece of content, regardless of source, is normalized to this schema before entering the Hermes content store:

```
HermesContentItem {
  id: UUID                          // Unique identifier
  title: String                     // Headline / title
  sourceURL: URL                    // Original source URL
  sourceName: String                // Publication / source name
  sourceTier: Int (1-4)             // Source tier classification
  sourceCredibilityScore: Int (0-100) // Source-specific score
  author: String?                   // Author name (optional)
  publishedAt: Date                 // Publication timestamp (UTC)
  ingestedAt: Date                  // When Hermes fetched this
  contentType: ContentType          // Primary content type
  rawExcerpt: String                // Plain-text excerpt / description
  rawContent: String?               // Full content if available
  sourceCategories: [String]        // Source-provided categories
  hermesCategories: [ContentCategory] // Hermes-assigned categories
  industries: [IndustryTag]         // Relevant industry tags
  qualityScore: Int (0-100)         // Composite quality score
  enrichment: EnrichmentData?       // Generated enrichment (nullable until generated)
  cacheTimestamp: Date?             // When cached locally
  isRead: Bool                      // User has expanded this item
  isSaved: Bool                     // User has saved this item
  collectionIDs: [UUID]             // Collections this belongs to
}
```

---

*This Content Strategy & Source Taxonomy document defines the intelligence foundation of Hermes. Every source, every content type, and every quality metric specified here ensures that what reaches an executive's attention has earned its place.*

*Document Version: 1.0*
*Date: February 2026*
*Status: Draft — Derived from Foundation Vision v1.0*
