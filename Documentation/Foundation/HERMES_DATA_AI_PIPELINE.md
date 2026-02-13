# Hermes — Data & AI Pipeline Architecture

**Document Type:** Data & AI Pipeline Architecture
**Version:** 1.0
**Date:** February 2026
**Status:** Draft — Derived from Foundation Vision v1.0
**Parent Document:** HERMES_FOUNDATION_VISION.md
**Classification:** Intelligence Engine Specification — Defines how raw content becomes executive intelligence

---

> *"The intelligence layer is not a feature of Hermes — it is the substrate upon which the entire experience is built."*

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Pipeline Philosophy](#2-pipeline-philosophy)
3. [Pipeline Overview](#3-pipeline-overview)
4. [Ingestion Pipeline](#4-ingestion-pipeline)
5. [Curation Pipeline](#5-curation-pipeline)
6. [Enrichment Pipeline](#6-enrichment-pipeline)
7. [Morning Briefing Pipeline](#7-morning-briefing-pipeline)
8. [Report Generation Pipeline](#8-report-generation-pipeline)
9. [Prompt Engineering Specification](#9-prompt-engineering-specification)
10. [AI Quality Assurance Pipeline](#10-ai-quality-assurance-pipeline)
11. [Token Budget Management](#11-token-budget-management)
12. [Pipeline Monitoring & Observability](#12-pipeline-monitoring--observability)
13. [Pipeline Error Recovery](#13-pipeline-error-recovery)
14. [Appendix A: Prompt Templates](#appendix-a-prompt-templates)
15. [Appendix B: Structured Output Schemas](#appendix-b-structured-output-schemas)
16. [Appendix C: Pipeline State Diagrams](#appendix-c-pipeline-state-diagrams)

---

## 1. Purpose & Scope

### 1.1 Document Purpose

This document specifies the intelligence engine of Hermes — the complete pipeline that transforms raw content from external sources into personalized, enriched executive intelligence. It is the most technically consequential document in the Hermes suite, because the quality of this pipeline determines the quality of every user experience.

This document covers: content ingestion and normalization, AI-driven curation and ranking, on-demand enrichment, morning briefing composition, report generation, prompt engineering, quality assurance, token budget management, and pipeline observability.

### 1.2 Relationship to Other Documents

| Document | Relationship |
|----------|-------------|
| Foundation Vision | Defines the enrichment model, AI functions, and prompt strategy this document implements |
| Content Strategy | Defines what enters the pipeline — sources, tiers, scoring dimensions |
| Technical Architecture | Defines the infrastructure this pipeline runs on — services, actors, data models |
| API Integration | Defines how raw data is fetched — this document begins where fetching ends |
| PRD | Defines the requirements this pipeline must fulfill |

---

## 2. Pipeline Philosophy

### 2.1 Core Principles

**Intelligence Over Volume.** The pipeline's purpose is not to deliver more content — it is to deliver better understanding. Every processing step asks: "Does this bring the user closer to insight?"

**Lazy Enrichment.** Enrichment is computationally expensive (Claude API calls). Hermes generates enrichment on-demand when a user expands a content item, not pre-emptively for all content. Exceptions: Morning Briefing items and Featured Intelligence are pre-enriched.

**Persona-Driven Processing.** The user's industry profile and interests influence every pipeline stage — from which content survives curation to how Claude generates insights.

**Cost-Aware Design.** Claude API usage is the primary variable cost. The pipeline optimizes for intelligence-per-token, caching aggressively and designing prompts for efficiency.

**Graceful Degradation.** If any pipeline stage fails, the system degrades gracefully rather than blocking the user. Raw content is always accessible even when enrichment fails.

### 2.2 Dual AI Function Model

The pipeline performs two fundamentally different AI operations:

| Function | Purpose | Trigger | Cost Profile |
|----------|---------|---------|-------------|
| **Curation AI** | Filter, score, rank, personalize incoming content | Automatic (hourly refresh cycle) | Moderate — runs on batches |
| **Generation AI** | Create summaries, insights, reports, explainers, briefings | On-demand (user action) or scheduled (morning briefing) | Variable — depends on user activity |

---

## 3. Pipeline Overview

### 3.1 End-to-End Data Flow

```
EXTERNAL SOURCES
  │
  ▼
┌─────────────────────────────────────┐
│  STAGE 1: INGESTION                 │
│  Fetch → Parse → Normalize → Validate│
└─────────────┬───────────────────────┘
              │
              ▼
┌─────────────────────────────────────┐
│  STAGE 2: CURATION                  │
│  Deduplicate → Score → Rank → Filter │
│  (Claude Curation AI)               │
└─────────────┬───────────────────────┘
              │
              ▼
┌─────────────────────────────────────┐
│  STAGE 3: STORAGE                   │
│  Persist to SwiftData               │
│  Index for search and retrieval     │
└─────────────┬───────────────────────┘
              │
              ├─── Automatic ──────────────┐
              │                            ▼
              │                   ┌────────────────────┐
              │                   │ STAGE 4a: BRIEFING │
              │                   │ Morning Briefing   │
              │                   │ (Daily, scheduled)  │
              │                   └────────────────────┘
              │
              ├─── On User Expand ─────────┐
              │                            ▼
              │                   ┌────────────────────┐
              │                   │ STAGE 4b: ENRICHMENT│
              │                   │ Summary, Insights,  │
              │                   │ Takeaways, Actions   │
              │                   └────────────────────┘
              │
              ├─── On User Request ────────┐
              │                            ▼
              │                   ┌────────────────────┐
              │                   │ STAGE 4c: REPORTS  │
              │                   │ On-demand reports   │
              │                   │ (Streaming)         │
              │                   └────────────────────┘
              │
              └─── On Term Tap ────────────┐
                                           ▼
                                  ┌────────────────────┐
                                  │ STAGE 4d: EXPLAINER│
                                  │ Learn More Loop    │
                                  └────────────────────┘
```

### 3.2 Pipeline Timing

| Pipeline Stage | Trigger | Frequency | Latency Target |
|---------------|---------|-----------|---------------|
| Ingestion | Hourly timer + pull-to-refresh | Every 60 minutes | < 30 seconds |
| Curation | After each ingestion | Every 60 minutes | < 15 seconds |
| Morning Briefing | Scheduled (5:00 AM local) | Daily | < 60 seconds |
| Enrichment | User expands content card | On-demand | < 5 seconds |
| Report Generation | User requests a report | On-demand | 10-30 seconds (streaming) |
| Learn More Explainer | User taps highlighted term | On-demand | < 3 seconds |

---

## 4. Ingestion Pipeline

### 4.1 Ingestion Sources

| Source Type | Provider(s) | Format | Ingestion Method |
|-----------|-------------|--------|-----------------|
| News API | NewsAPI | JSON | REST API call |
| Research | arXiv | Atom XML | API query |
| Financial | Alpha Vantage, Finnhub | JSON | REST API call |
| RSS Feeds | Multiple (see Feed Registry) | RSS 2.0 / Atom | Feed parsing |
| Products | Product Hunt [V1-COMPLETE] | JSON (GraphQL) | API call |
| Video | YouTube Data API [V1-COMPLETE] | JSON | API call |

### 4.2 Normalization Process

Every ingested item, regardless of source, is transformed into the standard `RawContentItem` model before entering the curation pipeline:

```swift
struct RawContentItem {
    let sourceID: String           // Source-specific identifier
    let title: String              // Headline/title
    let sourceURL: URL             // Original source URL
    let sourceName: String         // Publication name
    let sourceTier: Int            // 1-4 per Content Strategy
    let author: String?            // Author if available
    let publishedAt: Date          // Publication timestamp (UTC)
    let rawExcerpt: String         // Plain-text excerpt
    let rawContent: String?        // Full content if available
    let contentType: ContentType   // Mapped content type
    let sourceCategories: [String] // Source-provided categories
    let imageURL: URL?             // Thumbnail/hero image
    let metadata: [String: String] // Source-specific extra data
}
```

### 4.3 Normalization Rules

| Source Field | Normalization Rule |
|-------------|-------------------|
| Dates | All dates parsed to UTC. Ambiguous dates use UTC assumption |
| Text content | HTML entities decoded, HTML tags stripped, whitespace normalized |
| URLs | Validated, resolved (relative → absolute), deduplicated |
| Titles | Leading/trailing whitespace stripped, encoding normalized |
| Authors | Name extraction from various formats ("By John Doe" → "John Doe") |
| Categories | Mapped to Hermes ContentType enum; unmapped categories logged |

### 4.4 Validation Rules

Before a `RawContentItem` enters curation, it must pass:

| Validation | Rule | Failure Action |
|-----------|------|---------------|
| Title present | `title.count > 0` | Reject item |
| URL valid | `URL(string:)` succeeds | Reject item |
| Date parseable | Valid date within last 30 days | Reject item |
| Excerpt present | `rawExcerpt.count > 10` | Use title as excerpt |
| Source recognized | Source in Hermes registry | Log warning, assign Tier 3 |
| Not duplicate URL | URL not already in content store | Skip ingestion |
| Language | English (or supported language) | Reject for V1 |

---

## 5. Curation Pipeline

### 5.1 Curation Flow

```
Validated RawContentItems (batch)
        │
        ▼
  ┌───────────────┐
  │ Deduplication  │  ← Semantic dedup across sources
  │ (URL + Claude) │
  └───────┬───────┘
          │
          ▼
  ┌───────────────┐
  │ Quality Score  │  ← 5-dimension scoring (per Content Strategy §13)
  │ Calculation    │
  └───────┬───────┘
          │
          ▼
  ┌───────────────┐
  │ Relevance     │  ← Claude scores relevance to user persona
  │ Scoring       │
  └───────┬───────┘
          │
          ▼
  ┌───────────────┐
  │ Composite     │  ← quality_score formula applied
  │ Ranking       │
  └───────┬───────┘
          │
          ▼
  ┌───────────────┐
  │ Threshold     │  ← Score < 30 filtered out
  │ Filter        │
  └───────┬───────┘
          │
          ▼
  ┌───────────────┐
  │ View          │  ← Items assigned to Home/News/Markets/Trends
  │ Assignment    │
  └───────┬───────┘
          │
          ▼
  Content Store (SwiftData)
```

### 5.2 Semantic Deduplication via Claude

For batches of content covering potential duplicate events, Claude performs semantic grouping:

**Curation Dedup Prompt Template:**

```
System: You are a content deduplication system for an executive intelligence
application. Your task is to identify groups of articles covering the same
event or announcement.

Given the following article titles and sources, group articles that cover
the same underlying event. For each group, identify the highest-quality
source (prefer Tier 1 > Tier 2 > Tier 3) as the primary article.

Return JSON format:
{
  "groups": [
    {
      "eventDescription": "Brief description of the event",
      "primaryArticleIndex": 0,
      "duplicateIndexes": [1, 3],
      "uniqueAnalysisIndexes": [2]
    }
  ],
  "ungrouped": [4, 5, 6]
}
```

### 5.3 Quality Score Calculation

The composite quality score follows the formula defined in the Content Strategy:

```
quality_score = (source_reputation × 0.25) +
                (recency_score × 0.20) +
                (relevance_score × 0.30) +
                (uniqueness_score × 0.15) +
                (engagement_score × 0.10)
```

**Source Reputation:** Derived from tier and source-specific credibility rating (pre-computed per Content Strategy).

**Recency Score:** Exponential decay based on content type:

```swift
func recencyScore(publishedAt: Date, contentType: ContentType) -> Double {
    let hoursElapsed = Date.now.timeIntervalSince(publishedAt) / 3600
    let decayRate: Double = switch contentType {
        case .breakingNews, .marketData: 0.10   // Decays fast
        case .analysis, .culturalTrend:  0.05   // Moderate decay
        case .researchPaper:             0.01   // Slow decay
        default:                         0.05
    }
    return 100 * exp(-decayRate * hoursElapsed)
}
```

**Relevance Score:** Computed by Claude's Curation AI (see §5.4).

**Uniqueness Score:** Computed during deduplication — primary articles score 90-100, unique analysis scores 70-89, duplicate coverage scores 10-39.

**Engagement Score:** Based on user's interaction history (V1: individual user only; V2: aggregated profiles).

### 5.4 Claude Relevance Scoring

For each batch of curated content, Claude evaluates relevance to the user's persona:

**Curation Relevance Prompt Template:**

```
System: You are a content relevance scoring engine for Hermes, an executive
intelligence application. Score each article's relevance to this executive's
profile on a scale of 0-100.

User Profile:
- Primary Industry: {primaryIndustry}
- Secondary Interests: {secondaryInterests}
- Cross-Sector Tags: {crossSectorTags}

Scoring Guide:
- 80-100: Direct relevance to primary industry
- 60-79: Relevant to secondary interests or adjacent sectors
- 40-59: Cross-sector relevance through tags
- 20-39: General AI/technology relevance
- 0-19: Low relevance to this profile

For each article, return:
{
  "scores": [
    {
      "index": 0,
      "relevanceScore": 85,
      "reason": "Direct impact on healthcare AI diagnostics",
      "industries": ["healthcare", "technology"]
    }
  ]
}

Articles to score:
{articlesJSON}
```

### 5.5 View Assignment

After scoring, items are assigned to views based on content type and score:

| Content Type | Primary View | Home Eligible | Score Threshold |
|-------------|-------------|---------------|----------------|
| Breaking News | News | Yes (if score ≥ 70) | ≥ 30 |
| Analysis | News (Op-Eds) | Yes (if score ≥ 75) | ≥ 30 |
| Research Paper | News (Scholarly) | Yes (if score ≥ 80) | ≥ 30 |
| Market Data | Markets | Yes (Market Snapshot) | ≥ 20 |
| Company Profile | Markets | No | ≥ 20 |
| M&A Deal | Markets (M&A) | Yes (if score ≥ 70) | ≥ 30 |
| Product Launch | Trends | Yes (if score ≥ 75) | ≥ 30 |
| Cultural Trend | Trends | Yes (Trend Spotlight) | ≥ 30 |

---

## 6. Enrichment Pipeline

### 6.1 Enrichment Triggers

| Trigger | Items Enriched | Pre-Generated? |
|---------|---------------|----------------|
| User expands content card | Single item | No (lazy, on-demand) |
| Morning Briefing generation | 5-8 briefing items | Yes (pre-generated) |
| Featured Intelligence selection | Single top item | Yes (pre-generated) |
| Report generation request | N/A (reports are self-contained) | N/A |
| Learn More tap | Single term explainer | No (on-demand) |

### 6.2 The Enrichment Stack

Each enriched content item receives up to six layers:

**Layer 1: AI-Generated Summary**

| Content Type | Target Length | Focus |
|-------------|-------------|-------|
| News | 200-400 words | What happened, who's involved, why it matters |
| Analysis/Op-Ed | 200-400 words | Core argument, evidence, implications |
| Research Paper | 300-400 words | Findings, methodology significance, practical implications |
| Company Profile | 300-500 words | Strategic position, financials context, AI relevance |
| M&A Deal | 300-500 words | Deal rationale, strategic implications, industry impact |
| Product Launch | 100-200 words | What it does, why it matters, competitive context |
| Cultural Trend | 100-200 words | What's happening, scale, business implications |

**Layer 2: Key Insight ("So What?")**
A single focused statement (1-3 sentences) answering: "Why should this executive care?" Personalized to the user's industry.

**Layer 3: Key Takeaways**
3-5 bullet points, each independently retainable. Ordered by importance. Not a re-summary — each takeaway is a distinct, actionable fact or conclusion.

**Layer 4: Related Content**
2-4 links to thematically connected items already in the content store. Enables cross-domain discovery.

**Layer 5: Suggested Actions**
2-4 actionable next steps calibrated to the user's role:
- "Learn more about [concept]" → triggers Learn More
- "Watch [company] performance" → links to Markets
- "Review [topic] trends" → links to Trends
- "Generate a report on [topic]" → links to Reports
- "Save for board prep" → adds to collection

**Layer 6: Source Attribution**
Complete provenance: source name, tier indicator, author, publication date, direct link, credibility context.

### 6.3 Depth-Responsive Enrichment

The enrichment depth varies based on the user's Contextual Depth setting:

| Enrichment Layer | Brief | Standard | Deep |
|-----------------|-------|----------|------|
| Summary | Key Insight only (1-3 sentences) | Full summary (200-400 words) | Extended summary with additional context |
| Key Insight | Yes (shortened) | Yes | Yes (with supporting evidence) |
| Key Takeaways | Top 2 only | 3-5 points | 5+ points with elaboration |
| Related Content | 1 link | 2-4 links | 4+ links with context |
| Suggested Actions | 1 action | 2-4 actions | 4+ actions with reasoning |
| Learn More highlights | Minimal | Standard density | Dense, pre-expanded |

### 6.4 Enrichment Caching

```swift
actor EnrichmentCache {
    /// Check if enrichment exists for this content item at this depth
    func getEnrichment(contentID: UUID, depth: DepthLevel) -> EnrichmentData?

    /// Store generated enrichment
    func storeEnrichment(_ enrichment: EnrichmentData, contentID: UUID, depth: DepthLevel)

    /// Enrichment at a deeper level can serve shallower requests
    /// Deep enrichment → serves Standard and Brief (truncated)
    /// Standard enrichment → serves Brief (truncated)
    /// Brief enrichment → serves only Brief
    func findBestAvailable(contentID: UUID, requestedDepth: DepthLevel) -> EnrichmentData?
}
```

---

## 7. Morning Briefing Pipeline

### 7.1 Briefing Generation Flow

```
5:00 AM ─── Content Aggregation
             │  Gather all content from past 12 hours
             │  across News, Markets, Trends
             ▼
5:10 AM ─── Candidate Selection
             │  Score candidates for briefing inclusion
             │  Select: 1 lead + 3-5 key items + market summary + 1 forward-looking
             ▼
5:20 AM ─── Briefing Composition
             │  Claude composes the briefing narrative
             │  Personalized to user's industry profile
             ▼
5:30 AM ─── Pre-Enrichment
             │  Full enrichment generated for each briefing item
             │  (so users can expand immediately)
             ▼
5:45 AM ─── Caching & Scheduling
             │  Briefing cached locally
             │  Notification scheduled for user's configured time
             ▼
7:00 AM ─── Notification Delivery (default)
             │  Rich notification with briefing preview
             │  User opens app → briefing banner displayed
```

### 7.2 Briefing Composition Prompt

```
System: You are composing the Hermes Morning Briefing — a personalized
daily intelligence digest for a C-suite executive. The briefing should be
scannable in under 2 minutes and feel like a trusted advisor summarizing
what matters most.

Executive Profile:
- Industry: {primaryIndustry}
- Interests: {secondaryInterests}
- Preferred Depth: {depthPreference}

Today's Date: {currentDate}

Compose a briefing with this structure:
1. LEAD: The single most important development (2-3 sentences)
2. KEY ITEMS: 3-5 additional significant items (1-2 sentences each)
3. MARKET SUMMARY: Key index movements and notable market activity (2-3 sentences)
4. LOOKING AHEAD: One forward-looking item — upcoming event, earnings, regulatory decision (1-2 sentences)

Guidelines:
- Write in executive-appropriate language — concise, authoritative, clear
- Personalize insights to the executive's industry
- Each item should stand independently (no "as mentioned above" references)
- Use specific numbers and names (avoid vague language)
- Include source attribution for each item in parentheses

Candidate content items (ranked by relevance):
{candidateItemsJSON}

Return as structured JSON:
{
  "briefingDate": "2026-02-08",
  "lead": {
    "headline": "...",
    "summary": "...",
    "sourceContentID": "uuid",
    "sourceName": "..."
  },
  "keyItems": [...],
  "marketSummary": "...",
  "lookingAhead": {
    "headline": "...",
    "summary": "...",
    "eventDate": "2026-02-10"
  }
}
```

### 7.3 Voice Briefing Generation

The voice briefing is generated from the composed briefing text:

```swift
func generateVoiceBriefing(from briefing: MorningBriefing) async {
    let synthesizer = AVSpeechSynthesizer()

    // Convert briefing structure to narration script
    let script = BriefingNarrationBuilder()
        .addOpening("Good morning. Here's your Hermes intelligence briefing for \(briefing.dateFormatted).")
        .addLead(briefing.lead)
        .addTransition("In other developments...")
        .addKeyItems(briefing.keyItems)
        .addTransition("Turning to markets...")
        .addMarketSummary(briefing.marketSummary)
        .addTransition("Looking ahead...")
        .addLookingAhead(briefing.lookingAhead)
        .addClosing("That concludes your Hermes briefing. Have a productive day.")
        .build()

    // Configure speech for natural narration
    let utterance = AVSpeechUtterance(string: script)
    utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
    utterance.rate = 0.48  // Slightly slower for comprehension
    utterance.pitchMultiplier = 1.0
    utterance.preUtteranceDelay = 0.3
}
```

---

## 8. Report Generation Pipeline

### 8.1 Report Flow

```
User enters topic
        │
        ▼
┌───────────────────┐
│ Scope Preview     │  Claude generates scope outline
│ (< 5 seconds)     │  User confirms or adjusts
└───────┬───────────┘
        │
        ▼
┌───────────────────┐
│ Source Gathering   │  Identify relevant content in store
│                   │  Supplemental Claude knowledge
└───────┬───────────┘
        │
        ▼
┌───────────────────┐
│ Streaming         │  Claude generates report
│ Generation        │  Content streams to UI in real-time
│ (10-30 seconds)   │  Cancelable at any point
└───────┬───────────┘
        │
        ▼
┌───────────────────┐
│ Post-Processing   │  Structure validation
│                   │  Learn More term identification
│                   │  PDF rendering preparation
└───────┬───────────┘
        │
        ▼
Report cached + displayed
```

### 8.2 Report Generation Prompt

```
System: You are generating an executive intelligence report for Hermes.
The report should be analytical, well-sourced, and calibrated for a
C-suite audience. Write with authority and precision.

Executive Profile:
- Industry: {primaryIndustry}
- Interests: {secondaryInterests}

Topic: {reportTopic}
Scope: {scopeOutline}

Report Structure (follow exactly):
1. TITLE — Clear, specific title
2. EXECUTIVE SUMMARY — 2-3 sentences framing the report scope
3. ANALYSIS — Main body. Rich, analytical, well-structured.
   Use subheadings. Cite sources where applicable.
   Length: {targetLength} words (proportional to topic complexity)
4. KEY INSIGHTS — 3-5 strategic insights ("so what")
5. KEY TAKEAWAYS — 3-5 actionable points to retain
6. SUGGESTED ACTIONS — 3-5 recommended next steps for this executive
7. SOURCES — List of referenced sources with links
8. FURTHER READING — 3-5 additional resources for deeper exploration

Guidelines:
- Write for a {primaryIndustry} executive
- Be specific — use data points, company names, dates
- Distinguish between established facts and analysis/opinion
- Flag uncertainty explicitly ("Estimates suggest..." not "It is...")
- Avoid AI hype language — measured, professional tone
- Target {targetLength} words for the main analysis

Available context from Hermes content store:
{relevantContentJSON}
```

### 8.3 PDF Export

Report PDF generation uses a lightweight HTML → PDF rendering approach:

```swift
func exportReportAsPDF(_ report: Report) async throws -> Data {
    let html = ReportHTMLRenderer.render(report, branding: .hermes)
    let printFormatter = UIMarkupTextPrintFormatter(markupText: html)
    let renderer = UIPrintPageRenderer()
    renderer.addPrintFormatter(printFormatter, startingAtPageAt: 0)

    let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // US Letter
    let printableRect = pageRect.insetBy(dx: 72, dy: 72) // 1-inch margins
    renderer.setValue(pageRect, forKey: "paperRect")
    renderer.setValue(printableRect, forKey: "printableRect")

    return renderer.renderPDFData()
}
```

---

## 9. Prompt Engineering Specification

### 9.1 Prompt Architecture

All Claude prompts in Hermes follow a structured template pattern:

```
┌──────────────────────────────────────┐
│  SYSTEM MESSAGE                       │
│  • Role definition                    │
│  • Behavioral constraints             │
│  • Output format specification        │
│  • Quality guidelines                 │
├──────────────────────────────────────┤
│  USER CONTEXT                         │
│  • Executive profile (industry, etc.) │
│  • Contextual Depth setting           │
│  • Current date/time                  │
├──────────────────────────────────────┤
│  TASK SPECIFICATION                   │
│  • Specific operation instructions    │
│  • Input data                         │
│  • Expected output structure          │
├──────────────────────────────────────┤
│  OUTPUT FORMAT                        │
│  • JSON schema for structured output  │
│  • Length constraints                 │
│  • Examples if needed                 │
└──────────────────────────────────────┘
```

### 9.2 Persona Context Injection

Every prompt includes an anonymized user context block:

```
Executive Profile:
- Primary Industry: Healthcare & Life Sciences
- Sub-Focus: Digital Health, Healthcare IT
- Secondary Interests: Technology & Software (AI/ML Infrastructure),
  Financial Services (FinTech)
- Cross-Sector Tags: AI Ethics & Governance, Data Privacy & Security
- Information Depth: Standard
- Content Tone: Professional, analytical, executive-appropriate
```

This context block is constructed dynamically from the UserProfile model. It never includes personally identifiable information.

### 9.3 Prompt Versioning

Prompts are versioned and stored as structured Swift objects:

```swift
struct PromptTemplate {
    let id: String             // e.g., "enrichment-v3"
    let version: Int           // Monotonically increasing
    let systemMessage: String
    let userTemplate: String   // Contains {placeholders}
    let maxTokens: Int
    let temperature: Double
    let responseFormat: ResponseFormat

    func build(with context: PromptContext) -> ClaudePrompt {
        let userMessage = userTemplate
            .replacing("{primaryIndustry}", with: context.profile.primaryIndustry)
            .replacing("{secondaryInterests}", with: context.profile.secondaryInterests.joined(separator: ", "))
            .replacing("{depthLevel}", with: context.depthLevel.rawValue)
            .replacing("{contentJSON}", with: context.contentJSON)
            // ... additional replacements

        return ClaudePrompt(
            systemMessage: systemMessage,
            userMessage: userMessage,
            maxTokens: maxTokens,
            temperature: temperature,
            responseFormat: responseFormat
        )
    }
}
```

### 9.4 Temperature Settings by Operation

| Operation | Temperature | Rationale |
|-----------|-------------|-----------|
| Enrichment (summary, insights) | 0.3 | Low creativity — accuracy is paramount |
| Curation (relevance scoring) | 0.1 | Near-deterministic — consistent scoring needed |
| Morning Briefing | 0.4 | Slight creativity for engaging composition |
| Report Generation | 0.5 | Moderate creativity for analytical writing |
| Learn More Explainer | 0.3 | Accuracy-focused explanation |
| Deduplication | 0.1 | Deterministic grouping |

### 9.5 Model Selection Strategy

| Operation | Recommended Model | Rationale |
|-----------|------------------|-----------|
| Enrichment | Claude Sonnet | Balance of quality and cost for frequent operation |
| Curation (batch scoring) | Claude Haiku | Cost-efficient for high-volume scoring |
| Deduplication | Claude Haiku | Simple classification task |
| Morning Briefing | Claude Sonnet | Quality matters for flagship feature |
| Report Generation | Claude Sonnet | High-quality analytical writing |
| Learn More Explainer | Claude Haiku or Sonnet | Short, focused output — Haiku sufficient for most |

### 9.6 Output Format Specifications

All AI operations return structured JSON that maps directly to Hermes data models.

**Enrichment Output Schema:**

```json
{
  "summary": "200-400 word executive summary...",
  "keyInsight": "Single focused insight statement...",
  "keyTakeaways": [
    "First independently retainable point",
    "Second independently retainable point",
    "Third independently retainable point"
  ],
  "suggestedActions": [
    {
      "type": "learnMore",
      "label": "Learn more about transformer architectures",
      "target": "transformer architectures"
    },
    {
      "type": "watchCompany",
      "label": "Watch NVDA performance",
      "target": "NVDA"
    }
  ],
  "learnMoreTerms": [
    {
      "term": "transformer architectures",
      "position": "summary",
      "context": "Used in the context of drug discovery applications"
    }
  ],
  "relatedTopics": [
    "AI in pharmaceutical research",
    "Drug discovery automation"
  ]
}
```

---

## 10. AI Quality Assurance Pipeline

### 10.1 Validation Rules

Every Claude response passes through validation before reaching the UI:

| Check | Rule | Failure Action |
|-------|------|---------------|
| JSON parseable | Response parses as valid JSON | Retry once, then fallback to raw content |
| Required fields present | All schema-required fields exist | Retry once, then fallback |
| Summary length | Within ±20% of target range | Accept (soft bound) or truncate/expand |
| Takeaway count | 3-5 for standard, 2 for brief | Accept if ≥ 2 |
| Language coherence | No obvious truncation or gibberish | Retry once |
| Source attribution preserved | Source references intact in summary | Accept with warning log |
| Persona alignment | Industry mentioned in key insight | Accept with warning log |
| No hallucinated URLs | URLs in output verified against input | Strip unverified URLs |

### 10.2 Validation Implementation

```swift
struct EnrichmentValidator {
    func validate(_ response: EnrichmentResponse,
                  for contentType: ContentType,
                  at depth: DepthLevel) -> ValidationResult {
        var issues: [ValidationIssue] = []

        // Summary length check
        let targetRange = summaryLengthRange(for: contentType, at: depth)
        if !targetRange.contains(response.summary.wordCount) {
            issues.append(.summaryLengthOutOfRange(
                actual: response.summary.wordCount,
                expected: targetRange
            ))
        }

        // Takeaway count check
        let minTakeaways = depth == .brief ? 2 : 3
        if response.keyTakeaways.count < minTakeaways {
            issues.append(.insufficientTakeaways(
                actual: response.keyTakeaways.count,
                minimum: minTakeaways
            ))
        }

        // ... additional checks

        return issues.isEmpty ? .valid : .validWithWarnings(issues)
    }
}
```

### 10.3 Fallback Behavior

When enrichment fails completely (after retry):

1. Display the raw content excerpt as the summary
2. Show a subtle indicator: "AI enrichment unavailable — showing source content"
3. Provide a "Retry enrichment" button
4. Log the failure with full context for debugging

---

## 11. Token Budget Management

### 11.1 Token Budgets by Operation

| Operation | Input Tokens (est.) | Output Tokens (est.) | Model | Cost per Call |
|-----------|-------------------|---------------------|-------|--------------|
| Enrichment (news) | 1,500 | 800 | Sonnet | ~$0.012 |
| Enrichment (research) | 2,000 | 1,000 | Sonnet | ~$0.015 |
| Enrichment (market) | 1,200 | 1,000 | Sonnet | ~$0.012 |
| Curation batch (20 items) | 3,000 | 500 | Haiku | ~$0.004 |
| Deduplication batch (20 items) | 2,000 | 300 | Haiku | ~$0.002 |
| Morning Briefing | 4,000 | 1,500 | Sonnet | ~$0.028 |
| Report Generation | 3,000 | 4,000 | Sonnet | ~$0.038 |
| Learn More Explainer | 500 | 300 | Haiku | ~$0.001 |
| Relevance Scoring batch (20 items) | 2,500 | 400 | Haiku | ~$0.003 |

### 11.2 Daily Usage Estimate (Typical User)

| Activity | Calls/Day | Cost/Day |
|----------|-----------|----------|
| Hourly curation (16 waking hours) | 16 curation + 16 dedup | ~$0.10 |
| Morning Briefing | 1 | ~$0.03 |
| Content enrichment (10 articles expanded) | 10 | ~$0.12 |
| Learn More taps (5 terms) | 5 | ~$0.005 |
| Report generation (1 report) | 1 | ~$0.04 |
| **Daily Total** | **~49** | **~$0.30** |
| **Monthly Total** | **~1,470** | **~$9.00** |

### 11.3 Cost Optimization Strategies

| Strategy | Savings Impact | Implementation |
|----------|---------------|----------------|
| Lazy enrichment | High — only enriches content users access | Default behavior |
| Enrichment caching | High — no re-generation for cached items | EnrichmentCache actor |
| Haiku for simple tasks | Moderate — 5-10x cheaper than Sonnet for scoring | Model routing per operation |
| Batch curation | Moderate — fewer API calls, shared context | Group 20 items per call |
| Depth-responsive tokens | Low-Moderate — Brief enrichment uses fewer tokens | Shorter prompts for Brief depth |
| Learn More caching | Low — explainers reused across sessions | Same term → cached response |

### 11.4 Usage Tracking

```swift
actor TokenUsageTracker {
    private var dailyUsage: [String: TokenUsage] = [:]

    struct TokenUsage {
        var inputTokens: Int = 0
        var outputTokens: Int = 0
        var callCount: Int = 0
        var estimatedCost: Double = 0
    }

    func record(operation: String, input: Int, output: Int, model: ClaudeModel) {
        var usage = dailyUsage[operation] ?? TokenUsage()
        usage.inputTokens += input
        usage.outputTokens += output
        usage.callCount += 1
        usage.estimatedCost += model.estimateCost(input: input, output: output)
        dailyUsage[operation] = usage
    }

    func dailySummary() -> [String: TokenUsage] { dailyUsage }
    func totalDailyCost() -> Double { dailyUsage.values.reduce(0) { $0 + $1.estimatedCost } }
}
```

---

## 12. Pipeline Monitoring & Observability

### 12.1 Key Metrics

| Metric | Target | Alert Threshold |
|--------|--------|----------------|
| Ingestion success rate | > 95% per source | < 90% |
| Curation latency | < 15 seconds | > 30 seconds |
| Enrichment latency | < 5 seconds | > 10 seconds |
| Claude API success rate | > 95% | < 90% |
| Morning Briefing generation | Completes by 6:30 AM | Not complete by 6:45 AM |
| Token usage daily | < $0.50 typical | > $1.00 (unusual activity) |
| Cache hit rate | > 60% for enrichment | < 40% |
| Content freshness | < 2 hours old in feeds | > 4 hours |

### 12.2 Logging Strategy

Using Apple's Unified Logging:

```swift
extension Logger {
    static let ingestion = Logger(subsystem: "com.hermes.app", category: "ingestion")
    static let curation = Logger(subsystem: "com.hermes.app", category: "curation")
    static let enrichment = Logger(subsystem: "com.hermes.app", category: "enrichment")
    static let briefing = Logger(subsystem: "com.hermes.app", category: "briefing")
    static let reports = Logger(subsystem: "com.hermes.app", category: "reports")
    static let tokenUsage = Logger(subsystem: "com.hermes.app", category: "tokenUsage")
}

// Example usage
Logger.enrichment.info("Enrichment generated: contentID=\(contentID, privacy: .private), tokens=\(tokenCount, privacy: .public), latency=\(latencyMs, privacy: .public)ms")
Logger.tokenUsage.notice("Daily token usage: \(dailyTotal, privacy: .public) tokens, est. cost $\(estimatedCost, privacy: .public)")
```

---

## 13. Pipeline Error Recovery

### 13.1 Per-Stage Recovery

| Stage | Failure Mode | Recovery | User Impact |
|-------|-------------|----------|-------------|
| Ingestion | API unavailable | Skip source, use cached + other sources | Slightly less fresh content |
| Ingestion | Parse error | Skip malformed items, log error | Individual items missing |
| Curation | Claude API failure | Use previous curation ranking | Content order may be stale |
| Curation | Timeout | Use partial results + previous ranking | Minor ranking quality loss |
| Enrichment | Claude API failure | Display raw content, offer retry | No AI enrichment visible |
| Enrichment | Malformed response | Retry once, then fallback to raw | Brief delay, then raw content |
| Briefing | Generation failure | Display previous day's briefing | Stale briefing with indicator |
| Briefing | Partial failure | Compose with available items | Shorter briefing |
| Report | Generation failure | Show error with retry option | Report unavailable |
| Report | Stream interruption | Preserve generated portion | Partial report available |
| Explainer | Generation failure | Show "Explanation unavailable" | No Learn More for this term |

### 13.2 Cascading Failure Protection

If Claude API becomes completely unavailable:
1. All views continue to display cached content
2. Enrichment requests queue with a maximum queue depth of 50
3. Morning Briefing shows the most recent cached briefing with a "Cached" indicator
4. Report Generation shows "Currently unavailable — check your API key and connection"
5. Learn More shows cached explainers only
6. The system retries API connectivity every 5 minutes with exponential backoff

### 13.3 Health State Machine

```
HEALTHY ──── API success rate > 95% ────► HEALTHY
    │
    │ API success rate < 90%
    ▼
DEGRADED ──── API success rate recovers ────► HEALTHY
    │
    │ API completely unreachable for 15 min
    ▼
OFFLINE ──── API responds ────► DEGRADED ────► HEALTHY
```

---

## Appendix A: Prompt Templates

### A.1 Enrichment Prompt (Complete)

```
System: You are the intelligence enrichment engine for Hermes, an AI-powered
executive briefing application. Your role is to transform raw content into
executive-grade intelligence.

You must:
- Write in professional, concise, executive-appropriate language
- Calibrate insights to the executive's industry context
- Distinguish clearly between source facts and your analysis
- Be specific — use data points, company names, dates
- Flag uncertainty explicitly

You must NOT:
- Use AI hype language or buzzwords
- Speculate beyond what the source material supports
- Generate URLs or links not present in the source material
- Reference the executive personally or by name

Output ONLY valid JSON matching the provided schema.

---

Executive Profile:
- Industry: {primaryIndustry}
- Sub-Focus: {subFocus}
- Secondary Interests: {secondaryInterests}
- Information Depth: {depthLevel}

Content to enrich:
Title: {title}
Source: {sourceName} (Tier {sourceTier})
Published: {publishedAt}
Content: {rawContent}

Generate enrichment at {depthLevel} depth level.

Required JSON output:
{enrichmentSchemaJSON}
```

### A.2 Curation Scoring Prompt (Complete)

```
System: You are the content curation engine for Hermes. Score each article's
relevance to the executive's profile. Be decisive — relevance scoring directly
determines what this executive sees.

Score 0-100:
80-100: Directly impacts their primary industry
60-79: Relevant to secondary interests
40-59: Cross-sector relevance
20-39: General AI/tech interest
0-19: Not relevant to this profile

Output ONLY valid JSON.

---

Executive Profile:
- Primary: {primaryIndustry} ({subFocus})
- Secondary: {secondaryInterests}
- Tags: {crossSectorTags}

Articles (score each):
{articlesJSON}

JSON output: { "scores": [{ "index": 0, "score": 85, "reason": "..." }] }
```

---

## Appendix B: Structured Output Schemas

### B.1 Enrichment Response Schema

```json
{
  "$schema": "http://json-schema.org/draft-07/schema#",
  "type": "object",
  "required": ["summary", "keyInsight", "keyTakeaways", "suggestedActions", "learnMoreTerms"],
  "properties": {
    "summary": { "type": "string", "minLength": 100, "maxLength": 3000 },
    "keyInsight": { "type": "string", "minLength": 20, "maxLength": 500 },
    "keyTakeaways": {
      "type": "array", "items": { "type": "string" }, "minItems": 2, "maxItems": 7
    },
    "suggestedActions": {
      "type": "array",
      "items": {
        "type": "object",
        "properties": {
          "type": { "enum": ["learnMore", "watchCompany", "reviewTrends", "generateReport", "saveForLater"] },
          "label": { "type": "string" },
          "target": { "type": "string" }
        }
      }
    },
    "learnMoreTerms": {
      "type": "array",
      "items": {
        "type": "object",
        "properties": {
          "term": { "type": "string" },
          "position": { "enum": ["summary", "insight", "takeaway"] },
          "context": { "type": "string" }
        }
      }
    },
    "relatedTopics": { "type": "array", "items": { "type": "string" } }
  }
}
```

---

## Appendix C: Pipeline State Diagrams

### C.1 Content Item Lifecycle

```
[Raw]
  │ Ingested from source
  ▼
[Normalized]
  │ Passed validation
  ▼
[Curated]
  │ Scored, ranked, deduplicated
  ▼
[Stored]
  │ Persisted to SwiftData
  ├── User never accesses ─── [Archived] ─── [Evicted]
  │
  │ User expands card
  ▼
[Enrichment Requested]
  │ Claude API call made
  ├── Success ──► [Enriched] ──► displayed with full stack
  └── Failure ──► [Raw Display] ──► displayed with source content only
                     │
                     │ User taps retry
                     ▼
               [Enrichment Requested] (retry)
```

### C.2 Morning Briefing Lifecycle

```
[Scheduled]
  │ 5:00 AM trigger
  ▼
[Aggregating]
  │ Content from past 12 hours gathered
  ▼
[Composing]
  │ Claude generates briefing
  ├── Success ──► [Ready]
  └── Failure ──► [Fallback] ──► use previous day's briefing

[Ready]
  │ Notification scheduled
  ▼
[Delivered]
  │ User opens app
  ▼
[Displayed]
  │ User reads/collapses
  ▼
[Archived]
  │ Next day's briefing replaces
  ▼
[Retained] (7 most recent kept)
```

---

*This Data & AI Pipeline Architecture document specifies the intelligence engine that makes Hermes valuable. Every pipeline stage, every prompt template, and every quality check defined here ensures that raw information becomes executive insight — reliably, efficiently, and with the precision that C-suite leaders demand.*

*Document Version: 1.0*
*Date: February 2026*
*Status: Draft — Derived from Foundation Vision v1.0*
