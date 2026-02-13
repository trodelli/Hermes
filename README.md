# Hermes

**AI-curated intelligence for executives who shape the future of technology and business.**

Hermes transforms the fragmented landscape of AI and technology intelligence into a personalized, executive-grade briefing experience. It serves C-suite leaders who need clarity over volume — signal over noise — delivered through a premium mobile experience worthy of the executives it serves.

---

## The Problem

Executives navigating the AI revolution face a paradox: the more consequential AI becomes to strategy, the harder it is to stay meaningfully informed. General news aggregators cast too wide a net. Financial terminals serve traders, not strategists. AI newsletters are one-directional and generic. Enterprise research platforms are designed for teams, not individuals.

The cost of this gap is real — strategic decisions made with incomplete information, competitive threats that emerge without early warning, and opportunities in AI adoption that are missed or delayed.

## The Solution

Hermes is the executive's AI-powered intelligence companion. It combines intelligent curation, contextual enrichment, persona-driven personalization, on-demand report generation, and market intelligence in a single application designed for how executives actually consume information.

The name draws from the Greek messenger of the gods — and the design standard draws from the French house of Hermès. Every interaction reflects restraint, craft, and intentional detail.

---

## Core Capabilities

**Intelligent Curation** — AI-driven content filtering, ranking, and personalization across news, markets, research, and cultural trends. What surfaces in Hermes has earned its place.

**Contextual Enrichment** — AI-generated summaries, key insights, takeaways, and suggested actions transform raw content into executive intelligence. The enrichment layer answers not just *what happened* but *what does it mean* and *what should I consider*.

**Persona-Driven Personalization** — Every executive's experience is shaped by their industry, role, and interests. The same news story surfaces different insights for a healthcare CEO versus a fintech CFO. Personalization permeates every layer.

**On-Demand Reports** — Generate analytical reports on any AI or technology topic, powered by Claude. When an executive needs to understand a trend, evaluate a technology, or prepare for a strategic conversation, Hermes delivers research-grade reports on demand.

**Market Intelligence** — Financial data, stock tracking, watchlists, and AI-extracted M&A deal intelligence — all contextualized to the executive's industry profile.

---

## Architecture

Hermes is built with a five-view architecture unified by a shared AI intelligence layer:

| View | Purpose |
|------|---------|
| **Home** | Daily briefing, morning brief, top reads, market snapshot, trend spotlight |
| **News** | Date-organized AI & technology intelligence with category filtering |
| **Reports** | On-demand analytical report generation with streaming output |
| **Markets** | Financial data, watchlists, company profiles, M&A deal tracking |
| **Trends** | Cultural developments, emerging products, and social signal detection |

### Design Principles

- **Intelligence over information** — raw data becomes valuable only when enriched with context and relevance
- **AI should feel like competence, not spectacle** — the technology serves the experience, never becomes it
- **Privacy is a prerequisite** — personalization data stays on-device, API calls avoid PII
- **Elegance is efficiency** — complexity lives in the intelligence layer, not the interface

---

## Technology Stack

| Component | Technology | Rationale |
|-----------|------------|-----------|
| Language | Swift 6 | Strict concurrency, modern patterns |
| UI | SwiftUI (iOS 17+) | Declarative, reactive, Apple-native |
| Persistence | SwiftData | Native Swift modeling, @Model macro |
| AI Provider | Anthropic Claude API | Primary intelligence layer |
| Networking | URLSession | Native async/await, zero dependencies |
| Security | iOS Keychain | Secure credential storage |
| Audio | AVFoundation | Voice briefing synthesis |
| Logging | os.log | Structured, privacy-aware |
| Dependencies | **None** | Apple frameworks cover all V1 needs |

### Key Architectural Decisions

- **Zero third-party dependencies** — maximum stability, minimum attack surface
- **Actor-based concurrency** — shared mutable state managed through Swift actors
- **Protocol-oriented design** — all service interfaces defined as protocols for testability
- **Local-first** — the app functions with cached data offline; cloud services enhance but don't require
- **Lazy enrichment** — AI enrichment generated on-demand when users expand content, not pre-generated

---

## Getting Started

### Prerequisites

