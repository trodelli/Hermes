//
//  Endpoint.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation

// MARK: - API Provider

/// Identifies the external API provider for rate-limit routing.
///
/// Each provider has its own rate-limit bucket and configuration
/// in `AppConstants.RateLimit`.
enum APIProvider: String, Sendable {
    case claude
    case newsAPI
    case arXiv
    case alphaVantage
    case finnhub
    case rss
    case perigon
    case polygon
    case youtube
    case openAI
    case gemini

    nonisolated var displayName: String {
        switch self {
        case .claude: "Claude"
        case .newsAPI: "NewsAPI"
        case .arXiv: "arXiv"
        case .alphaVantage: "Alpha Vantage"
        case .finnhub: "Finnhub"
        case .rss: "RSS"
        case .perigon: "Perigon"
        case .polygon: "Polygon"
        case .youtube: "YouTube"
        case .openAI: "OpenAI"
        case .gemini: "Gemini"
        }
    }
}

// MARK: - Endpoint

/// Type-safe HTTP endpoint configuration.
///
/// Encapsulates all request parameters — URL, method, headers,
/// query parameters, body, timeout — into a single value type.
/// Endpoints are constructed by API-specific client modules
/// and consumed by `NetworkClient`.
///
/// Usage:
/// ```swift
/// let endpoint = Endpoint(
///     baseURL: AppConstants.API.Claude.baseURL,
///     path: AppConstants.API.Claude.messagesPath,
///     method: .post,
///     headers: ["x-api-key": apiKey],
///     body: requestBody,
///     provider: .claude
/// )
/// let response: ClaudeResponse = try await networkClient.request(endpoint)
/// ```
///
/// - SeeAlso: `NetworkClient` for request execution
/// - SeeAlso: Technical Architecture Document §6.2
struct Endpoint: Sendable {

    // MARK: Properties

    /// Base URL for the API (e.g., `https://api.anthropic.com`).
    let baseURL: URL
    /// API path appended to the base URL (e.g., `/v1/messages`).
    let path: String
    /// HTTP method.
    let method: HTTPMethod
    /// HTTP headers (authorization, content-type, etc.).
    let headers: [String: String]
    /// URL query parameters.
    let queryParameters: [String: String]
    /// Request body data (for POST/PUT).
    let body: Data?
    /// Request timeout in seconds.
    let timeout: TimeInterval
    /// The API provider for rate-limit routing.
    let provider: APIProvider

    // MARK: Initialization

    nonisolated init(
        baseURL: URL,
        path: String,
        method: HTTPMethod = .get,
        headers: [String: String] = [:],
        queryParameters: [String: String] = [:],
        body: Data? = nil,
        timeout: TimeInterval = 30,
        provider: APIProvider
    ) {
        self.baseURL = baseURL
        self.path = path
        self.method = method
        self.headers = headers
        self.queryParameters = queryParameters
        self.body = body
        self.timeout = timeout
        self.provider = provider
    }

    // MARK: URL Construction

    /// Constructs the full `URLRequest` from this endpoint configuration.
    nonisolated var urlRequest: URLRequest {
        let fullURL = path.isEmpty ? baseURL : baseURL.appendingPathComponent(path)
        var components = URLComponents(url: fullURL, resolvingAgainstBaseURL: false)!

        if !queryParameters.isEmpty {
            components.queryItems = queryParameters.map {
                URLQueryItem(name: $0.key, value: $0.value)
            }
        }

        var request = URLRequest(url: components.url!)
        request.httpMethod = method.rawValue
        request.timeoutInterval = timeout

        // Per-endpoint cache policy: all content/API providers bypass URL cache for fresh data.
        // Session-level default (.useProtocolCachePolicy) is preserved for any future static-asset endpoints.
        switch provider {
        case .rss, .claude, .newsAPI, .arXiv, .alphaVantage, .finnhub, .youtube, .perigon, .polygon, .openAI, .gemini:
            request.cachePolicy = .reloadIgnoringLocalCacheData
        }

        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }

        if body != nil && request.value(forHTTPHeaderField: "Content-Type") == nil {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }

        request.httpBody = body

        return request
    }
}
