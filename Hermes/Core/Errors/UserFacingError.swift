//
//  UserFacingError.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation

// MARK: - User-Facing Error

/// A user-friendly error representation with four components:
/// title, explanation, suggestion, and optional recovery action.
///
/// Every user-visible error provides clear, actionable information
/// without exposing technical details. This follows the principle
/// of "contextual, actionable errors" from the Hermes design philosophy.
///
/// ```
/// ┌──────────────────────────────────────┐
/// │  ⚠️  Connection Lost                 │  ← title
/// │                                       │
/// │  Hermes couldn't reach the AI         │  ← explanation
/// │  service. Check your internet         │
/// │  connection.                          │
/// │                                       │
/// │  [Retry]  [Use Cached Content]        │  ← recovery actions
/// └──────────────────────────────────────┘
/// ```
///
/// - SeeAlso: `HermesError` for the technical error hierarchy.
/// - SeeAlso: Technical Architecture Document §13.3
struct UserFacingError: Sendable, Identifiable {
    let id = UUID()

    /// Brief, scannable headline (e.g., "Connection Lost")
    let title: String

    /// Plain language explanation of what happened
    let explanation: String

    /// Actionable suggestion for the user
    let suggestion: String

    /// Whether the error can be recovered from (e.g., retry is meaningful)
    let isRecoverable: Bool

    /// Optional SF Symbol name for the error icon
    let icon: String
}

// MARK: - Factory: HermesError → UserFacingError

extension UserFacingError {

