//
//  NetworkClient.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 12/02/2026 - Fixed SSE streaming: re-append newlines stripped
//  by bytes.lines so ClaudeService can detect event boundaries.
//  Updated on 13/02/2026 — Honor Retry-After header in retry delay
//  calculation (Phase 4, item 4.4).
//

import Foundation
import os.log

// MARK: - Network Client

/// Actor-isolated HTTP client for all Hermes networking.
///
/// Central point for all outbound HTTP requests. Provides:
/// - Automatic rate-limit integration via `RateLimiter`
/// - Exponential backoff retry for transient failures
/// - Comprehensive error mapping to `HermesError`
/// - Structured logging via `Logger.network`
/// - Streaming support for Claude API responses
///
/// All API-specific clients (NewsAPI, Claude, etc.) route
/// their requests through this client.
///
/// Usage:
/// ```swift
/// let client = NetworkClient.shared
/// let response: NewsAPIResponse = try await client.request(endpoint)
/// ```
///
/// - SeeAlso: `Endpoint` for request configuration
/// - SeeAlso: `RateLimiter` for per-provider rate limiting
/// - SeeAlso: Technical Architecture Document §6.1
actor NetworkClient: NetworkClientProtocol {

    // MARK: Shared Instance

    static let shared = NetworkClient()

    // MARK: Dependencies

    private let session: URLSession
    private let rateLimiter: RateLimiter
    private let decoder: JSONDecoder

    // MARK: Constants (cached to avoid cross-isolation access)

    private let maxRetries: Int
    private let retryBase: TimeInterval
    private let retryMultiplier: Double
    private let retryMax: TimeInterval
    private let retryableCodes: Set<Int>

    // MARK: Private Logger (nonisolated for cross-isolation safety)

    private nonisolated let log: Logger

    // MARK: Initialization

    init(
        session: URLSession? = nil,
        rateLimiter: RateLimiter = .shared
    ) {
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.default

            // --- Connection Management ---
            config.httpMaximumConnectionsPerHost = 4          // iOS default for HTTP/1.1; explicit for clarity
            config.timeoutIntervalForRequest = 30             // Per-request timeout (matches Endpoint default)
            config.timeoutIntervalForResource = 300           // Total resource timeout (5 min); Apple default is 7 DAYS

            // --- Protocol Behavior ---
            // HTTP/2 multiplexing (automatic in URLSession) replaces HTTP/1.1 pipelining

            // --- Connectivity Resilience ---
            // Apple recommends waitsForConnectivity over SCNetworkReachability (deprecated iOS 17.4).
            // Holds requests until connectivity is restored; timeoutIntervalForResource caps the wait.
            config.waitsForConnectivity = true

            // --- Multipath TCP ---
            // Seamless Wi-Fi ↔ cellular handover. Degrades gracefully on servers without MPTCP.
            config.multipathServiceType = .handover

            // --- Security ---
            config.tlsMinimumSupportedProtocolVersion = .TLSv12

            self.session = URLSession(configuration: config)
        }

        self.rateLimiter = rateLimiter
        self.log = Logger(subsystem: "theway.ink.Hermes", category: "network")

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        self.decoder = decoder

        // Cache constants to avoid cross-isolation access to AppConstants
        self.maxRetries = 3
        self.retryBase = 1.0
        self.retryMultiplier = 2.0
        self.retryMax = 30.0
        self.retryableCodes = [429, 500, 502, 503, 504]
    }

    // MARK: Typed Request

    func request<T: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> T {
        let data = try await executeWithRetry(endpoint)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            log.error("Decode failed for \(endpoint.provider.rawValue): \(error.localizedDescription)")
            throw HermesError.apiResponseMalformed(service: endpoint.provider.displayName)
        }
    }

    // MARK: Raw Data Request

    func requestData(_ endpoint: Endpoint) async throws -> Data {
        try await executeWithRetry(endpoint)
    }

    // MARK: Streaming

    /// Streams raw HTTP response data as newline-terminated lines.
    ///
    /// Uses `URLSession.bytes(for:).lines` for efficient line-by-line
    /// reading. Each yielded `Data` chunk includes a trailing newline
    /// (`\n`) so that SSE consumers (e.g., `ClaudeService`) can detect
    /// event boundaries via double-newline (`\n\n`) sequences.
    ///
    /// Empty lines (which `bytes.lines` yields as empty strings) are
    /// preserved as lone `\n` yields — this is critical for SSE parsing,
    /// where empty lines delimit discrete events.
    nonisolated func stream(_ endpoint: Endpoint) -> AsyncThrowingStream<Data, Error> {
        let rateLimiter = self.rateLimiter
        let session = self.session
        let streamLog = self.log

        return AsyncThrowingStream { continuation in
            Task {
                do {
                    await rateLimiter.acquire(for: endpoint.provider)

                    let request = endpoint.urlRequest
                    streamLog.debug("STREAM \(endpoint.method.rawValue) \(Self.sanitizedURL(request.url))")

                    let (bytes, response) = try await session.bytes(for: request)

                    guard let httpResponse = response as? HTTPURLResponse else {
                        continuation.finish(throwing: HermesError.apiResponseMalformed(service: endpoint.provider.displayName))
                        return
                    }

                    guard (200...299).contains(httpResponse.statusCode) else {
                        continuation.finish(throwing: NetworkClient.mapHTTPError(
                            statusCode: httpResponse.statusCode,
                            provider: endpoint.provider,
                            headers: httpResponse.allHeaderFields
                        ))
                        return
                    }

                    // Re-append "\n" to each line. `bytes.lines` strips
                    // newlines, but SSE parsing in ClaudeService relies on
                    // "\n\n" boundaries between events. Without this, all
                    // SSE lines concatenate and the parser never finds an
                    // event boundary — producing empty streamed content.
                    for try await line in bytes.lines {
                        guard let data = (line + "\n").data(using: .utf8) else { continue }
                        continuation.yield(data)
                    }

                    continuation.finish()
                } catch let error as HermesError {
                    continuation.finish(throwing: error)
                } catch {
                    continuation.finish(throwing: NetworkClient.mapTransportError(error, provider: endpoint.provider))
                }
            }
        }
    }

    // MARK: Retry Logic

    /// Executes a request with exponential backoff retry.
    ///
    /// Retries on transient errors (429, 500, 502, 503, 504)
    /// up to `maxRetries` times.
    private func executeWithRetry(_ endpoint: Endpoint) async throws -> Data {
        var lastError: Error?

        for attempt in 0...maxRetries {
            do {
                // Acquire rate-limit slot before each attempt
                await rateLimiter.acquire(for: endpoint.provider)

                let request = endpoint.urlRequest
                if attempt == 0 {
                    log.debug("\(endpoint.method.rawValue) \(Self.sanitizedURL(request.url))")
                } else {
                    log.debug("Retry \(attempt)/\(self.maxRetries) \(endpoint.method.rawValue) \(Self.sanitizedURL(request.url))")
                }

                let (data, response) = try await session.data(for: request)

                guard let httpResponse = response as? HTTPURLResponse else {
                    throw HermesError.apiResponseMalformed(service: endpoint.provider.displayName)
                }

                // Success
                guard (200...299).contains(httpResponse.statusCode) else {
                    let error = NetworkClient.mapHTTPError(
                        statusCode: httpResponse.statusCode,
                        provider: endpoint.provider,
                        headers: httpResponse.allHeaderFields
                    )

                    // Only retry on retryable status codes
                    if retryableCodes.contains(httpResponse.statusCode) && attempt < maxRetries {
                        lastError = error
                        var delay = backoffDelay(attempt: attempt)

                        // Honor Retry-After header for 429 responses
                        if case .rateLimited(_, let retryAfter) = error, let retryAfter {
                            delay = max(delay, retryAfter)
                        }

                        log.debug("Retryable \(httpResponse.statusCode), backing off \(String(format: "%.1f", delay))s")
                        try await Task.sleep(for: .seconds(delay))
                        continue
                    }

                    throw error
                }

                log.debug("\(httpResponse.statusCode) \(endpoint.provider.rawValue) (\(data.count) bytes)")
                return data

            } catch let error as HermesError {
                if error.isRetryable && attempt < maxRetries {
                    lastError = error
                    let delay = backoffDelay(attempt: attempt)
                    try await Task.sleep(for: .seconds(delay))
                    continue
                }
                throw error
            } catch {
                let mapped = NetworkClient.mapTransportError(error, provider: endpoint.provider)
                if mapped.isRetryable && attempt < maxRetries {
                    lastError = mapped
                    let delay = backoffDelay(attempt: attempt)
                    try await Task.sleep(for: .seconds(delay))
                    continue
                }
                throw mapped
            }
        }

        throw lastError ?? HermesError.networkUnavailable
    }

    // MARK: URL Sanitization

    /// Query parameter names that may contain API keys or secrets.
    private nonisolated static let sensitiveParamNames: Set<String> = [
        "token", "apikey", "api_key", "key", "access_token", "secret"
    ]

    /// Returns a sanitized URL string safe for logging.
    /// Replaces values of sensitive query parameters with `[REDACTED]`.
    private nonisolated static func sanitizedURL(_ url: URL?) -> String {
        guard let url,
              var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else { return "?" }

        components.queryItems = components.queryItems?.map { item in
            if sensitiveParamNames.contains(item.name.lowercased()) {
                return URLQueryItem(name: item.name, value: "[REDACTED]")
            }
            return item
        }
        return components.url?.absoluteString ?? url.absoluteString
    }

    // MARK: Error Mapping (static to avoid isolation issues)

    private nonisolated static func mapHTTPError(statusCode: Int, provider: APIProvider, headers: [AnyHashable: Any]) -> HermesError {
        switch statusCode {
        case 401, 403:
            return .apiKeyInvalid
        case 429:
            let retryAfter = (headers["Retry-After"] as? String).flatMap(TimeInterval.init)
            return .rateLimited(service: provider.displayName, retryAfter: retryAfter)
        default:
            return .httpError(statusCode: statusCode, service: provider.displayName)
        }
    }

    private nonisolated static func mapTransportError(_ error: Error, provider: APIProvider) -> HermesError {
        let nsError = error as NSError
        switch nsError.code {
        case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost:
            return .networkUnavailable
        case NSURLErrorTimedOut:
            return .requestTimeout(service: provider.displayName)
        case NSURLErrorCancelled:
            // -999: Request was cancelled (e.g., SwiftUI view lifecycle).
            // Map to requestTimeout (retryable) rather than a hard error,
            // so callers with retry logic can re-attempt the request.
            return .requestTimeout(service: provider.displayName)
        default:
            return .httpError(statusCode: nsError.code, service: provider.displayName)
        }
    }

    // MARK: Backoff

    private func backoffDelay(attempt: Int) -> TimeInterval {
        let delay = retryBase * pow(retryMultiplier, Double(attempt))
        // Add jitter (±25%) to prevent thundering herd
        let jitter = delay * Double.random(in: -0.25...0.25)
        return min(delay + jitter, retryMax)
    }

    // MARK: Session Lifecycle

    /// Flushes completed request data and releases idle connections.
    ///
    /// Lighter than cancellation — keeps in-flight requests alive.
    /// Call when the app enters background to release system resources.
    nonisolated func flushIdleConnections() {
        session.flush {
            Logger(subsystem: "theway.ink.Hermes", category: "network")
                .debug("URLSession idle connections flushed")
        }
    }

    /// Cancels all outstanding tasks and resets idle connections.
    ///
    /// Use only for hard cleanup (e.g., user logout, app termination).
    nonisolated func cancelOutstandingRequests() {
        session.getAllTasks { tasks in
            let count = tasks.count
            tasks.forEach { $0.cancel() }
            if count > 0 {
                Logger(subsystem: "theway.ink.Hermes", category: "network")
                    .debug("Cancelled \(count) outstanding network tasks")
            }
        }
    }
}
