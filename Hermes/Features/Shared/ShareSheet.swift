//
//  ShareSheet.swift
//  Hermes
//
//  Relocated from SettingsView.swift on 12/02/2026.
//
//  Purpose: Minimal UIKit bridge that wraps UIActivityViewController
//  for SwiftUI usage. Provides the system share sheet for exporting
//  content items, report data, and privacy exports.
//

import SwiftUI

// MARK: - Share Sheet

/// A SwiftUI-compatible wrapper around `UIActivityViewController`.
///
/// ```swift
/// .sheet(isPresented: $showingShare) {
///     ShareSheet(activityItems: [url])
///         .presentationDetents([.medium, .large])
/// }
/// ```
///
/// Accepts any array of shareable items — URLs, strings, data,
/// or custom `UIActivityItemSource` conformances.
///
/// - SeeAlso: `NewsView` — article sharing via content card actions
/// - SeeAlso: `ReportResultView` — report PDF export
/// - SeeAlso: `DataPrivacyView` — privacy data export
struct ShareSheet: UIViewControllerRepresentable {

    /// Items to share via the system share sheet.
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(
            activityItems: activityItems,
            applicationActivities: nil
        )
    }

    func updateUIViewController(
        _ uiViewController: UIActivityViewController,
        context: Context
    ) {
        // No dynamic updates needed — share items are fixed at presentation.
    }
}
