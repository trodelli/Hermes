//
//  HermesError.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation

// MARK: - Hermes Error Hierarchy

/// Comprehensive error hierarchy for the Hermes application.
///
/// Every error the application can encounter is categorized here.
/// Errors are grouped by domain (network, API, AI, data, content)
/// and provide meaningful descriptions for logging and debugging.
///
/// User-facing error presentation is handled separately by `UserFacingError`,
/// which maps these technical errors to human-readable messages.
///
/// - SeeAlso: `UserFacingError` for user-facing error mapping.
/// - SeeAlso: Technical Architecture Document §13.1
enum HermesError: Error, Sendable {

    // MARK: - Network Errors

    /// Network connectivity is unavailable.
    case networkUnavailable

    /// A network request timed out.
    /// - Parameter service: Name of the service that timed out.
    case requestTimeout(service: String)

    /// The API rate limit has been reached.
    /// - Parameters:
    ///   - service: Name of the rate-limited service.
    ///   - retryAfter: Optional delay before retrying (from Retry-After header).
    case rateLimited(service: String, retryAfter: TimeInterval?)

    /// An HTTP error response was received.
    /// - Parameters:
    ///   - statusCode: The HTTP status code.
    ///   - service: Name of the service that returned the error.
    case httpError(statusCode: Int, service: String)

    // MARK: - API Key Errors

    /// The API key is invalid or has been revoked.
    case apiKeyInvalid

    /// No API key has been configured for the required service.
    case apiKeyMissing

    /// The API response could not be parsed.
    /// - Parameter service: Name of the service that returned the malformed response.
    case apiResponseMalformed(service: String)

    // MARK: - AI Errors

    /// Content enrichment failed.
    /// - Parameter reason: Description of why enrichment failed.
    case enrichmentFailed(reason: String)

    /// Content curation/scoring failed.
    /// - Parameter reason: Description of why curation failed.
    case curationFailed(reason: String)

    /// Report generation failed.
    /// - Parameter reason: Description of why generation failed.
    case reportGenerationFailed(reason: String)

    /// Learn More explainer generation failed.
    /// - Parameter reason: Description of why the explainer failed.
    case explainerFailed(reason: String)

    // MARK: - Data Errors

    /// SwiftData persistence operation failed.
    /// - Parameter underlying: The underlying persistence error.
    case persistenceFailed(underlying: String)

    /// Data migration failed.
    /// - Parameter underlying: The underlying migration error.
    case migrationFailed(underlying: String)

    /// The cache is full and cannot accept new entries.
    case cacheFull

    // MARK: - Content Errors

    /// The requested content item was not found.
    /// - Parameter id: UUID of the missing content item.
    case contentNotFound(id: UUID)

    /// An RSS or content feed could not be parsed.
    /// - Parameter feedID: Identifier of the problematic feed.
    case feedParseError(feedID: String)

    /// A content source is unavailable.
    /// - Parameter source: Name of the unavailable source.
    case sourceUnavailable(source: String)

    /// The requested data is not available from the provider.
    case dataNotAvailable
}

// MARK: - LocalizedError Conformance

extension HermesError: LocalizedError {

    var errorDescription: String? {
        switch self {
        case .networkUnavailable:
            "Network connection is unavailable."

        case .requestTimeout(let service):
            "Request to \(service) timed out."

        case .rateLimited(let service, let retryAfter):
            if let retryAfter {
                "Rate limited by \(service). Retry after \(Int(retryAfter)) seconds."
            } else {
                "Rate limited by \(service)."
            }

        case .httpError(let statusCode, let service):
            "HTTP \(statusCode) error from \(service)."

        case .apiKeyInvalid:
            "The API key is invalid or has been revoked."

        case .apiKeyMissing:
            "No API key has been configured."

        case .apiResponseMalformed(let service):
            "Response from \(service) could not be parsed."

        case .enrichmentFailed(let reason):
            "Content enrichment failed: \(reason)."

        case .curationFailed(let reason):
            "Content curation failed: \(reason)."

        case .reportGenerationFailed(let reason):
            "Report generation failed: \(reason)."

        case .explainerFailed(let reason):
            "Explainer generation failed: \(reason)."

        case .persistenceFailed(let underlying):
            "Data persistence failed: \(underlying)."

        case .migrationFailed(let underlying):
            "Data migration failed: \(underlying)."

        case .cacheFull:
            "Cache storage is full."

        case .contentNotFound(let id):
            "Content item not found: \(id)."

        case .feedParseError(let feedID):
            "Feed could not be parsed: \(feedID)."

        case .sourceUnavailable(let source):
            "Content source unavailable: \(source)."

        case .dataNotAvailable:
            "The requested data is not available."
        }
    }
}

// MARK: - Error Classification

extension HermesError {

    /// HTTP status codes that indicate retryable errors.
    private static let retryableStatusCodes: Set<Int> = [429, 500, 502, 503, 504]

    /// Whether this error is retryable (transient network/service issue).
    var isRetryable: Bool {
        switch self {
        case .networkUnavailable, .requestTimeout, .rateLimited:
            true
        case .httpError(let statusCode, _):
            Self.retryableStatusCodes.contains(statusCode)
        case .sourceUnavailable:
            true
        default:
            false
        }
    }

    /// Whether this error requires user intervention (e.g., API key issues).
    var requiresUserAction: Bool {
        switch self {
        case .apiKeyInvalid, .apiKeyMissing:
            true
        default:
            false
        }
    }

    /// The logging category appropriate for this error.
    var logCategory: String {
        switch self {
        case .networkUnavailable, .requestTimeout, .rateLimited, .httpError:
            "network"
        case .apiKeyInvalid, .apiKeyMissing, .apiResponseMalformed:
            "network"
        case .enrichmentFailed, .curationFailed, .reportGenerationFailed, .explainerFailed:
            "ai"
        case .persistenceFailed, .migrationFailed, .cacheFull:
            "persistence"
        case .contentNotFound, .feedParseError, .sourceUnavailable, .dataNotAvailable:
            "content"
        }
    }
}
