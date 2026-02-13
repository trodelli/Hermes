//
//  DesignConstants.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI
import UIKit

// MARK: - Hermes Design System

/// Single source of truth for all design tokens in Hermes.
///
/// Every spacing value, color reference, font size, corner radius,
/// animation timing, and content parameter is defined here.
/// **No magic numbers in views** — reference `HermesDesign` exclusively.
///
/// Based on the 4-point grid system specified in the UI/UX Design Document.
enum HermesDesign {

    // MARK: - Spacing (4pt Grid)

    /// All spacing values are multiples of the 4pt base grid.
    enum Spacing {
        /// 2pt — Tight internal spacing
        static let xxs: CGFloat = 2
        /// 4pt — Compact element spacing
        static let xs: CGFloat = 4
        /// 8pt — Between closely related elements
        static let sm: CGFloat = 8
        /// 12pt — Standard padding, gutter
        static let md: CGFloat = 12
        /// 16pt — Content margins, card padding
        static let lg: CGFloat = 16
        /// 20pt — Between sections
        static let xl: CGFloat = 20
        /// 24pt — Major section boundaries
        static let xxl: CGFloat = 24
        /// 32pt — View header spacing
        static let xxxl: CGFloat = 32
        /// 48pt — Dramatic spacing (onboarding)
        static let huge: CGFloat = 48

        /// 16pt — Standard content margin from screen edges
        static let contentMargin: CGFloat = 16
        /// 16pt — Internal padding within cards
        static let cardPadding: CGFloat = 16
        /// 24pt — Vertical spacing between sections
        static let sectionSpacing: CGFloat = 24
        /// 12pt — Gap between adjacent cards
        static let cardGap: CGFloat = 12
    }

    // MARK: - Corner Radius

    enum Radius {
        /// 6pt — Small elements (chips, badges)
        static let small: CGFloat = 6
        /// 12pt — Standard cards, containers
        static let standard: CGFloat = 12
        /// 16pt — Large cards, prominent containers
        static let large: CGFloat = 16
        /// Full pill shape
        static let pill: CGFloat = 999
    }

    // MARK: - Elevation (Shadows)

    enum Elevation {
        /// Standard card shadow — subtle depth
        static let card = Shadow(color: .black.opacity(0.06), radius: 8, y: 2)
        /// Hover/pressed card shadow — emphasized depth
        static let cardHover = Shadow(color: .black.opacity(0.10), radius: 12, y: 4)
        /// Overlay shadow — floating elements
        static let overlay = Shadow(color: .black.opacity(0.15), radius: 20, y: 8)
        /// No shadow
        static let none = Shadow(color: .clear, radius: 0, y: 0)

        struct Shadow: Sendable {
            let color: Color
            let radius: CGFloat
            let y: CGFloat
        }
    }

    // MARK: - Animation Timing

    /// Motion timing constants per the Animation Specifications (Appendix C).
    enum Motion {
        /// 0.15s — Quick feedback (tap highlights, toggles)
        static let quick: Double = 0.15
        /// 0.25s — Standard transitions
        static let standard: Double = 0.25
        /// 0.35s — Emphasized animations (card expansion)
        static let emphasized: Double = 0.35
        /// 0.40s — Entrance animations
        static let entrance: Double = 0.40
        /// 0.20s — Exit animations
        static let exit: Double = 0.20

        /// Spring damping factor
        static let springDamping: Double = 0.85
        /// Spring stiffness
        static let springStiffness: Double = 300
        /// Spring response time
        static let springResponse: Double = 0.35

        /// Stagger interval for sequential item animations
        static let staggerInterval: Double = 0.05

        /// Standard spring animation for card interactions
        static var spring: Animation {
            .spring(response: springResponse, dampingFraction: springDamping)
        }

        /// Quick spring for fast feedback
        static var quickSpring: Animation {
            .spring(response: 0.2, dampingFraction: 0.9)
        }
    }

    // MARK: - Source Colors

    enum SourceColors {
        static let map: [String: Color] = [
            "techcrunch": Color(red: 0.0, green: 0.82, blue: 0.33),
            "bloomberg": Color(red: 0.0, green: 0.0, blue: 0.0),
            "reuters": Color(red: 1.0, green: 0.52, blue: 0.0),
            "ars technica": Color(red: 1.0, green: 0.27, blue: 0.0),
            "the verge": Color(red: 0.47, green: 0.0, blue: 1.0),
            "wired": Color(red: 0.2, green: 0.2, blue: 0.2),
            "mit technology review": Color(red: 0.89, green: 0.0, blue: 0.18),
            "venturebeat": Color(red: 0.0, green: 0.44, blue: 0.75),
            "arxiv": Color(red: 0.7, green: 0.13, blue: 0.13),
            "project syndicate": Color(red: 0.0, green: 0.34, blue: 0.61),
            "brookings institution": Color(red: 0.0, green: 0.26, blue: 0.53),
            "stratechery": Color(red: 0.33, green: 0.55, blue: 0.84),
            "simon willison": Color(red: 0.4, green: 0.6, blue: 0.2),
            "bbc": Color(red: 0.73, green: 0.0, blue: 0.0),
        ]

        static func color(for source: String, tier: SourceTier) -> Color {
            if let color = map[source.lowercased()] {
                return color
            }
            return tierFallback(tier)
        }

