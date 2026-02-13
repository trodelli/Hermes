//
//  AppearanceMode.swift
//  Hermes
//
//  Created for Phase 15: Settings & Appearance.
//
//  User-selectable appearance override stored in UserDefaults
//  via @AppStorage. The system option defers to iOS settings;
//  light and dark force the respective color scheme.

import SwiftUI

// MARK: - Appearance Mode

/// User's preferred color scheme override.
///
/// Persisted via `@AppStorage("hermes.appearance")` and applied
/// at the app root level via `.preferredColorScheme()`.
enum AppearanceMode: String, CaseIterable, Sendable {

    /// Follow the device's system appearance setting.
    case system

    /// Always use light mode.
    case light

    /// Always use dark mode.
    case dark

    /// The SwiftUI `ColorScheme` to apply, or `nil` to follow system.
    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    /// Human-readable display name.
    var displayName: String {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}
