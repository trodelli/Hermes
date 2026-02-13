//
//  OnThisDaySection.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - On This Day Entry

/// A single historical tech event for the "On This Day" feature.
struct OnThisDayEntry: Identifiable {
    let id = UUID()
    let year: Int
    let headline: String
    let detail: String
    let icon: String

    /// Years elapsed since this event.
    var yearsAgo: String {
        let current = Calendar.current.component(.year, from: .now)
        let diff = current - year
        return "\(diff) years ago"
    }
}

// MARK: - On This Day Section

/// "On This Day in Tech" — a curated historical moment card
/// that appears on the Home screen to add context and delight.
///
/// Displays a single featured historical event that occurred on
/// today's date, creating a sense of intellectual continuity and
/// giving the executive a compelling conversation starter.
///
/// ## Design Intent
///
/// This section serves as a "moment of delight" — a polished,
/// premium-feeling element that distinguishes Hermes from a
/// purely functional news reader. It communicates:
/// - We curate, we don't just aggregate
/// - Context matters as much as currency
///
/// - SeeAlso: UI/UX Design Document §9 — Home View polish elements
struct OnThisDaySection: View {

    // MARK: - Properties

    let entry: OnThisDayEntry

    @State private var isAppearing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            SectionHeader(
                title: "On This Day",
                subtitle: "In tech history"
            )

            HStack(alignment: .top, spacing: HermesDesign.Spacing.md) {
                // Year badge
                VStack(spacing: HermesDesign.Spacing.xxs) {
                    Image(systemName: entry.icon)
                        .font(.title3)
                        .foregroundStyle(Color.hermesAccent)

                    Text(String(entry.year))
                        .font(.hermesCaption)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.hermesAccent)
                }
                .frame(width: 56)

                // Content
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    Text(entry.headline)
                        .font(.hermesBodySmall)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)

                    Text(entry.detail)
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)

                    Text(entry.yearsAgo)
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(HermesDesign.Spacing.cardPadding)
            .background(
                LinearGradient(
                    colors: [
                        Color.hermesAccent.opacity(0.06),
                        Color(.secondarySystemGroupedBackground)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(
                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous)
            )
            .hermesShadow(HermesDesign.Elevation.card)
            .opacity(isAppearing ? 1 : 0)
            .offset(y: reduceMotion ? 0 : (isAppearing ? 0 : 8))
            .animation(
                reduceMotion ? .none : .easeOut(duration: HermesDesign.Motion.entrance).delay(0.2),
                value: isAppearing
            )
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            .hermesAccessibleCard(
                AccessibilityID.Home.onThisDaySection,
                label: "On this day in \(entry.year): \(entry.headline). \(entry.yearsAgo)"
            )
        }
        .onAppear { isAppearing = true }
    }
}

// MARK: - On This Day Provider

/// Generates the "On This Day" entry for the current date.
///
/// Uses a curated list of notable tech history milestones.
/// Returns nil if no event matches today's date.
enum OnThisDayProvider {

    /// Returns a curated entry for today's month/day, if one exists.
    static func todayEntry() -> OnThisDayEntry? {
        let calendar = Calendar.current
        let today = Date.now
        let month = calendar.component(.month, from: today)
        let day = calendar.component(.day, from: today)

        return curatedEvents.first { $0.month == month && $0.day == day }?.toEntry()
    }