- Xcode 16.0 or later
- iOS 17.0+ deployment target
- An [Anthropic API key](https://console.anthropic.com/) (required for AI features)

### API Keys

Hermes uses a tiered API architecture. The **Anthropic Claude API key is the only required key** — it powers all AI curation, enrichment, and report generation. Additional data source keys progressively enhance the experience:

| Service | Purpose | Required |
|---------|---------|----------|
| **Anthropic Claude** | AI intelligence layer | Yes |
| NewsAPI | News content ingestion | Optional |
| Perigon | Premium news data | Optional |
| Finnhub | Financial market data | Optional |
| Alpha Vantage | Stock market data | Optional |
| Polygon.io | Financial data | Optional |
| YouTube Data API | Video content discovery | Optional |

All API keys are stored securely in the iOS Keychain and can be managed in Settings → AI Provider & API Keys.

### Build & Run

1. Clone the repository:
   ```bash
   git clone https://github.com/trodelli/Hermes.git
   cd Hermes
   ```

2. Open the project in Xcode:
   ```bash
   open Hermes.xcodeproj
   ```

3. Select your target device or simulator (iPhone, iOS 17+)

4. Build and run (⌘R)

5. Complete the onboarding flow and enter your Anthropic API key when prompted

---

## Project Structure

```
Hermes/
├── App/                          # App entry point, state, root view
├── Core/
│   ├── Errors/                   # Error types and user-facing errors
│   ├── Models/
│   │   ├── API/                  # API response models
│   │   ├── Domain/               # Business domain models
│   │   └── Taxonomy/             # Industry taxonomy and presets
│   ├── Services/
│   │   ├── AI/                   # Claude provider, prompt templates
│   │   ├── Content/              # Content pipeline, API clients
│   │   ├── Networking/           # Network client, rate limiter
│   │   ├── Notifications/        # Notification scheduling
│   │   ├── Persistence/          # SwiftData schema, cache management
│   │   ├── Personalization/      # Affinity engine, signal collection
│   │   ├── Search/               # Spotlight indexing
│   │   ├── Security/             # Keychain service
│   │   └── Sync/                 # Offline queue, sync management
│   └── Utilities/                # Constants, extensions, helpers
├── Features/
│   ├── Home/                     # Home view, briefing, collections
│   ├── News/                     # News feed, content cards
│   ├── Reports/                  # Report generation, streaming
│   ├── Markets/                  # Market data, M&A deals
│   ├── Trends/                   # Trend detection, social signals
│   ├── Settings/                 # API keys, preferences, profile
│   ├── Onboarding/               # Welcome flow, industry selection
│   └── Shared/                   # Shared UI components
├── Resources/                    # Assets, localization, taxonomy data
├── Documentation/                # Foundation documents
├── HermesTests/                  # Unit tests
└── HermesUITests/                # UI tests
```

---

## Privacy & Security

Hermes is designed with privacy as a prerequisite, not an afterthought:

- **On-device personalization** — user preferences, interaction signals, and persona data stay on the device
- **No PII in API calls** — AI prompts use anonymized persona context (industry + role), never personal identity
- **Keychain storage** — all API keys stored in the iOS Keychain with appropriate data protection
- **No tracking** — no analytics SDKs, no ad frameworks, no behavioral tracking
- **User control** — full visibility into stored data with the ability to clear everything

The principle: *Hermes knows your preferences but doesn't know your identity.*

---

## Status

Hermes is in active development. This is a **beta release** — the core architecture is established, all five views are operational, and the AI intelligence pipeline is functional. Ongoing refinement focuses on content delivery consistency, UI polish, and feature completeness.

### Current Version

- **Version:** 0.1.0-beta
- **Phase:** V1 Core — approaching V1 Complete
- **Platform:** iOS (iPhone)

---

## Documentation

Comprehensive foundation documents live in the `Documentation/Foundation/` directory:

| Document | Purpose |
|----------|---------|
| Foundation Vision | Strategic North Star — problem, vision, audience, design philosophy |
| Product Requirements | 78 requirements across 17 areas with acceptance criteria |
| Technical Architecture | System design, data models, concurrency, caching, security |
| Content Strategy | Source taxonomy, quality scoring, industry taxonomy |
| API Integration | API specifications, auth flows, rate limiting, error handling |
| Data & AI Pipeline | Content pipeline, prompt engineering, token budget management |
| Onboarding & Personalization | Persona system, progressive learning, taxonomy |
| UI/UX Design | Design system, component library, animation specs |
| Implementation Roadmap | 14-phase build sequence, dependency map, verification checkpoints |

---

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.

---

## Author

**Tom Rodelli** — [GitHub](https://github.com/trodelli)

---

*"Hermes delivers the right intelligence, to the right executive, at the right depth, at the right time — every time."*
