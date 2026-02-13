# Hermes — UI/UX Design Specification

**Document Type:** User Interface & Experience Design System
**Version:** 1.0
**Date:** February 2026
**Status:** Draft — Derived from Foundation Vision v1.0
**Parent Document:** HERMES_FOUNDATION_VISION.md
**Related Documents:** HERMES_PRD.md, HERMES_ONBOARDING_PERSONALIZATION.md, HERMES_TECHNICAL_ARCHITECTURE.md
**Classification:** Implementation Reference — Defines every surface the user sees and touches

---

> *"Restraint is luxury. The absence of unnecessary elements is itself a statement of confidence."*

---

## Table of Contents

1. [Purpose & Scope](#1-purpose--scope)
2. [Design Philosophy](#2-design-philosophy)
3. [Design System Foundation](#3-design-system-foundation)
4. [Typography System](#4-typography-system)
5. [Color System](#5-color-system)
6. [Spacing & Layout System](#6-spacing--layout-system)
7. [Component Library](#7-component-library)
8. [Navigation Architecture](#8-navigation-architecture)
9. [View Specifications — Home](#9-view-specifications--home)
10. [View Specifications — News](#10-view-specifications--news)
11. [View Specifications — Reports](#11-view-specifications--reports)
12. [View Specifications — Markets](#12-view-specifications--markets)
13. [View Specifications — Trends](#13-view-specifications--trends)
14. [Signature Interactions](#14-signature-interactions)
15. [Motion & Animation System](#15-motion--animation-system)
16. [Haptic Design Language](#16-haptic-design-language)
17. [State Design System](#17-state-design-system)
18. [Dark Mode & Appearance](#18-dark-mode--appearance)
19. [Accessibility Design](#19-accessibility-design)
20. [Responsive Layout & Device Adaptation](#20-responsive-layout--device-adaptation)
21. [Iconography & Visual Assets](#21-iconography--visual-assets)
22. [Appendix A: Design Constants (Swift)](#appendix-a-design-constants-swift)
23. [Appendix B: Screen Inventory](#appendix-b-screen-inventory)
24. [Appendix C: Animation Specifications](#appendix-c-animation-specifications)

---

## 1. Purpose & Scope

### 1.1 Document Purpose

This document is the definitive reference for every visual surface, interaction pattern, and design decision in Hermes. It translates the Hermès-level craft standard established in the Foundation Vision into concrete specifications that guide implementation — pixel values, timing curves, color tokens, component APIs, and state designs.

Every screen a user sees, every animation they experience, every haptic they feel, and every state they encounter is specified here. Implementation should produce results indistinguishable from these specifications.

### 1.2 Design Standard

Hermes is designed for C-suite executives — people with the highest design standards, the least patience for poor UX, and an intuitive sense for quality that comes from daily exposure to premium products. The design must match their world: confident, sophisticated, precise, and effortlessly elegant.

The standard is not "good iOS app." The standard is "an app that feels like Apple designed it for the executive market."

### 1.3 Platform Target

- **Primary:** iOS 17+ (iPhone)
- **Secondary:** iPadOS 17+ (iPad — responsive layout)
- **Design Language:** iOS native with Liquid Glass enhancements (iOS 26+ adaptive)
- **Framework:** SwiftUI with selective AppKit bridging

---

## 2. Design Philosophy

### 2.1 Foundational Principles

**Simplicity as Arrival**
Every screen should feel like there was no other way it could have been designed. Not minimal for minimalism's sake, but simple because the complexity has been deeply understood and resolved beneath the surface.

**Information Architecture First**
Before considering visual treatment, establish what information the user needs, in what priority, and at what level of detail. Design flows from information architecture, not the other way around.

**Progressive Disclosure**
Simple surface, power underneath. The morning briefing is scannable in 30 seconds. A tap reveals enrichment. Another tap opens the full source. Depth is available but never imposed.

**Respect for Attention**
Every element competes for cognitive resources. Earn attention by delivering value instantly, not by demanding it speculatively.

**Motion with Purpose**
Animations communicate state changes, guide attention, and create responsiveness. They never decorate or delay.

### 2.2 The Visual Language

Hermes's visual language sits at the intersection of three design traditions:

**iOS Native Foundation** — System controls, SF Symbols, San Francisco typeface, platform navigation patterns, Dynamic Type, system materials and glass effects.

**Financial Intelligence Overlay** — Clean data visualization, number formatting from financial platforms, directional color semantics (green/red), card-based containers, subtle separators for scannable streams.

**Hermès Brand Sensibility** — Restraint in ornamentation, premium spatial rhythm, distinctive but subtle accent color, typographic hierarchy tuned for executive reading, consistent material quality across all surfaces.

---

## 3. Design System Foundation

### 3.1 Design Tokens

All design values are centralized in a single source of truth. No magic numbers in views — every spacing value, color, font size, and timing curve references a design token.

```swift
enum HermesDesign {
    enum Spacing { ... }
    enum Typography { ... }
    enum Color { ... }
    enum Radius { ... }
    enum Animation { ... }
    enum Haptic { ... }
    enum Elevation { ... }
}
```

### 3.2 Grid System

Hermes uses a **4-point base grid** for all spatial relationships. Every spacing value, every margin, every padding is a multiple of 4 points.

```
Base unit: 4pt
Grid: 4pt increments
Content margins: 16pt (standard), 20pt (expanded)
Gutter: 12pt between elements
Card padding: 16pt
Section spacing: 24pt
```

### 3.3 Safe Areas & Margins

```
┌──────────────────────────────────┐
│         Status Bar (44pt)        │
├──────────────────────────────────┤
│ ┌──────────────────────────────┐ │
│ │     Navigation Bar (44pt)    │ │
│ ├──────────────────────────────┤ │
│ │  ┌────────────────────────┐  │ │
│ │  │                        │  │ │
│ │  │    Content Area        │  │ │
│ │  │    margin: 16pt        │  │ │
│ │  │                        │  │ │
│ │  └────────────────────────┘  │ │
│ ├──────────────────────────────┤ │
│ │     Tab Bar (49pt + safe)    │ │
│ └──────────────────────────────┘ │
└──────────────────────────────────┘
```

---

## 4. Typography System

### 4.1 Typeface

**San Francisco** — Apple's system typeface, exclusively. No custom fonts. San Francisco provides optical sizing, tabular figures for financial data, and seamless Dynamic Type integration.

### 4.2 Type Scale

Hermes uses a curated subset of the iOS type scale, optimized for executive content consumption:

| Token | iOS Style | Size | Weight | Line Height | Usage |
|-------|-----------|------|--------|-------------|-------|
| `displayLarge` | .largeTitle | 34pt | Bold | 41pt | View titles (Home, News, etc.) |
| `displayMedium` | .title | 28pt | Bold | 34pt | Section headers |
| `headline` | .title2 | 22pt | Semibold | 28pt | Card titles, report titles |
| `subheadline` | .title3 | 20pt | Semibold | 25pt | Sub-section headers |
| `bodyLarge` | .body | 17pt | Regular | 22pt | Primary body text, summaries |
| `bodyStandard` | .callout | 16pt | Regular | 21pt | Secondary body text |
| `bodySmall` | .subheadline | 15pt | Regular | 20pt | Supporting text |
| `caption` | .footnote | 13pt | Regular | 18pt | Metadata, timestamps |
| `captionSmall` | .caption | 12pt | Regular | 16pt | Source badges, tags |
| `data` | .body (monospaced) | 17pt | Medium | 22pt | Financial data, numbers |
| `dataSmall` | .callout (monospaced) | 16pt | Medium | 21pt | Compact financial data |

### 4.3 Typography Principles

**Generous body text.** Executive reading comfort demands slightly larger body text. Hermes uses 17pt body as the default — one step larger than many apps — because executives often read in suboptimal conditions (moving vehicles, bright sunlight, between meetings).

**Clear hierarchy.** At most three levels of typographic hierarchy on any screen. More creates visual noise; fewer lacks structure.

**Tabular figures for data.** All financial numbers use tabular (monospaced) figures so columns align naturally and values are comparable at a glance.

**Dynamic Type support.** All text scales with the user's Dynamic Type preference. Layouts adapt gracefully — content reflows rather than truncates.

### 4.4 Text Styles in SwiftUI

```swift
extension Font {
    static let hermesDisplayLarge = Font.system(.largeTitle, design: .default, weight: .bold)
    static let hermesHeadline = Font.system(.title2, design: .default, weight: .semibold)
    static let hermesBody = Font.system(.body, design: .default)
    static let hermesCaption = Font.system(.footnote, design: .default)
    static let hermesData = Font.system(.body, design: .monospaced, weight: .medium)
}
```

---

## 5. Color System

### 5.1 Color Philosophy

Hermes uses color with restraint. The palette is predominantly neutral — whites, grays, and blacks that let content breathe — with strategic accent color and semantic color for meaning.

### 5.2 Brand Accent

**Hermes Amber** — A warm, sophisticated amber tone that evokes the Hermès brand heritage without literal imitation. Used sparingly for interactive elements, selected states, and brand moments.

```swift
extension Color {
    static let hermesAccent = Color("HermesAmber")  // Asset catalog
    // Light mode: #C87D3A (warm amber)
    // Dark mode:  #D4944E (lighter amber for contrast)
}
```

The accent color is used for:
- Selected tab bar items
- Interactive highlights (tappable elements)
- "Learn More" highlighted terms
- Progress indicators
- CTA buttons
- Brand moments (onboarding, loading states)

The accent color is NOT used for:
- Body text
- Backgrounds
- Icons (unless interactive)
- Decorative elements

### 5.3 Semantic Colors

| Token | Light Mode | Dark Mode | Usage |
|-------|-----------|-----------|-------|
| `primaryText` | #000000 (opacity 0.87) | #FFFFFF (opacity 0.87) | Headlines, primary content |
| `secondaryText` | #000000 (opacity 0.60) | #FFFFFF (opacity 0.60) | Descriptions, metadata |
| `tertiaryText` | #000000 (opacity 0.38) | #FFFFFF (opacity 0.38) | Timestamps, hints |
| `primaryBackground` | System background | System background | Main screen background |
| `secondaryBackground` | System grouped bg | System grouped bg | Card backgrounds |
| `tertiaryBackground` | System grouped bg 2 | System grouped bg 2 | Nested elements |
| `separator` | System separator | System separator | Dividers between items |
| `marketGreen` | #34C759 | #30D158 | Positive market movement |
| `marketRed` | #FF3B30 | #FF453A | Negative market movement |
| `marketNeutral` | secondaryText | secondaryText | No change / neutral |
| `aiEnrichment` | #F5F0E8 | #2C2820 | AI-generated content background |
| `sourceProvenance` | #E8F0F5 | #1E2830 | Source attribution background |

### 5.4 Source Tier Colors

Subtle color indicators for content source credibility:

| Tier | Indicator | Light Mode | Dark Mode |
|------|-----------|-----------|-----------|
| Tier 1: Primary | Gold dot | #C8A94E | #D4B85E |
| Tier 2: Established | Silver dot | #8E8E93 | #98989D |
| Tier 3: Curated | Bronze dot | #A38B6D | #B09878 |
| Tier 4: Multimedia | Blue dot | #007AFF | #0A84FF |

### 5.5 Color Usage Rules

- **Never use color as the sole information carrier** — always pair with shape, text, or icon
- **System colors first** — use `Color.primary`, `Color.secondary`, and system materials before custom colors
- **Test both appearances** — every color must work in light and dark mode
- **Sufficient contrast** — WCAG AA minimum (4.5:1 for text, 3:1 for large text and UI components)

---

## 6. Spacing & Layout System

### 6.1 Spacing Scale

Based on 4-point grid with named tokens:

| Token | Value | Usage |
|-------|-------|-------|
| `xxs` | 2pt | Tight internal spacing |
| `xs` | 4pt | Compact element spacing |
| `sm` | 8pt | Between closely related elements |
| `md` | 12pt | Standard padding, gutter |
| `lg` | 16pt | Content margins, card padding |
| `xl` | 20pt | Between sections |
| `xxl` | 24pt | Major section boundaries |
| `xxxl` | 32pt | View header spacing |
| `huge` | 48pt | Dramatic spacing (onboarding) |

### 6.2 Card Layout Standards

Content cards are the primary information container in Hermes:

```
┌─────────────────────────────────────────┐
│ padding: 16pt                           │
│ ┌─────────────────────────────────────┐ │
│ │ Source Badge    ·    Timestamp      │ │  captionSmall
│ ├─────────────────────────────────────┤ │
│ │ spacing: 8pt                        │ │
│ ├─────────────────────────────────────┤ │
│ │ Headline Text                       │ │  headline (22pt)
│ │ (max 3 lines)                       │ │
│ ├─────────────────────────────────────┤ │
│ │ spacing: 6pt                        │ │
│ ├─────────────────────────────────────┤ │
│ │ One-line teaser text at brief depth │ │  bodySmall
│ ├─────────────────────────────────────┤ │
│ │ spacing: 8pt                        │ │
│ ├─────────────────────────────────────┤ │
│ │ ●Category  ·  3 min read  ·  ★     │ │  captionSmall
│ └─────────────────────────────────────┘ │
│                                         │
└─────────────────────────────────────────┘
  corner radius: 12pt
  shadow: subtle elevation
  margin between cards: 12pt
```

### 6.3 Expanded Content Layout

When a card expands to show full enrichment:

```
┌─────────────────────────────────────────┐
│ padding: 16pt                           │
│                                         │
│ [Source Badge]  ·  [Timestamp]          │
│                                         │
│ HEADLINE TEXT                           │  headline
│ (full length)                           │
│                                         │
│ ────────────── separator ────────────── │
│                                         │
│ AI SUMMARY                              │  bodyLarge
│ (200-400 words)                         │
│ Text with highlighted terms for         │
│ Learn More intelligence loop            │
│                                         │
│ ┌─ Key Insight ──────────────────────┐  │
│ │ "So what" statement framed for     │  │  bodyStandard, aiEnrichment bg
│ │ the executive's industry context   │  │
│ └────────────────────────────────────┘  │
│                                         │
│ KEY TAKEAWAYS                           │  subheadline
│ • Takeaway 1                            │  bodyStandard
│ • Takeaway 2                            │
│ • Takeaway 3                            │
│                                         │
│ RELATED CONTENT                         │  subheadline
│ ┌──────┐ ┌──────┐ ┌──────┐             │
│ │ Card │ │ Card │ │ Card │             │  Compact cards
│ └──────┘ └──────┘ └──────┘             │
│                                         │
│ SUGGESTED ACTIONS                       │  subheadline
│ [Learn More: term] [Watch: AAPL]       │  Action chips
│ [Generate Report] [Save for Later]     │
│                                         │
│ ────────────── separator ────────────── │
│                                         │
│ Source: [Publication] · Tier [N]        │  caption, sourceProvenance bg
│ Author: [Name] · [Original Link →]     │
│                                         │
└─────────────────────────────────────────┘
```

---

## 7. Component Library

### 7.1 Content Card

The fundamental content container. Used across all views.

**Variants:**
- `standard` — full card with source, headline, teaser, metadata
- `compact` — headline and source only (for related content, search results)
- `featured` — larger treatment for Home view featured intelligence
- `market` — financial data card with price/change display
- `trend` — visual-forward card for Trends view (image/video thumbnail prominent)

**Properties:**
```swift
struct ContentCard: View {
    let content: ContentItem
    let variant: CardVariant
    let isExpanded: Bool
    let onTap: () -> Void
    let onSave: () -> Void
    let onShare: () -> Void
}
```

**States:**
- Default: neutral surface, standard shadow
- Pressed: slight scale reduction (0.98), shadow intensifies
- Expanded: full enrichment visible, card fills width
- Saved: subtle indicator (bookmark icon filled)

### 7.2 Source Badge

Displays content provenance with credibility indicator.

```
┌─────────────────────────────┐
│  ● Reuters  ·  Tier 1       │
└─────────────────────────────┘
```

**Components:**
- Tier indicator dot (colored per tier)
- Source name (captionSmall, semibold)
- Tier label (captionSmall, secondary text)
- Optional: source logo/favicon (12×12pt)

### 7.3 Market Data Cell

Displays stock/index information in the Markets view.

```
┌─────────────────────────────────────┐
│  NVDA           $892.45    ▲ +2.3%  │
│  NVIDIA Corp    Vol: 34.2M          │
└─────────────────────────────────────┘
```

**Components:**
- Symbol (data font, semibold)
- Company name (caption, secondary)
- Price (data font, primary)
- Change (data font, market green/red)
- Direction indicator (SF Symbol: `arrow.up.right` / `arrow.down.right`)
- Volume (caption, tertiary)

### 7.4 Depth Control Toggle

The Contextual Depth Control — accessible from Home view and as a persistent element.

```
┌─────────────────────────────────┐
│  Brief  │ Standard │    Deep    │
│         │ ████████ │            │
└─────────────────────────────────┘
```

**Design:**
- Segmented control with three options
- Selected state: accent fill with white text
- Unselected state: transparent with primary text
- Compact visual footprint
- Transition between states: smooth fill animation (0.2s)

### 7.5 Action Chips

Small, tappable elements for suggested actions.

```
┌──────────────────┐  ┌───────────────┐
│ 📖 Learn More    │  │ 📊 Watch AAPL │
└──────────────────┘  └───────────────┘
```

**Design:**
- Rounded rectangle (radius: 8pt)
- Padding: 8pt horizontal, 6pt vertical
- Icon + label
- Background: tertiaryBackground
- Tapped: accent background with white text

### 7.6 Section Header

Consistent headers for content sections within views.

```swift
struct SectionHeader: View {
    let title: String
    let action: (() -> Void)?  // Optional "See All" action
    let subtitle: String?
}
```

**Design:**
- Title: subheadline weight
- "See All" link: accent color, caption size
- Optional subtitle: caption, secondary text
- Bottom padding: sm (8pt)

### 7.7 Intelligence Loop Card

The "Learn More" explainer card that appears when highlighted terms are tapped.

```
┌─────────────────────────────────────────┐
│  ✨ Learn More: Transformer Architectures│
│  ─────────────────────────────────────  │
│                                         │
│  Transformer architectures use self-    │
│  attention mechanisms to process data   │
│  in parallel...                         │
│                                         │
│  For your industry (Healthcare):        │
│  These architectures power the drug     │
│  discovery models that are reducing     │
│  clinical trial timelines...            │
│                                         │
│              [Dismiss]                  │
└─────────────────────────────────────────┘
```

**Design:**
- Appears as a floating card from the tapped term
- Background: secondaryBackground with subtle border
- Maximum height: 60% of screen
- Scrollable if content exceeds height
- Dismiss: tap outside, swipe down, or dismiss button
- AI-generated content indicator: subtle sparkle icon and "AI" label

---

## 8. Navigation Architecture

### 8.1 Tab Bar Navigation

Hermes uses a standard iOS tab bar as the primary navigation mechanism:

```
┌─────────────────────────────────────────┐
│                                         │
│              [Content Area]             │
│                                         │
├─────────────────────────────────────────┤
│  🏠     📰     📊     📈     🔮       │
│ Home    News  Reports Markets Trends    │
└─────────────────────────────────────────┘
```

**Tab Bar Design:**
- Standard iOS tab bar with system blur material
- SF Symbol icons for each tab
- Active tab: accent color (Hermes Amber)
- Inactive tab: secondary text color
- Labels always visible (not icon-only)
- Badge support for unread content indicators

**Tab Icons:**

| Tab | SF Symbol | Label |
|-----|-----------|-------|
| Home | `house.fill` / `house` | Home |
| News | `newspaper.fill` / `newspaper` | News |
| Reports | `doc.text.fill` / `doc.text` | Reports |
| Markets | `chart.line.uptrend.xyaxis` | Markets |
| Trends | `sparkles` | Trends |

### 8.2 Navigation Hierarchy

```
Tab Bar (5 tabs)
├── Home
│   ├── Morning Briefing (expandable inline)
│   ├── Content Detail (push navigation)
│   ├── Settings (modal or push)
│   └── Collections (push navigation)
│
├── News
│   ├── Category Segments (News / Op-Eds / Scholarly)
│   ├── Content Detail (push or expand inline)
│   └── Learn More Cards (overlay)
│
├── Reports
│   ├── Report Generation (inline flow)
│   ├── Generated Report View (push)
│   ├── Report History (list)
│   └── PDF Export (share sheet)
│
├── Markets
│   ├── Sub-tabs (Markets / M&A)
│   ├── Company Profile (push)
│   ├── Watch List Management (inline edit)
│   └── Deal Detail (push)
│
└── Trends
    ├── Content Feed (scroll)
    ├── Content Detail (push or expand)
    └── Media Playback (inline or full-screen)
```

### 8.3 Navigation Principles

- **Shallow hierarchy** — maximum 3 levels deep from any tab
- **Predictable back** — always return to the previous state
- **State preservation** — switching tabs preserves scroll position and state
- **Contextual actions** — long-press for contextual menus (save, share, open in Safari)
- **Swipe gestures** — swipe from left edge for back navigation (system standard)

---

## 9. View Specifications — Home

### 9.1 Home View Purpose

The executive's daily starting point — a curated aggregation of the most relevant content from across all of Hermes, personalized to their profile.

### 9.2 Home View Layout

```
┌─────────────────────────────────────────┐
│ Home                          ⚙️ 🔍    │  displayLarge + nav actions
├─────────────────────────────────────────┤
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │  ☀️ Good Morning, February 8        │ │  Morning Briefing Banner
│ │  Your intelligence briefing is ready │ │
│ │  ▸ Expand                           │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ ┌ Depth Control ─────────────────────┐  │
│ │ Brief │ Standard │ Deep            │  │  Segmented control
│ └────────────────────────────────────┘  │
│                                         │
│ FEATURED INTELLIGENCE                   │  Section header
│ ┌─────────────────────────────────────┐ │
│ │  [Featured Content Card]            │ │  Large card variant
│ │  Full enrichment preview            │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ TOP READS                    See All → │  Section header + action
│ ┌──────────┐ ┌──────────┐             │
│ │ Card 1   │ │ Card 2   │  ...        │  Horizontal scroll
│ └──────────┘ └──────────┘             │
│                                         │
│ MARKET SNAPSHOT                         │  Section header
│ ┌─────────────────────────────────────┐ │
│ │ S&P 500: 5,234  ▲ +0.8%            │ │  Compact market data
│ │ NASDAQ:  16,445  ▲ +1.2%           │ │
│ │ Watch: NVDA ▲ +3.1%  AAPL ▼ -0.4% │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ TREND SPOTLIGHT                         │  Section header
│ ┌─────────────────────────────────────┐ │
│ │ [Trend Card with visual]            │ │  Image-forward card
│ └─────────────────────────────────────┘ │
│                                         │
│ ON THIS DAY IN TECH                     │  Section header
│ ┌─────────────────────────────────────┐ │
│ │  📅 2016: AlphaGo defeats Lee Sedol │ │  Historical note card
│ └─────────────────────────────────────┘ │
│                                         │
└─────────────────────────────────────────┘
```

### 9.3 Morning Briefing Banner

**Collapsed State:**
- Accent-tinted card at top of Home view
- Greeting: "Good Morning" / "Good Afternoon" / "Good Evening" (time-aware)
- Date: "February 8, 2026"
- Teaser: "Your intelligence briefing is ready" or brief lead item
- Expand indicator: chevron or "Expand" label
- Subtle pulse animation on first appearance

**Expanded State:**
- Full briefing content reveals with spring animation
- Lead item with brief summary
- 3-5 additional bullet items
- Market status line
- Forward-looking item
- "Collapse" action to return to compact form
- Voice Briefing button (if enabled): "▶ Listen"

### 9.4 Home View Interactions

- **Pull to refresh** — standard iOS pull-to-refresh, fetches latest content
- **Scroll** — continuous vertical scroll through all sections
- **Tap card** — navigates to content detail or expands inline
- **Long-press card** — contextual menu: Save, Share, Open Source, Hide
- **Depth toggle** — switches depth level, content reloads with new depth
- **Settings gear** — navigates to Settings
- **Search icon** — universal search across all content

---

## 10. View Specifications — News

### 10.1 News View Layout

```
┌─────────────────────────────────────────┐
│ News                            🔍      │  displayLarge
├─────────────────────────────────────────┤
│ ┌─────┬────────────┬───────────────┐    │
│ │ News│  Op-Eds    │   Scholarly   │    │  Segmented control
│ │█████│            │               │    │
│ └─────┴────────────┴───────────────┘    │
│                                         │
│ ── TODAY ──────────────────────────────  │  Date header
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │ [Content Card 1]                    │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │ [Content Card 2]                    │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │ [Content Card 3]                    │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ ── YESTERDAY ─────────────────────────  │  Date header
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │ [Content Card 4]                    │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ ...continues...                         │
│                                         │
└─────────────────────────────────────────┘
```

### 10.2 News Categories

Three content categories accessible via segmented control:

| Category | Content | Sources | Icon |
|----------|---------|---------|------|
| **News** | Breaking news, announcements, industry developments | Tier 1-2 (Reuters, AP, TechCrunch, etc.) | `newspaper` |
| **Op-Eds** | Opinion pieces, analysis, commentary | Tier 2-3 (MIT Tech Review, expert blogs) | `text.quote` |
| **Scholarly** | Academic papers, research publications | Tier 1 (arXiv, Semantic Scholar) | `books.vertical` |

### 10.3 Date Headers

Date headers serve as scroll anchors:
- "Today" — bold, primary text
- "Yesterday" — standard, primary text
- Older dates: "Monday, February 3" format
- Sticky behavior: current date header sticks to top during scroll

### 10.4 Content Card Expansion

Cards expand inline when tapped, revealing full enrichment:

**Animation:**
1. Card border subtly highlights (accent color, 0.1s)
2. Content below shifts down with spring animation (duration: 0.35s)
3. Enrichment content fades in (opacity: 0 → 1, 0.25s, 0.1s delay)
4. "Learn More" terms highlight with subtle pulse

**Collapse:**
1. Enrichment fades out (0.15s)
2. Card contracts with spring animation (0.3s)
3. Content below shifts up to fill space

---

## 11. View Specifications — Reports

### 11.1 Reports View Layout

```
┌─────────────────────────────────────────┐
│ Reports                                  │  displayLarge
├─────────────────────────────────────────┤
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │  🔍 What would you like to          │ │  Search/prompt field
│ │     explore?                        │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ SUGGESTED TOPICS                        │  Section header
│ ┌──────────────┐ ┌──────────────────┐  │
│ │ AI in Drug   │ │ Cloud Security   │  │  Topic chips
│ │ Discovery    │ │ Trends 2026      │  │
│ └──────────────┘ └──────────────────┘  │
│ ┌──────────────┐ ┌──────────────────┐  │
│ │ LLM Pricing  │ │ Semiconductor    │  │
│ │ Trends       │ │ Supply Chain     │  │
│ └──────────────┘ └──────────────────┘  │
│                                         │
│ RECENT REPORTS                 See All →│  Section header
│ ┌─────────────────────────────────────┐ │
│ │ 📄 AI Adoption in Healthcare        │ │  Report history cards
│ │    Generated Feb 7 · 1,200 words    │ │
│ └─────────────────────────────────────┘ │
│ ┌─────────────────────────────────────┐ │
│ │ 📄 Transformer Model Comparison     │ │
│ │    Generated Feb 5 · 2,400 words    │ │
│ └─────────────────────────────────────┘ │
│                                         │
└─────────────────────────────────────────┘
```

### 11.2 Report Generation Flow

**Step 1: Topic Entry**
User types or selects a topic. As they type, intelligent suggestions appear.

**Step 2: Scope Preview**
Before generation begins, a brief preview appears:
```
┌─────────────────────────────────────────┐
│  Report Preview                          │
│                                         │
│  Topic: AI Adoption in Healthcare 2026  │
│                                         │
│  This report will cover:                │
│  • Current AI adoption rates            │
│  • Key technologies and providers       │
│  • Regulatory considerations            │
│  • Industry forecast and implications   │
│                                         │
│  Est. length: 1,200-1,500 words         │
│  Est. generation time: 30-45 seconds    │
│                                         │
│  [Generate Report]    [Modify Topic]    │
└─────────────────────────────────────────┘
```

**Step 3: Streaming Generation**
Report generates with visible streaming text:
- Progress bar at top (indeterminate → determinate as sections complete)
- Text streams in section by section
- Cancel button always available
- Sections appear with fade-in animation

**Step 4: Completed Report**
Full report displayed with export actions:
- Share button (share sheet)
- PDF export button
- Save to collection
- Copy text

---

## 12. View Specifications — Markets

### 12.1 Markets View Layout

```
┌─────────────────────────────────────────┐
│ Markets                                  │  displayLarge
├─────────────────────────────────────────┤
│ ┌──────────────┬────────────────────┐   │
│ │   Markets    │      M&A Deals     │   │  Sub-tab control
│ │  ████████    │                    │   │
│ └──────────────┴────────────────────┘   │
│                                         │
│ YOUR WATCH LIST                         │  Section header
│ ┌─────────────────────────────────────┐ │
│ │ NVDA   $892.45   ▲ +2.3%          │ │  Market data cells
│ │ MSFT   $415.20   ▲ +0.8%          │ │
│ │ AAPL   $198.75   ▼ -0.4%          │ │
│ │ [+ Add to Watch List]              │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ INDEXES                                 │  Section header
│ ┌─────────────────────────────────────┐ │
│ │ S&P 500   5,234.18   ▲ +0.8%      │ │
│ │ NASDAQ    16,445.32  ▲ +1.2%      │ │
│ │ Dow Jones 38,912.47  ▲ +0.3%      │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ AI & TECH STOCKS                        │  Section header
│ ┌─────────────────────────────────────┐ │
│ │ [Stock cells for industry-relevant  │ │
│ │  companies from preset]             │ │
│ └─────────────────────────────────────┘ │
│                                         │
└─────────────────────────────────────────┘
```

### 12.2 Company Profile

When a stock/company is tapped:

```
┌─────────────────────────────────────────┐
│ ← NVDA                                  │
│    NVIDIA Corporation                    │
├─────────────────────────────────────────┤
│                                         │
│ $892.45        ▲ +$20.15 (+2.31%)      │  Large data display
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │  [Price Chart — 1D/1W/1M/3M/1Y]    │ │  Interactive chart
│ └─────────────────────────────────────┘ │
│                                         │
│ KEY METRICS                             │
│ Market Cap    $2.2T    P/E Ratio  65.3 │
│ Volume        34.2M    52W High   $950 │
│ Div Yield     0.03%    52W Low    $475 │
│                                         │
│ ── AI ANALYSIS ─────────────────────── │
│ ┌─────────────────────────────────────┐ │
│ │  ✨ AI-Generated Company Analysis    │ │  aiEnrichment background
│ │                                     │ │
│ │  NVIDIA continues to dominate the   │ │
│ │  AI chip market with its H100 and   │ │
│ │  upcoming B200 processors...        │ │
│ │                                     │ │
│ │  For Healthcare executives:         │ │
│ │  NVIDIA's Clara platform directly   │ │
│ │  impacts diagnostic AI hardware...  │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ RECENT NEWS                             │
│ [Compact news cards for this company]   │
│                                         │
└─────────────────────────────────────────┘
```

### 12.3 M&A Deals Tab

```
┌─────────────────────────────────────────┐
│ ACTIVE DEALS                             │
│ ┌─────────────────────────────────────┐ │
│ │ Company A → Company B               │ │
│ │ $4.2B · Pending regulatory approval │ │
│ │ Relevance: High for Healthcare      │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │ Company C → Company D               │ │
│ │ $1.8B · Completed                   │ │
│ │ Relevance: Medium for Technology    │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ RECENT COMPLETIONS                      │
│ [More deal cards...]                    │
└─────────────────────────────────────────┘
```

---

## 13. View Specifications — Trends

### 13.1 Trends View Layout

The most visually rich and dynamic view — closer to a curated social feed than a news stream.

```
┌─────────────────────────────────────────┐
│ Trends                           🔍     │  displayLarge
├─────────────────────────────────────────┤
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │  ┌─────────────────────────────┐    │ │  Featured trend (image-forward)
│ │  │  [Large Image/Video Thumb]  │    │ │
│ │  └─────────────────────────────┘    │ │
│ │  New AI Product: Claude 4.0         │ │
│ │  Anthropic's latest model sets...   │ │
│ │  🏷️ AI Products · 2 min read        │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ ┌────────────────┐ ┌────────────────┐  │
│ │ [Compact Card] │ │ [Compact Card] │  │  2-column grid
│ │ Research       │ │ Viral Trend    │  │
│ │ breakthrough   │ │ AI image gen   │  │
│ └────────────────┘ └────────────────┘  │
│                                         │
│ ┌─────────────────────────────────────┐ │
│ │  🎬 VIDEO                           │ │  Video content card
│ │  ┌─────────────────────────────┐    │ │
│ │  │  [YouTube Thumbnail]  ▶    │    │ │
│ │  └─────────────────────────────┘    │ │
│ │  Senate AI Hearing Highlights       │ │
│ │  Key moments from yesterday's...    │ │
│ └─────────────────────────────────────┘ │
│                                         │
│ ┌────────────────┐ ┌────────────────┐  │
│ │ [Product Hunt] │ │ [Usage Pattern]│  │  Mixed grid
│ │ New AI app     │ │ How execs use  │  │
│ │ launch         │ │ Claude daily   │  │
│ └────────────────┘ └────────────────┘  │
│                                         │
└─────────────────────────────────────────┘
```

### 13.2 Trends Content Variety

The Trends view uses a **masonry-style mixed layout** with varied card sizes:

- **Large cards** (full width): Featured trends, video content
- **Medium cards** (half width): Product launches, research highlights
- **Compact cards** (half width): Quick trends, usage patterns

This visual variety creates the energy and discovery feel that distinguishes Trends from the more structured News view.

---

## 14. Signature Interactions

### 14.1 Learn More Intelligence Loop

The signature Hermes interaction — tapping highlighted terms for AI-generated explainers.

**Visual Treatment of Highlighted Terms:**
- Underline style: dotted underline in accent color (Hermes Amber)
- Weight: slightly bolder than surrounding text (medium weight)
- Distinguishable from hyperlinks (which use standard blue/accent)

**Activation Animation:**
1. User taps highlighted term
2. Haptic: distinctive double-tap pattern (the "Hermes tap")
3. Term scales briefly (1.05, 0.15s, spring)
4. Intelligence Loop card expands from the term's position
5. Card enters with spring animation (damping: 0.85, stiffness: 300)
6. Background dims slightly (0.2 opacity overlay, 0.2s)
7. Content streams in if being generated

**Card Position:**
- Appears below the tapped term when space is available
- Appears above the tapped term if near bottom of screen
- Always within visible screen area (no offscreen cards)
- Maximum width: screen width minus 32pt margins

**Dismissal:**
- Tap outside the card
- Swipe down on the card
- Tap dismiss button
- Card contracts with reverse spring animation

**Nested Intelligence Loop:**
Within an explainer card, additional terms may be highlighted. The user can tap these for deeper exploration, up to 3 levels. At the third level, terms are no longer highlighted — the system gently bounds depth.

### 14.2 Morning Briefing Voice Mode

**Activation:**
- "▶ Listen" button within the expanded morning briefing
- Or Siri: "Hey Siri, give me my Hermes briefing"

**Playback UI:**
```
┌─────────────────────────────────────────┐
│  🔊 Morning Briefing                    │
│  ▶ ──────●───────────── 2:34 / 4:15    │
│                                         │
│  Currently: Market Summary              │
│  Next: Forward-Looking Items            │
│                                         │
│  [⏪ 15s]   [⏯ Play/Pause]   [15s ⏩]  │
│  [1.0× Speed]                           │
└─────────────────────────────────────────┘
```

### 14.3 Contextual Depth Toggle

**Interaction:**
- Tap to switch between Brief / Standard / Deep
- Content in current view smoothly transitions to new depth
- Cards expand or contract based on depth level
- Transition uses matched geometry for smooth content rearrangement

---

## 15. Motion & Animation System

### 15.1 Animation Principles

**Purposeful** — Every animation communicates something: a state change, a spatial relationship, or feedback for an action. No decorative animation.

**Swift** — Animations complete quickly. The user should never wait for an animation to finish before they can act.

**Natural** — Spring physics for interactive elements. Ease curves for transitions. No linear motion.

**Accessible** — All animations respect "Reduce Motion" accessibility setting with graceful alternatives.

### 15.2 Animation Tokens

| Token | Duration | Curve | Usage |
|-------|----------|-------|-------|
| `quick` | 0.15s | easeOut | Micro-interactions (highlights, toggles) |
| `standard` | 0.25s | spring (damping: 0.85) | Card expansion, navigation |
| `emphasized` | 0.35s | spring (damping: 0.8) | Major transitions, onboarding |
| `entrance` | 0.4s | spring (damping: 0.75) | First appearance of content |
| `exit` | 0.2s | easeIn | Content removal, dismissal |

### 15.3 Standard Animations

**Card Expansion:**
- Duration: `standard` (0.25s)
- Curve: spring (damping: 0.85, stiffness: 300)
- Content below shifts with same spring
- Enrichment fades in with 0.1s delay

**Tab Switching:**
- Cross-dissolve between tab contents
- Duration: `quick` (0.15s)
- Preserve scroll position per tab

**Pull to Refresh:**
- Standard iOS pull-to-refresh mechanics
- Custom refresh indicator: subtle Hermes logo rotation

**Intelligence Loop:**
- Card entrance: spring (damping: 0.85, stiffness: 300), 0.35s
- Background overlay: opacity 0 → 0.2, 0.2s ease
- Content streaming: character-by-character fade-in

**View Navigation (Push):**
- Standard iOS push animation
- Matched geometry for hero elements (e.g., card → detail)

### 15.4 Reduce Motion Alternatives

When "Reduce Motion" is enabled:

| Standard Animation | Reduced Motion Alternative |
|-------------------|---------------------------|
| Spring expansion | Cross-dissolve (0.2s) |
| Spring entrance | Opacity fade (0.15s) |
| Pull-to-refresh custom | Standard iOS indicator |
| Intelligence loop spring | Simple opacity + offset (0.15s) |
| Onboarding stagger | Simultaneous appearance |
| Tab transition | Instant switch (no animation) |

---

## 16. Haptic Design Language

### 16.1 Haptic Vocabulary

Hermes uses a consistent haptic language that reinforces interactions:

| Interaction | Haptic | Feedback Type |
|------------|--------|---------------|
| Tap navigation | `.impact(.light)` | Light acknowledgment |
| Select/toggle | `.impact(.medium)` | Confirms selection |
| Save to collection | `.notification(.success)` | Positive confirmation |
| Share action | `.impact(.light)` | Acknowledgment |
| Learn More activation | Custom: double light | Signature "Hermes tap" |
| Pull-to-refresh trigger | `.impact(.medium)` | Threshold reached |
| Depth level change | `.selection` | Setting changed |
| Error/failure | `.notification(.error)` | Problem occurred |
| Long-press menu | `.impact(.heavy)` | Context menu trigger |

### 16.2 The "Hermes Tap"

The Learn More intelligence loop uses a distinctive haptic pattern:

```swift
func hermesHaptic() {
    let generator = UIImpactFeedbackGenerator(style: .light)
    generator.prepare()
    generator.impactOccurred()

    DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
        generator.impactOccurred(intensity: 0.6)
    }
}
```

This double-tap pattern becomes associated with the intelligence loop — users learn to recognize it as "Hermes is generating an explanation."

---

## 17. State Design System

### 17.1 State Types

Every view and component considers all possible states:

| State | Description | Design Treatment |
|-------|-------------|-----------------|
| **Empty** | No content available | Illustration + explanation + CTA |
| **Loading (Initial)** | First load, no cached content | Skeleton screens |
| **Loading (Refresh)** | Refreshing with cached content visible | Pull-to-refresh indicator |
| **Loaded** | Content successfully displayed | Standard layout |
| **Error** | Something went wrong | Error message + retry action |
| **Partial** | Some content loaded, some failed | Available content + error indicator |
| **Offline** | No network connectivity | Cached content + offline badge |
| **Generating** | AI is producing content | Streaming indicator |

### 17.2 Empty States

Empty states are opportunities, not failures. Each includes:
- An illustrative SF Symbol (large, secondary color)
- A clear title explaining the state
- A helpful description guiding the user
- A primary action to resolve the empty state

**Examples:**

**News — No Content:**
```
        📰
    No News Yet

    Hermes is preparing your personalized
    intelligence feed. This usually takes
    just a moment.

    [Refresh Now]
```

**Reports — No Reports Generated:**
```
        📊
    Your Reports

    Generate your first report on any AI
    or technology topic. Hermes will create
    a comprehensive analysis.

    [Generate a Report]
```

**Collections — Empty:**
```
        🔖
    No Saved Items

    Save articles, reports, and trends
    by tapping the bookmark icon on any
    content card.

    [Browse News]
```

### 17.3 Loading States (Skeleton Screens)

Instead of spinners, Hermes uses skeleton screens that mirror the layout of the content being loaded:

```
┌─────────────────────────────────────────┐
│ ████████  ·  ██████                     │  Source + timestamp placeholder
│                                         │
│ ████████████████████████████            │  Headline placeholder
│ ██████████████████                      │
│                                         │
│ ████████████████████████████████████    │  Teaser placeholder
│                                         │
│ ████████  ·  ████  ·  ██               │  Metadata placeholder
└─────────────────────────────────────────┘
```

**Skeleton animation:** Subtle shimmer effect — a gradient highlight sweeps left to right across placeholders (2s cycle, ease-in-out).

### 17.4 Error States

Error states provide clear, actionable guidance:

```
┌─────────────────────────────────────────┐
│        ⚠️                               │
│  Couldn't Load Content                  │
│                                         │
│  Check your internet connection or      │
│  try again in a moment.                 │
│                                         │
│  [Retry]        [Use Offline Mode]      │
└─────────────────────────────────────────┘
```

**Error types and messages:**

| Error | Title | Message | Actions |
|-------|-------|---------|---------|
| Network | Couldn't Load Content | Check your internet connection | Retry, Use Offline |
| API Key | Intelligence Unavailable | Your API key may have expired | Open Settings, Retry |
| Rate Limit | Briefly Unavailable | We're preparing your content | Auto-retry (countdown) |
| Server | Service Issue | Our data sources are temporarily down | Retry, Use Cached |
| Generation | Couldn't Generate | Report generation encountered an issue | Try Again, Modify Topic |

### 17.5 Offline State

```
┌──────────────────────────────────────────┐
│ ☁️ You're Offline                         │  Subtle banner
│ Showing cached content from 2 hours ago  │
└──────────────────────────────────────────┘
```

- Banner appears at top of content, pushes content down slightly
- Non-intrusive: muted styling, can be dismissed
- Cached content displays normally with subtle "cached" badge
- Features requiring connectivity show clear messaging with queued action

---

## 18. Dark Mode & Appearance

### 18.1 Appearance Strategy

Hermes supports both light and dark mode, adapting automatically to the system setting:

- **Light mode:** Clean, professional — white backgrounds with subtle shadows
- **Dark mode:** Sophisticated, restful — dark surfaces with luminous text

All colors use semantic tokens that automatically adapt. No hardcoded color values.

### 18.2 Dark Mode Specific Adjustments

| Element | Light Mode | Dark Mode |
|---------|-----------|-----------|
| Card background | White (#FFFFFF) | Elevated surface (#1C1C1E) |
| Card shadow | Subtle drop shadow | No shadow (relies on surface elevation) |
| AI enrichment bg | Warm cream (#F5F0E8) | Warm dark (#2C2820) |
| Source badge bg | Light blue (#E8F0F5) | Dark blue (#1E2830) |
| Accent color | #C87D3A | #D4944E (lighter for contrast) |
| Separator | System separator | System separator (auto-adapts) |

### 18.3 Material Usage

For elements requiring transparency (tab bar, navigation bar, overlays):
- Use `.ultraThinMaterial` for subtle blur
- Use `.regularMaterial` for prominent overlays
- Materials automatically adapt to light/dark mode

---

## 19. Accessibility Design

### 19.1 Accessibility Commitment

Hermes meets WCAG 2.1 Level AA compliance. Accessibility is not an afterthought — it is integral to the design system.

### 19.2 VoiceOver Support

Every interactive element has:
- Meaningful `accessibilityLabel` (describes the element)
- Appropriate `accessibilityHint` (describes the action)
- Correct `accessibilityTraits` (button, header, link, etc.)
- Logical reading order matching visual hierarchy

**Content Card VoiceOver:**
```swift
.accessibilityElement(children: .combine)
.accessibilityLabel("\(source.name) article: \(headline). \(timeAgo). \(readingTime) read.")
.accessibilityHint("Tap to expand for full intelligence analysis")
.accessibilityAddTraits(.isButton)
```

**Market Data VoiceOver:**
```swift
.accessibilityLabel("\(company) stock price \(price), \(direction) \(change) percent")
.accessibilityHint("Tap for detailed company profile and analysis")
```

### 19.3 Dynamic Type

All text scales with Dynamic Type preferences:

| Type Category | Minimum | Default | Maximum |
|--------------|---------|---------|---------|
| Headline | 20pt | 22pt | 34pt |
| Body | 14pt | 17pt | 28pt |
| Caption | 11pt | 13pt | 21pt |
| Data | 14pt | 17pt | 28pt |

Layouts adapt to accommodate larger text:
- Cards grow taller, never truncate
- Horizontal layouts switch to vertical when needed
- Navigation labels always visible

### 19.4 Color Contrast

All text meets WCAG AA contrast ratios:

| Element | Light Mode Ratio | Dark Mode Ratio | Minimum |
|---------|-----------------|-----------------|---------|
| Primary text | 15.4:1 | 14.2:1 | 4.5:1 |
| Secondary text | 7.0:1 | 7.5:1 | 4.5:1 |
| Market green | 4.6:1 | 5.1:1 | 4.5:1 |
| Market red | 5.2:1 | 4.8:1 | 4.5:1 |
| Accent on white | 4.5:1 | — | 3.0:1 (UI) |

### 19.5 Reduce Motion

All animations have Reduce Motion alternatives (see Section 15.4). Core functionality never depends on animation to communicate state.

### 19.6 Keyboard Navigation

Full keyboard navigation support for external keyboards:
- Tab to move between interactive elements
- Enter/Space to activate
- Escape to dismiss overlays
- Arrow keys for list navigation
- Keyboard shortcuts for common actions

---

## 20. Responsive Layout & Device Adaptation

### 20.1 iPhone Layout

The primary design target. All specifications in this document default to iPhone layout.

- Standard iPhone (e.g., iPhone 15): 393pt width
- iPhone Pro Max (e.g., iPhone 15 Pro Max): 430pt width
- iPhone SE: 375pt width (minimum supported width)

### 20.2 iPad Adaptation

On iPad, Hermes adapts its layout:

**Split View Potential:**
- Sidebar navigation replaces tab bar
- Master-detail layout for content lists → content detail
- Two-column layout for wider screens

**Content Adaptation:**
- Cards may use 2-column grid on iPad
- Market data cells may show additional metrics
- Report generation uses full-width layout
- Trends view uses 3-column masonry

### 20.3 Orientation

- **Portrait:** Primary orientation for all views
- **Landscape:** Supported — content reflows for wider, shorter display
- Charts and graphs benefit from landscape view (Markets)

---

## 21. Iconography & Visual Assets

### 21.1 Icon Strategy

**SF Symbols exclusively.** No custom icon assets for UI elements. SF Symbols provide:
- Automatic weight matching with text
- Dynamic Type scaling
- Accessibility support
- Platform consistency
- Dark/light mode adaptation

### 21.2 Icon Usage Table

| Context | Symbol | Variant | Size |
|---------|--------|---------|------|
| Home tab | `house` / `house.fill` | Standard/Selected | Tab bar |
| News tab | `newspaper` / `newspaper.fill` | Standard/Selected | Tab bar |
| Reports tab | `doc.text` / `doc.text.fill` | Standard/Selected | Tab bar |
| Markets tab | `chart.line.uptrend.xyaxis` | Always filled | Tab bar |
| Trends tab | `sparkles` | Always filled | Tab bar |
| Save/Bookmark | `bookmark` / `bookmark.fill` | Standard/Saved | 20pt |
| Share | `square.and.arrow.up` | Standard | 20pt |
| Settings | `gearshape` | Standard | 22pt |
| Search | `magnifyingglass` | Standard | 20pt |
| Expand | `chevron.down` | Standard | 16pt |
| Collapse | `chevron.up` | Standard | 16pt |
| External link | `arrow.up.right` | Standard | 14pt |
| AI indicator | `sparkle` | Standard | 14pt |
| Clock/Time | `clock` | Standard | 14pt |
| Market up | `arrow.up.right` | Colored green | 14pt |
| Market down | `arrow.down.right` | Colored red | 14pt |
| Voice play | `play.fill` | Accent | 20pt |
| Voice pause | `pause.fill` | Accent | 20pt |
| Refresh | `arrow.clockwise` | Standard | 20pt |
| Error | `exclamationmark.triangle` | Standard | 24pt |
| Info | `info.circle` | Standard | 16pt |
| Close | `xmark` | Standard | 16pt |

### 21.3 App Icon

The Hermes app icon should embody:
- The Hermes identity: messenger, translator, intelligence
- Premium quality: Hermès-level craft
- iOS conventions: rounded square, no text
- Recognition at all sizes (home screen, Spotlight, notifications)

**Design direction:** A stylized wing motif (referencing Hermes' winged sandals) rendered in warm amber tones on a sophisticated dark surface. Minimal, recognizable, premium.

---

## Appendix A: Design Constants (Swift)

```swift
// HERMES DESIGN SYSTEM — Single Source of Truth
// Reference this file for all design values. No magic numbers in views.

enum HermesDesign {

    // MARK: - Spacing (4pt grid)

    enum Spacing {
        static let xxs: CGFloat = 2
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        static let xxxl: CGFloat = 32
        static let huge: CGFloat = 48

        static let contentMargin: CGFloat = 16
        static let cardPadding: CGFloat = 16
        static let sectionSpacing: CGFloat = 24
        static let cardGap: CGFloat = 12
    }

    // MARK: - Corner Radius

    enum Radius {
        static let small: CGFloat = 6
        static let standard: CGFloat = 12
        static let large: CGFloat = 16
        static let pill: CGFloat = 999  // Full pill shape
    }

    // MARK: - Elevation (Shadows)

    enum Elevation {
        static let card = Shadow(color: .black.opacity(0.06), radius: 8, y: 2)
        static let cardHover = Shadow(color: .black.opacity(0.10), radius: 12, y: 4)
        static let overlay = Shadow(color: .black.opacity(0.15), radius: 20, y: 8)
        static let none = Shadow(color: .clear, radius: 0, y: 0)

        struct Shadow {
            let color: Color
            let radius: CGFloat
            let y: CGFloat
        }
    }

    // MARK: - Animation

    enum Motion {
        static let quick: Double = 0.15
        static let standard: Double = 0.25
        static let emphasized: Double = 0.35
        static let entrance: Double = 0.40
        static let exit: Double = 0.20

        static let springDamping: Double = 0.85
        static let springStiffness: Double = 300
        static let springResponse: Double = 0.35

        static let staggerInterval: Double = 0.05
    }

    // MARK: - Content

    enum Content {
        static let maxCardTitleLines: Int = 3
        static let maxTeaserLines: Int = 2
        static let cardImageAspectRatio: CGFloat = 16 / 9
        static let compactCardImageSize: CGFloat = 60
    }

    // MARK: - Market Data

    enum Market {
        static let priceDecimalPlaces: Int = 2
        static let percentDecimalPlaces: Int = 2
        static let volumeAbbreviation: Bool = true  // 34.2M instead of 34,200,000
    }
}
```

---

## Appendix B: Screen Inventory

### B.1 Complete Screen List

| # | Screen | Phase | View | Navigation |
|---|--------|-------|------|-----------|
| 1 | Onboarding: Welcome | V1-Core | Modal | Auto-advance |
| 2 | Onboarding: Your World | V1-Core | Modal | Next/Skip |
| 3 | Onboarding: Refine | V1-Core | Modal | Next/Skip |
| 4 | Onboarding: Your Horizons | V1-Core | Modal | Next/Skip |
| 5 | Onboarding: API Key | V1-Core | Modal | Next |
| 6 | Onboarding: Confirmation | V1-Core | Modal | Launch |
| 7 | Home: Main | V1-Core | Tab | Scroll |
| 8 | Home: Briefing Expanded | V1-Core | Tab (inline) | Collapse |
| 9 | News: Feed (News category) | V1-Core | Tab | Scroll |
| 10 | News: Feed (Op-Eds category) | V1-Core | Tab | Segment |
| 11 | News: Feed (Scholarly category) | V1-Core | Tab | Segment |
| 12 | News: Content Expanded | V1-Core | Tab (inline) | Collapse |
| 13 | News: Learn More Card | V1-Complete | Overlay | Dismiss |
| 14 | Reports: Main | V1-Core | Tab | — |
| 15 | Reports: Scope Preview | V1-Core | Modal | Generate/Modify |
| 16 | Reports: Generating | V1-Core | Push | Cancel |
| 17 | Reports: Completed | V1-Core | Push | Actions |
| 18 | Reports: History | V1-Core | Push | Select |
| 19 | Markets: Main (Markets tab) | V1-Core | Tab | Scroll |
| 20 | Markets: Main (M&A tab) | V1-Core | Tab | Segment |
| 21 | Markets: Company Profile | V1-Core | Push | Back |
| 22 | Markets: Deal Detail | V1-Core | Push | Back |
| 23 | Trends: Feed | V1-Core | Tab | Scroll |
| 24 | Trends: Content Detail | V1-Core | Push | Back |
| 25 | Trends: Video Playback | V1-Complete | Full/Inline | Close |
| 26 | Settings: Main | V1-Core | Push/Modal | Back |
| 27 | Settings: Profile | V1-Core | Push | Back |
| 28 | Settings: Notifications | V1-Complete | Push | Back |
| 29 | Settings: API Configuration | V1-Core | Push | Back |
| 30 | Settings: Data & Privacy | V1-Core | Push | Back |
| 31 | Collections: List | V1-Complete | Push | Back |
| 32 | Collections: Detail | V1-Complete | Push | Back |
| 33 | Search: Results | V1-Core | Modal/Push | Close |
| 34 | Voice Briefing: Player | V1-Complete | Overlay | Close |

**Total: 34 screens** (26 V1-Core, 8 V1-Complete)

---

## Appendix C: Animation Specifications

### C.1 Detailed Animation Table

| Animation | Trigger | Duration | Curve | Properties | Reduce Motion |
|-----------|---------|----------|-------|------------|---------------|
| Card tap highlight | User tap down | 0.1s | easeOut | border color → accent | Instant |
| Card expansion | User tap | 0.25s | spring(0.85, 300) | height, content offset | Cross-dissolve 0.2s |
| Card collapse | User tap collapse | 0.2s | spring(0.9, 350) | height, content offset | Cross-dissolve 0.15s |
| Enrichment fade-in | Card expanded | 0.2s (0.1s delay) | easeOut | opacity 0→1 | Instant |
| Intelligence loop entrance | Learn More tap | 0.35s | spring(0.85, 300) | scale 0→1, opacity | Opacity 0→1, 0.15s |
| Intelligence loop dismiss | User dismiss | 0.2s | easeIn | scale 1→0.95, opacity | Opacity 1→0, 0.1s |
| Tab switch | User tab tap | 0.15s | easeInOut | cross-dissolve | Instant |
| Pull-to-refresh | User pull | System | System | System behavior | System |
| Skeleton shimmer | Loading state | 2.0s (loop) | easeInOut | gradient position | Static placeholder |
| Morning briefing pulse | First appearance | 1.5s (3x) | easeInOut | border opacity | No pulse |
| Depth toggle | User toggle | 0.2s | easeInOut | segment fill | Instant |
| Market direction | Data update | 0.3s | easeOut | color + value | Color only, instant |
| Error shake | Validation fail | 0.4s | spring | x-offset ±8pt | No shake |
| Onboarding card stagger | Screen enter | 0.05s per card | spring(0.8) | scale 0.95→1, opacity | Simultaneous appear |

---

*This document defines every visual surface, interaction pattern, and design decision in Hermes. Implementation guided by these specifications will produce an application worthy of the executives it serves — an experience that feels inevitable, as if no other design could have been correct.*

*Document Version: 1.0*
*Date: February 2026*
*Status: Draft — Derived from Foundation Vision v1.0*