    /// Maps a `HermesError` to a user-friendly `UserFacingError`.
    ///
    /// This is the single location where technical errors are translated
    /// into human-readable messages. All user-visible error surfaces
    /// in the app should use this factory method.
    ///
    /// `isRecoverable` defaults to `error.isRetryable` (transient errors
    /// the system can auto-retry). Cases where user action can resolve
    /// a non-retryable error override this with explicit documentation.
    static func from(_ error: HermesError) -> UserFacingError {
        switch error {

        // MARK: Network
        // isRetryable: true → isRecoverable: true (system can retry)

        case .networkUnavailable:
            UserFacingError(
                title: "You're Offline",
                explanation: "Hermes needs an internet connection to fetch the latest intelligence.",
                suggestion: "Check your connection and try again. Cached content is still available.",
                isRecoverable: error.isRetryable,
                icon: "wifi.slash"
            )

        case .requestTimeout(let service):
            UserFacingError(
                title: "Request Timed Out",
                explanation: "\(service) took too long to respond.",
                suggestion: "Try again in a moment. If the problem persists, the service may be experiencing issues.",
                isRecoverable: error.isRetryable,
                icon: "clock.badge.exclamationmark"
            )

        case .rateLimited(_, _):
            UserFacingError(
                title: "Too Many Requests",
                explanation: "Hermes has reached the request limit for this service.",
                suggestion: "Wait a moment and try again. Requests will resume automatically.",
                isRecoverable: error.isRetryable,
                icon: "gauge.with.needle"
            )

        case .httpError(let statusCode, _):
            UserFacingError(
                title: "Service Error",
                explanation: "An unexpected error occurred (code \(statusCode)).",
                suggestion: "Try again. If the problem persists, check back later.",
                isRecoverable: error.isRetryable,
                icon: "exclamationmark.triangle"
            )

        // MARK: API Keys
        // isRetryable: false → isRecoverable: false (requires Settings change)

        case .apiKeyInvalid:
            UserFacingError(
                title: "Invalid API Key",
                explanation: "Your Claude API key is no longer valid.",
                suggestion: "Go to Settings → API Configuration to update your key.",
                isRecoverable: false, // Requires user to fix key in Settings
                icon: "key.slash"
            )

        case .apiKeyMissing:
            UserFacingError(
                title: "API Key Required",
                explanation: "Hermes needs a Claude API key to generate intelligence.",
                suggestion: "Go to Settings → API Configuration to add your key.",
                isRecoverable: false, // Requires user to add key in Settings
                icon: "key"
            )

        case .apiResponseMalformed(let service):
            UserFacingError(
                title: "Unexpected Response",
                explanation: "The response from \(service) was in an unexpected format.",
                suggestion: "Try again. This is usually a temporary issue.",
                isRecoverable: true, // Override: transient API issue, retry usually resolves
                icon: "doc.questionmark"
            )

        // MARK: AI
        // isRetryable: false, but user can retry the action manually

        case .enrichmentFailed(_):
            UserFacingError(
                title: "Enrichment Unavailable",
                explanation: "AI analysis couldn't be generated for this content.",
                suggestion: "The original content is still available. Try enriching again later.",
                isRecoverable: true, // Override: user can retry enrichment
                icon: "sparkle.magnifyingglass"
            )

        case .curationFailed(_):
            UserFacingError(
                title: "Content Curation Issue",
                explanation: "AI-powered content ranking encountered an issue.",
                suggestion: "Content is displayed in chronological order instead.",
                isRecoverable: true, // Override: user can trigger re-curation
                icon: "text.line.first.and.arrowtriangle.forward"
            )

        case .reportGenerationFailed(_):
            UserFacingError(
                title: "Report Generation Failed",
                explanation: "The intelligence report couldn't be generated.",
                suggestion: "Check your connection and try again. Partial progress is not saved.",
                isRecoverable: true, // Override: user can retry generation
                icon: "doc.text.magnifyingglass"
            )

        case .explainerFailed(_):
            UserFacingError(
                title: "Learn More Unavailable",
                explanation: "The explainer couldn't be generated for this term.",
                suggestion: "Try again or search for the term directly.",
                isRecoverable: true, // Override: user can retry
                icon: "questionmark.circle"
            )

        // MARK: Data

        case .persistenceFailed(_):
            UserFacingError(
                title: "Save Failed",
                explanation: "Your data couldn't be saved to the device.",
                suggestion: "Check available storage on your device and try again.",
                isRecoverable: true, // Override: user can free storage and retry
                icon: "externaldrive.badge.exclamationmark"
            )

        case .migrationFailed(_):
            UserFacingError(
                title: "Update Required",
                explanation: "Your data needs to be updated for this version of Hermes.",
                suggestion: "Please restart the app. If the issue persists, contact support.",
                isRecoverable: false, // Fatal — cannot continue without migration
                icon: "arrow.triangle.2.circlepath"
            )

        case .cacheFull:
            UserFacingError(
                title: "Storage Full",
                explanation: "Hermes has reached its local storage limit.",
                suggestion: "Older cached content will be automatically removed.",
                isRecoverable: true, // Override: auto-eviction will resolve
                icon: "internaldrive"
            )

        // MARK: Content

        case .contentNotFound(_):
            UserFacingError(
                title: "Content Not Found",
                explanation: "This content is no longer available.",
                suggestion: "It may have been removed or expired from the cache.",
                isRecoverable: false, // Content is gone
                icon: "doc.questionmark"
            )

        case .feedParseError(_):
            UserFacingError(
                title: "Feed Error",
                explanation: "A content feed couldn't be read properly.",
                suggestion: "Content from other sources is still available.",
                isRecoverable: true, // Override: feed may fix itself on next fetch
                icon: "list.bullet.rectangle"
            )

        case .sourceUnavailable(let source):
            UserFacingError(
                title: "\(source) Unavailable",
                explanation: "This content source is currently not responding.",
                suggestion: "Content from other sources is still available. Check back later.",
                isRecoverable: error.isRetryable,
                icon: "antenna.radiowaves.left.and.right.slash"
            )

        case .dataNotAvailable:
            UserFacingError(
                title: "Data Unavailable",
                explanation: "The requested information is not currently available.",
                suggestion: "Try again later or check if the content is still accessible.",
                isRecoverable: true, // Override: data may become available
                icon: "externaldrive.badge.questionmark"
            )
        }
    }
}
