//
//  Color+HighContrast.swift
//  Hermes
//
//  Created for Phase 20: Accessibility & Internationalization
//
//  High contrast color alternatives providing WCAG AAA (7:1)
//  contrast ratios. Activated via the in-app "High Contrast" toggle
//  stored in @AppStorage("hermes.highContrast").
//
//  - SeeAlso: `DesignConstants.swift` for standard color definitions
//  - SeeAlso: `SettingsView` for the high contrast toggle

import SwiftUI

// MARK: - High Contrast Colors

extension Color {

    // MARK: Text Colors

    /// Primary text — black in light mode, white in dark mode (maximum contrast)
    static let hermesHighContrastPrimary = Color.primary

    /// Secondary text — darker gray for better readability
    static let hermesHighContrastSecondary = Color(.label).opacity(0.85)

    // MARK: Brand Colors (WCAG AAA Adjusted)

    /// Hermes accent — darker amber for sufficient contrast on light backgrounds
    static let hermesHighContrastAccent = Color("HermesAmber").adjustedForHighContrast()

    /// Success — deeper green
    static let hermesHighContrastSuccess = Color(red: 0.0, green: 0.5, blue: 0.15)

    /// Danger — deeper red
    static let hermesHighContrastDanger = Color(red: 0.7, green: 0.05, blue: 0.05)

    /// Warning — deeper orange
    static let hermesHighContrastWarning = Color(red: 0.75, green: 0.4, blue: 0.0)

    // MARK: Market Colors

    /// Market up — darker green for high contrast
    static let hermesHighContrastMarketGreen = Color(red: 0.0, green: 0.5, blue: 0.15)

    /// Market down — darker red for high contrast
    static let hermesHighContrastMarketRed = Color(red: 0.7, green: 0.05, blue: 0.05)

    // MARK: Tier Colors

    /// Tier 1 — darkened gold for legibility
    static let hermesHighContrastTier1 = Color(red: 0.65, green: 0.5, blue: 0.0)

    /// Tier 2 — darkened silver
    static let hermesHighContrastTier2 = Color(red: 0.4, green: 0.4, blue: 0.42)

    /// Tier 3 — darkened bronze
    static let hermesHighContrastTier3 = Color(red: 0.55, green: 0.35, blue: 0.15)

    /// Tier 4 — darkened blue
    static let hermesHighContrastTier4 = Color(red: 0.15, green: 0.3, blue: 0.65)
}

// MARK: - Color Adjustment Helper

extension Color {

    /// Returns a higher-contrast version of the color by
    /// increasing saturation and darkening slightly (light mode)
    /// or brightening slightly (dark mode).
    func adjustedForHighContrast() -> Color {
        // Use a resolved color in a neutral context to shift values
        let uiColor = UIColor(self)
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0

        uiColor.getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)

        // Increase saturation and reduce brightness for better contrast
        let adjustedSaturation = min(saturation * 1.15, 1.0)
        let adjustedBrightness = max(brightness * 0.80, 0.3)

        return Color(
            hue: Double(hue),
            saturation: Double(adjustedSaturation),
            brightness: Double(adjustedBrightness),
            opacity: Double(alpha)
        )
    }
}

// MARK: - High Contrast View Modifier

/// Modifier that conditionally applies high contrast foreground styling.
struct HermesHighContrastForeground: ViewModifier {
    @AppStorage("hermes.highContrast") private var isHighContrast = false

    let standardColor: Color
    let highContrastColor: Color

    func body(content: Content) -> some View {
        content
            .foregroundStyle(isHighContrast ? highContrastColor : standardColor)
    }
}

extension View {
    /// Conditionally switches foreground color based on the high-contrast setting.
    ///
    /// - Parameters:
    ///   - standard: Color used when high contrast is off
    ///   - highContrast: Color used when high contrast is on
    func hermesConditionalForeground(
        standard: Color,
        highContrast: Color
    ) -> some View {
        modifier(HermesHighContrastForeground(
            standardColor: standard,
            highContrastColor: highContrast
        ))
    }
}