    /// Deterministic fallback: returns an entry for demo/preview purposes.
    static func fallbackEntry() -> OnThisDayEntry {
        let calendar = Calendar.current
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: .now) ?? 1
        let event = curatedEvents[dayOfYear % curatedEvents.count]
        return event.toEntry()
    }

    // MARK: - Curated Events

    private struct CuratedEvent {
        let month: Int
        let day: Int
        let year: Int
        let headline: String
        let detail: String
        let icon: String

        func toEntry() -> OnThisDayEntry {
            OnThisDayEntry(year: year, headline: headline, detail: detail, icon: icon)
        }
    }

    private static let curatedEvents: [CuratedEvent] = [
        CuratedEvent(month: 1, day: 3, year: 1977, headline: "Apple Computer Incorporated",
                     detail: "Steve Jobs, Steve Wozniak, and Ronald Wayne founded Apple Computer. The company would go on to transform personal computing, music, mobile phones, and tablets.",
                     icon: "laptopcomputer"),
        CuratedEvent(month: 1, day: 9, year: 2007, headline: "iPhone Unveiled",
                     detail: "Steve Jobs introduced the original iPhone at Macworld, calling it 'a revolutionary product that changes everything.' The smartphone era began.",
                     icon: "iphone"),
        CuratedEvent(month: 1, day: 24, year: 1984, headline: "Macintosh Launched",
                     detail: "Apple's Macintosh went on sale, bringing the graphical user interface to mainstream consumers for the first time.",
                     icon: "desktopcomputer"),
        CuratedEvent(month: 2, day: 4, year: 2004, headline: "Facebook Founded",
                     detail: "Mark Zuckerberg launched 'TheFacebook' from his Harvard dorm room. Social media would fundamentally reshape communication, media, and markets.",
                     icon: "person.2.fill"),
        CuratedEvent(month: 2, day: 9, year: 1996, headline: "Java 1.0 Released",
                     detail: "Sun Microsystems released Java 1.0 with the promise of 'write once, run anywhere,' transforming enterprise software development.",
                     icon: "cup.and.saucer.fill"),
        CuratedEvent(month: 2, day: 14, year: 2005, headline: "YouTube Founded",
                     detail: "Chad Hurley, Steve Chen, and Jawed Karim founded YouTube. It would become the world's largest video platform and reshape media consumption.",
                     icon: "play.rectangle.fill"),
        CuratedEvent(month: 3, day: 6, year: 2006, headline: "Twitter Founded",
                     detail: "Jack Dorsey sent the first tweet. The micro-blogging platform would become a critical channel for breaking news and market-moving information.",
                     icon: "bubble.left.fill"),
        CuratedEvent(month: 3, day: 10, year: 2000, headline: "Dot-Com Peak",
                     detail: "The NASDAQ Composite Index peaked at 5,048.62, marking the height of the dot-com bubble. The subsequent crash wiped out $5 trillion in market value.",
                     icon: "chart.line.downtrend.xyaxis"),
        CuratedEvent(month: 4, day: 1, year: 1976, headline: "Apple Computer Founded",
                     detail: "Steve Jobs and Steve Wozniak co-founded Apple Computer in the Jobs family garage with the Apple I, launching the personal computer revolution.",
                     icon: "cpu"),
        CuratedEvent(month: 4, day: 3, year: 2010, headline: "iPad Released",
                     detail: "Apple released the original iPad, creating the modern tablet category. It would transform how executives consume content and review documents.",
                     icon: "ipad"),
        CuratedEvent(month: 5, day: 14, year: 1998, headline: "Last Seinfeld, First Google",
                     detail: "The Seinfeld finale aired to 76M viewers. Meanwhile, Google was quietly incorporated as a research project that would redefine information access.",
                     icon: "magnifyingglass"),
        CuratedEvent(month: 5, day: 19, year: 2022, headline: "Broadcom-VMware Announced",
                     detail: "Broadcom announced its $61B acquisition of VMware, one of the largest tech M&A deals in history, reshaping the enterprise cloud landscape.",
                     icon: "cloud.fill"),
        CuratedEvent(month: 6, day: 5, year: 2023, headline: "Apple Vision Pro Revealed",
                     detail: "Apple unveiled Vision Pro at WWDC, introducing spatial computing as a new platform category — their first major new product line since Apple Watch.",
                     icon: "visionpro"),
        CuratedEvent(month: 6, day: 29, year: 2007, headline: "iPhone Goes on Sale",
                     detail: "The original iPhone went on sale at Apple Stores. People camped out for days. Apple sold 270,000 units in the first 30 hours.",
                     icon: "iphone.gen1"),
        CuratedEvent(month: 7, day: 29, year: 1958, headline: "NASA Established",
                     detail: "President Eisenhower signed the National Aeronautics and Space Act, creating NASA. The space race would drive decades of technological innovation.",
                     icon: "globe.americas.fill"),
        CuratedEvent(month: 8, day: 6, year: 1991, headline: "World Wide Web Goes Public",
                     detail: "Tim Berners-Lee published the first web page, making the World Wide Web available to the public and beginning the internet revolution.",
                     icon: "network"),
        CuratedEvent(month: 8, day: 24, year: 1995, headline: "Windows 95 Released",
                     detail: "Microsoft launched Windows 95 with the Start menu, taskbar, and Internet Explorer. It sold 7 million copies in the first five weeks.",
                     icon: "window.casement"),
        CuratedEvent(month: 9, day: 4, year: 1998, headline: "Google Founded",
                     detail: "Larry Page and Sergey Brin officially founded Google Inc. in a Menlo Park garage. Two decades later, it processes 8.5 billion searches daily.",
                     icon: "magnifyingglass"),
        CuratedEvent(month: 9, day: 12, year: 2018, headline: "iPhone XR/XS Unveiled",
                     detail: "Apple completed its transition to all-screen iPhones, removing the home button across the entire lineup.",
                     icon: "iphone"),
        CuratedEvent(month: 10, day: 23, year: 2001, headline: "iPod Introduced",
                     detail: "Steve Jobs unveiled the iPod: '1,000 songs in your pocket.' It transformed the music industry and set the stage for iPhone.",
                     icon: "ipod"),
        CuratedEvent(month: 10, day: 27, year: 2016, headline: "AT&T-Time Warner Announced",
                     detail: "AT&T announced its $85.4B acquisition of Time Warner, foreshadowing the convergence of telecom and content that reshaped the media landscape.",
                     icon: "play.tv.fill"),
        CuratedEvent(month: 11, day: 10, year: 1983, headline: "Windows 1.0 Announced",
                     detail: "Microsoft announced Windows 1.0, its first graphical operating system. It wouldn't ship for two years, but it signaled the GUI revolution.",
                     icon: "window.casement"),
        CuratedEvent(month: 11, day: 30, year: 2022, headline: "ChatGPT Released",
                     detail: "OpenAI launched ChatGPT, reaching 100M users in two months — the fastest-growing consumer application in history, igniting the generative AI revolution.",
                     icon: "brain"),
        CuratedEvent(month: 12, day: 15, year: 2000, headline: "Wikipedia Founded",
                     detail: "Jimmy Wales and Larry Sanger launched Wikipedia. The collaborative encyclopedia would become the internet's most-visited reference source.",
                     icon: "book.fill"),
        CuratedEvent(month: 12, day: 25, year: 1990, headline: "First Web Browser",
                     detail: "Tim Berners-Lee created WorldWideWeb, the first web browser, on a NeXT computer at CERN. It could also edit web pages — truly read-write from day one.",
                     icon: "safari")
    ]
}

// MARK: - Previews

#Preview {
    ScrollView {
        OnThisDaySection(entry: OnThisDayProvider.fallbackEntry())
    }
}
