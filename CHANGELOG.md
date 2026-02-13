# Changelog

All notable changes to Hermes will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [0.1.0-beta] — 2026-02-13

### Added

- **Five-view architecture** — Home, News, Reports, Markets, Trends with tab-based navigation
- **AI intelligence layer** — Anthropic Claude API integration for curation, enrichment, and report generation
- **Onboarding wizard** — Industry selection, sub-sector refinement, interest configuration, API key setup
- **Content pipeline** — Multi-source ingestion from NewsAPI, Perigon, arXiv, RSS feeds, YouTube, Hacker News, and Reddit
- **AI enrichment** — On-demand summaries, key insights, takeaways, and suggested actions for all content
- **Morning briefing** — AI-composed daily intelligence digest on the Home view
- **Report generation** — On-demand analytical reports with streaming output and topic suggestions
- **Market intelligence** — Stock data via Finnhub/Alpha Vantage/Polygon, watchlists, company profiles
- **M&A deal extraction** — AI-powered extraction of merger and acquisition intelligence from news content
- **Trend detection** — Social signal monitoring across Hacker News, Reddit, and YouTube
- **Persona-driven personalization** — 15 industry sectors with sub-sectors, progressive behavioral learning
- **Collections** — Save and organize content into named collections
- **Voice briefing** — AVFoundation-powered audio synthesis of briefing content
- **Offline support** — Cached content access, offline action queue with sync
- **Notification system** — Morning brief, midday update, evening horizon scheduling
- **Settings** — API key management, content preferences, notification configuration, data privacy controls
- **Shared components** — Content action bar, skeleton loading, source badges, depth controls, enrichment sections
- **Accessibility** — VoiceOver support, Dynamic Type, high contrast colors
- **SwiftData persistence** — Full data model with migration support
- **Zero third-party dependencies** — Built entirely on Apple frameworks

### Architecture

- Swift 6 with strict concurrency checking
- SwiftUI with @Observable pattern for all ViewModels
- Actor-based concurrency for shared state
- Protocol-oriented service layer
- Keychain-based credential storage
- Unified logging with os.log
- Rate limiting and exponential backoff for all API clients

---

*This is the initial beta release. Hermes is under active development.*