        private static func tierFallback(_ tier: SourceTier) -> Color {
            switch tier {
            case .premium: return .hermesTier1
            case .established: return .hermesTier2
            case .emerging: return .hermesTier3
            case .social: return .hermesTier4
            }
        }
    }

    // MARK: - Content Constraints

    enum Content {
        /// Maximum lines for card headline text
        static let maxCardTitleLines: Int = 3
        /// Maximum lines for teaser text
        static let maxTeaserLines: Int = 2
        /// Aspect ratio for card hero images
        static let cardImageAspectRatio: CGFloat = 16 / 9
        /// Size for compact card thumbnail images
        static let compactCardImageSize: CGFloat = 60
    }

    // MARK: - Trend Card Sizing

    enum TrendCard {
        /// Large card hero image height
        static let largeImageHeight: CGFloat = 200
        /// Half card minimum height
        static let halfMinHeight: CGFloat = 220
        /// Banner card height
        static let bannerHeight: CGFloat = 88
        /// Banner card thumbnail size
        static let bannerThumbnailSize: CGFloat = 60
    }

    // MARK: - Featured Article Sizing

    enum FeaturedArticle {
        /// Hero thumbnail height for the Home view's featured article
        static let thumbnailHeight: CGFloat = 200
        /// Top corner radius for the thumbnail (matches card's large radius)
        static let thumbnailCornerRadius: CGFloat = Radius.large
    }

    // MARK: - Market Data Formatting

    enum Market {
        /// Decimal places for price display
        static let priceDecimalPlaces: Int = 2
        /// Decimal places for percentage display
        static let percentDecimalPlaces: Int = 2
        /// Whether to abbreviate volume (34.2M vs 34,200,000)
        static let volumeAbbreviation: Bool = true
    }

    // MARK: - Haptic Feedback

    enum Haptic {
        /// Light haptic for subtle confirmations
        static func light() {
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.impactOccurred()
        }
        /// Medium haptic for standard interactions
        static func medium() {
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
        }
        /// Success notification feedback
        static func success() {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        }
        /// Selection change feedback
        static func selection() {
            let generator = UISelectionFeedbackGenerator()
            generator.selectionChanged()
        }

        /// Error notification feedback
        static func error() {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.error)
        }

        /// Warning notification feedback — recoverable issues
        static func warning() {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.warning)
        }

        /// Heavy haptic for significant state changes (e.g. long-press actions)
        static func heavy() {
            let generator = UIImpactFeedbackGenerator(style: .heavy)
            generator.impactOccurred()
        }

        /// The signature "Hermes tap" — a double light impact
        /// that signals the intelligence loop is activating.
        ///
        /// This distinctive haptic pattern becomes associated with
        /// "Hermes is generating an explanation."
        ///
        /// - SeeAlso: UI/UX Design Document §16.2
        static func hermesTap() {
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.prepare()
            generator.impactOccurred()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                generator.impactOccurred(intensity: 0.6)
            }
        }
    }
}

// MARK: - Typography Extensions

extension Font {
    /// 34pt Bold — View titles (Home, News, etc.)
    static let hermesDisplayLarge = Font.system(.largeTitle, design: .default, weight: .bold)
    /// 28pt Bold — Section headers
    static let hermesDisplayMedium = Font.system(.title, design: .default, weight: .bold)
    /// 22pt Semibold — Card titles, report titles
    static let hermesHeadline = Font.system(.title2, design: .default, weight: .semibold)
    /// 20pt Semibold — Sub-section headers
    static let hermesSubheadline = Font.system(.title3, design: .default, weight: .semibold)
    /// 17pt Regular — Primary body text, summaries
    static let hermesBody = Font.system(.body, design: .default)
    /// 16pt Regular — Secondary body text
    static let hermesBodyStandard = Font.system(.callout, design: .default)
    /// 15pt Regular — Supporting text
    static let hermesBodySmall = Font.system(.subheadline, design: .default)
    /// 13pt Regular — Metadata, timestamps
    static let hermesCaption = Font.system(.footnote, design: .default)
    /// 12pt Regular — Source badges, tags
    static let hermesCaptionSmall = Font.system(.caption, design: .default)
    /// 17pt Medium Monospaced — Financial data, numbers
    static let hermesData = Font.system(.body, design: .monospaced, weight: .medium)
    /// 16pt Medium Monospaced — Compact financial data
    static let hermesDataSmall = Font.system(.callout, design: .monospaced, weight: .medium)
}

// MARK: - Hermes Colors

extension Color {
    /// Hermes brand accent — warm amber
    static let hermesAccent = Color("HermesAmber")

    // Note: hermesAIEnrichment, hermesSourceProvenance, hermesMarketGreen,
    // hermesMarketRed are auto-synthesized by Swift 6 from the asset catalog.

    /// Source tier indicator colors
    static let hermesTier1 = Color("HermesTier1Gold")
    static let hermesTier2 = Color("HermesTier2Silver")
    static let hermesTier3 = Color("HermesTier3Bronze")
    static let hermesTier4 = Color("HermesTier4Blue")
}

// MARK: - Shadow View Modifier

extension View {
    /// Applies a `HermesDesign.Elevation.Shadow` to the view.
    func hermesShadow(_ shadow: HermesDesign.Elevation.Shadow) -> some View {
        self.shadow(color: shadow.color, radius: shadow.radius, x: 0, y: shadow.y)
    }
}
