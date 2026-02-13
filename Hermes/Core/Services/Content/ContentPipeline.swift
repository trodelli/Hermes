//
//  ContentPipeline.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 — Added MarketDataProviderHealth for
//  health-aware provider fallback. Providers that exceed consecutive
//  failure thresholds enter a 5-minute cooldown, preventing cascading
//  failure stalls during market data refresh.
//  Updated on 12/02/2026 — Changed classifyContentType() to assign .tech
//  instead of .research for keyword-matched content. Added one-time
//  reclassifyLegacyResearchItems() migration for existing persisted items.
//

import Foundation
import SwiftData
import os.log

// MARK: - Content Pipeline

/// Orchestrates the content ingestion, normalization, deduplication,
/// and storage flow.
///
/// The pipeline fetches raw data from all configured API clients
/// concurrently, normalizes each source's DTO into `ContentItem`,
/// deduplicates by title and URL, and persists to SwiftData.
///
/// Partial failures are handled gracefully — one failing source
/// does not block ingestion from others. Results are logged per
/// source and aggregated.
///
/// ```
/// ┌──────────────────────────────────────────────────────────┐
/// │                    CONTENT PIPELINE                       │
/// │                                                          │
/// │  NewsAPI  ──┐                                            │
/// │  Perigon  ──│                                            │
/// │  arXiv    ──│── normalize ──→ dedupe ──→ score ──→ store │
/// │  RSS      ──│                                            │
/// │  YouTube  ──│                                            │
/// │  Podcasts ──┘                                            │
/// │                                                          │
/// │  (market data: Finnhub → Alpha Vantage → Polygon.io)    │
/// └──────────────────────────────────────────────────────────┘
/// ```
///
/// - SeeAlso: `ContentService` for the public-facing facade
/// - SeeAlso: `ContentRanker` for post-ingestion scoring

// MARK: - Raw Source Result

/// Sendable envelope for raw API responses fetched concurrently.
///
/// `ContentItem` is `@Model` (not `Sendable`), so it cannot cross
/// actor boundaries. This enum wraps the raw `Sendable` API response
/// types so `TaskGroup` child tasks can return them safely. The
/// main-actor-isolated `fetchAllSources` method then normalizes
/// each result into `ContentItem`s after collection.
private enum RawSourceResult: Sendable {
    case newsAPI([NewsAPIArticle])
    case perigon([PerigonArticle])
    case arxiv([ArxivEntry])
    case rss([RSSItem])
    case youtube([YouTubeVideo])
    case podcasts([RSSItem])
    case empty
}

// MARK: - Market Data Provider Health

/// Tracks consecutive failures per market data provider.
///
/// When a provider exceeds the failure threshold, it enters a cooldown
/// period during which it is skipped entirely. This prevents the
/// cascading failure pattern where every symbol attempts a known-bad
/// provider before falling through to the next — turning what should
/// be a ~10 second refresh into a 60+ second stall.
///
/// The cooldown is self-healing: after the cooldown period expires,
/// the provider is retried for one symbol. If it succeeds, the failure
/// count resets and the provider is fully restored.
@MainActor
private final class MarketDataProviderHealth {

    /// Identifies a market data provider.
    enum Provider: String, CaseIterable {
        case finnhub
        case alphaVantage
        case polygon
    }

    /// Number of consecutive failures before entering cooldown.
    private let failureThreshold = 3

    /// Cooldown duration in seconds before retrying a failed provider.
    private let cooldownDuration: TimeInterval = 300 // 5 minutes

    /// Consecutive failure counts per provider.
    private var failureCounts: [Provider: Int] = [:]

    /// Timestamp when cooldown started for each provider.
    private var cooldownStartTimes: [Provider: Date] = [:]

    /// Records a successful request to a provider, resetting its failure state.
    func recordSuccess(for provider: Provider) {
        failureCounts[provider] = 0
        cooldownStartTimes.removeValue(forKey: provider)
    }

    /// Records a failed request. Returns `true` if the provider just
    /// entered cooldown (crossed the threshold).
    @discardableResult
    func recordFailure(for provider: Provider) -> Bool {
        let count = (failureCounts[provider] ?? 0) + 1
        failureCounts[provider] = count

        if count >= failureThreshold && cooldownStartTimes[provider] == nil {
            cooldownStartTimes[provider] = .now
            os.Logger.market.warning(
                "Market provider \(provider.rawValue) entered cooldown after \(count) consecutive failures"
            )
            return true
        }
        return false
    }

    /// Whether a provider is currently available (not in cooldown,
    /// or cooldown has expired and it should be retried).
    func isAvailable(_ provider: Provider) -> Bool {
        guard let cooldownStart = cooldownStartTimes[provider] else {
            return true // No cooldown active
        }

        // Check if cooldown has expired
        if Date.now.timeIntervalSince(cooldownStart) >= cooldownDuration {
            // Cooldown expired — allow retry
            os.Logger.market.info(
                "Market provider \(provider.rawValue) cooldown expired — retrying"
            )
            // Reset so a single retry failure doesn't immediately re-cooldown
            cooldownStartTimes.removeValue(forKey: provider)
            failureCounts[provider] = failureThreshold - 1
            return true
        }

        return false // Still in cooldown
    }
}

@MainActor
final class ContentPipeline {

    // MARK: - Shared Instance

    static let shared = ContentPipeline()

    // MARK: - Configuration

    private let maxItemsPerSource = AppConstants.Pipeline.maxItemsPerSource

    // MARK: - Provider Health Tracking

    /// Tracks market data provider health to skip known-bad providers.
    private let providerHealth = MarketDataProviderHealth()

    // MARK: - Initialization

    private init() {}

    // MARK: - Content Ingestion

    /// Runs the full ingestion pipeline: fetch → normalize → dedupe → filter → store.
    ///
    /// Fetches content from all configured sources concurrently,
    /// normalizes into `ContentItem`, deduplicates against existing
    /// items, filters by AI relevance, and persists
    /// new items to SwiftData.
    ///
    /// - Parameters:
    ///   - persona: The user's persona for source configuration.
    ///   - modelContext: The SwiftData context for persistence.
    /// - Returns: The number of new items ingested.
    @discardableResult
    func ingest(
        persona: UserPersona?,
        modelContext: ModelContext
    ) async -> Int {
        os.Logger.content.info("Content pipeline ingestion started")

        let rawItems = await fetchAllSources(persona: persona)
        let deduped = deduplicate(items: rawItems, modelContext: modelContext)

        // Classify regions
        for item in deduped {
            item.region = ContentRegion.classify(
                title: item.title,
                excerpt: item.rawExcerpt,
                source: item.sourceName
            )
        }

        // Score content for AI relevance and apply as a quality signal.
        // Content passes the filter if it meets either:
        //   (a) the AI relevance threshold (score >= 40), OR
        //   (b) a minimum quality floor (score >= 10) — ensuring industry-relevant
        //       content fetched via the user's persona keywords is not discarded.
        //
        // The AI relevance score is stored on the item regardless, so the ranker
        // can still prioritize AI-focused content higher in the feed.
        // Break compound sector names into individual terms for matching.
        // e.g., "Government & Public Sector" → ["government", "public", "sector"]
        // This ensures content mentioning "government" or "defense" matches,
        // even when the full compound phrase doesn't appear in the title.
        let rawKeywords = extractSearchKeywords(from: persona)
        let industryTerms: Set<String> = {
            var terms = Set<String>()
            for keyword in rawKeywords {
                let words = keyword.lowercased()
                    .replacingOccurrences(of: "&", with: " ")
                    .split(separator: " ")
                    .map(String.init)
                    .filter { $0.count >= 3 } // Skip short noise words like "of", "and"
                terms.formUnion(words)
            }
            return terms
        }()

        let aiFilteredItems = deduped.filter { item in
            let aiScore = AIRelevanceScorer.score(
                title: item.title,
                excerpt: item.rawExcerpt,
                source: item.sourceName
            )

            // Strategic content bypass: M&A, earnings, and regulatory items
            // are pre-classified via keyword matching and are essential for the
            // Markets view. Do not discard them based on AI relevance score.
            let strategicTypes: Set<String> = ["ma_activity", "earnings", "regulatory"]
            if strategicTypes.contains(item.contentTypeRaw) {
                return true
            }

            // Primary gate: AI relevance threshold
            if AIRelevanceScorer.passesGate(score: aiScore, for: .news, source: item.sourceName) {
                return true
            }

            // Secondary gate: industry relevance bypass for user's configured interests.
            // Content fetched using the user's industry keywords should not be fully
            // discarded — it was requested by the pipeline specifically for this user.
            // Apply a low floor (score >= 10) to still filter out complete noise
            // (e.g., YouTube spam, unrelated results) while keeping legitimate
            // industry content that simply doesn't mention AI terms.
            if aiScore >= 10 {
                let titleLower = item.title.lowercased()
                let excerptLower = item.rawExcerpt.lowercased()
                let matchesIndustry = industryTerms.contains { term in
                    titleLower.contains(term) || excerptLower.contains(term)
                }
                if matchesIndustry {
                    return true
                }
            }

            os.Logger.content.debug("Filtered low-relevance item: \(item.title) (score: \(aiScore))")
            return false
        }

        let stored: Int
        do {
            stored = try await store(items: aiFilteredItems, modelContext: modelContext)
        } catch {
            os.Logger.persistence.error("Content store failed after retries: \(error.localizedDescription)")
            stored = 0
        }

        os.Logger.content.info("Pipeline complete: \(rawItems.count) fetched, \(deduped.count) after dedup, \(aiFilteredItems.count) after relevance filter, \(stored) stored")
        let healthSummary = FeedHealthTracker.shared.summaryLog
        os.Logger.content.info("\(healthSummary)")

        // One-time migration: reclassify legacy items incorrectly tagged as research
        reclassifyLegacyResearchItems(modelContext: modelContext)

        // Pre-enrich top articles for instant expansion (non-blocking background task)
        // Using Task instead of Task.detached to inherit MainActor context
        Task(priority: .utility) {
            await self.preEnrichTopArticles(count: 5, modelContext: modelContext)
        }

        return stored
    }

    // MARK: - Legacy Migration

    /// One-time reclassification of items incorrectly tagged as `.research`
    /// that originate from non-scholarly sources.
    ///
    /// Prior to the introduction of `.tech`, the keyword-based classifier
    /// assigned `.research` to any content mentioning "research", "paper",
    /// or "study" — regardless of source. This migration updates those items
    /// to `.tech`, preserving `.research` exclusively for genuine academic
    /// publications (arXiv, etc.).
    ///
    /// Guarded by a UserDefaults flag so it executes only once.
    private func reclassifyLegacyResearchItems(modelContext: ModelContext) {
        let migrationKey = "hermes.migration.techReclassificationComplete"
        guard !UserDefaults.standard.bool(forKey: migrationKey) else { return }

        /// Sources whose content should remain classified as `.research`.
        /// Extensible for future scholarly sources (Semantic Scholar, bioRxiv, IEEE, etc.).
        let scholarlySources: Set<String> = ["arXiv"]

        let researchRaw = ContentType.research.rawValue
        let predicate = #Predicate<ContentItem> { $0.contentTypeRaw == researchRaw }

        do {
            let descriptor = FetchDescriptor<ContentItem>(predicate: predicate)
            let researchItems = try modelContext.fetch(descriptor)

            var reclassifiedCount = 0
            for item in researchItems {
                if !scholarlySources.contains(item.sourceName) {
                    item.contentTypeRaw = ContentType.tech.rawValue
                    reclassifiedCount += 1
                }
            }

            if reclassifiedCount > 0 {
                try modelContext.save()
                os.Logger.content.info("Legacy migration: reclassified \(reclassifiedCount) items from .research to .tech")
            }

            UserDefaults.standard.set(true, forKey: migrationKey)
        } catch {
            os.Logger.persistence.warning("Legacy research reclassification failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Market Data Refresh

    /// Fetches updated market data for the given symbols.
    ///
    /// Uses provider health tracking to skip known-bad providers,
    /// preventing cascading failures from stalling the entire refresh.
    /// Fetches are sequential because `MarketData` is `@Model` (not
    /// `Sendable`) and must be persisted on the main actor, but
    /// health-aware provider selection dramatically reduces per-symbol
    /// latency by avoiding providers in cooldown.
    ///
    /// - Parameters:
    ///   - symbols: Array of (symbol, name, type) tuples.
    ///   - modelContext: The SwiftData context for persistence.
    /// - Returns: Number of symbols successfully updated.
    @discardableResult
    func refreshMarketData(
        symbols: [(symbol: String, name: String, type: MarketDataType)],
        modelContext: ModelContext
    ) async -> Int {
        // Fetch all symbols concurrently with bounded parallelism
        // to respect API rate limits (e.g. Finnhub 60 calls/min free tier).
        let maxConcurrent = 4
        let results = await withTaskGroup(of: MarketData?.self) { group -> [MarketData] in
            var collected: [MarketData] = []
            var inFlight = 0

            for entry in symbols {
                // Throttle: if at max concurrency, drain one result first
                if inFlight >= maxConcurrent {
                    if let result = await group.next(), let data = result {
                        collected.append(data)
                    }
                    inFlight -= 1
                }

                group.addTask {
                    await self.fetchMarketDataForSymbol(
                        symbol: entry.symbol,
                        name: entry.name,
                        type: entry.type
                    )
                }
                inFlight += 1
            }

            // Drain remaining results
            for await result in group {
                if let data = result {
                    collected.append(data)
                }
            }

            return collected
        }

        // Batch upsert on the model context (main actor)
        for data in results {
            upsertMarketData(data, modelContext: modelContext)
        }

        do {
            try modelContext.save()
            os.Logger.market.info("Market data refresh: \(results.count)/\(symbols.count) symbols updated (\(maxConcurrent)-way parallel)")
        } catch {
            os.Logger.market.error("Market data save failed: \(error.localizedDescription)")
        }

        return results.count
    }

    // MARK: - Source Fetching

    /// Fetches content from all sources concurrently.
    ///
    /// Uses `TaskGroup` to fetch raw API responses concurrently, then
    /// normalizes into `ContentItem`s on `@MainActor` after collection.
    ///
    /// The `RawSourceResult` enum bridges the actor boundary — raw API
    /// response types are `Sendable`, while `ContentItem` (an `@Model`)
    /// is not. Network I/O runs concurrently; normalization is sequential
    /// but negligible in cost compared to network latency.
    ///
    /// Total latency ≈ max(individual source latencies) instead of their sum.
    private func fetchAllSources(persona: UserPersona?) async -> [ContentItem] {
        let keywords = extractSearchKeywords(from: persona)
        let arxivCategories = extractArxivCategories(from: persona)
        let rssFeeds = extractRSSFeeds(from: persona)
        let podcastFeeds = extractPodcastFeeds()

        let arxivCategoriesToUse = arxivCategories.isEmpty
            ? ["cs.AI", "cs.CL", "cs.LG", "cs.CV", "cs.MA", "stat.ML"]
            : arxivCategories

        let maxItems = maxItemsPerSource

        // Fetch all raw API responses concurrently.
        // Wrapped in a detached Task so SwiftUI view-lifecycle cancellation
        // does not propagate into URLSession requests (prevents HTTP -999 / CancellationError).
        let rawResults: [RawSourceResult] = await Task.detached {
            await withTaskGroup(of: RawSourceResult.self) { group in

                // NewsAPI
                group.addTask {
                    do {
                        let articles = try await NewsAPIClient.shared.fetchArticles(
                            keywords: keywords,
                            pageSize: maxItems
                        )
                        return .newsAPI(articles)
                    } catch HermesError.apiKeyMissing {
                        os.Logger.content.info("NewsAPI: skipped (no API key configured). Add a key in Settings → API Keys to enable.")
                        return .empty
                    } catch {
                        os.Logger.content.warning("NewsAPI fetch failed: \(error.localizedDescription)")
                        return .empty
                    }
                }

                // Perigon (alternative/complementary news source)
                group.addTask {
                    do {
                        let articles = try await PerigonAPIClient.shared.fetchArticles(
                            keywords: keywords,
                            limit: maxItems,
                            category: "Tech"
                        )
                        return .perigon(articles)
                    } catch HermesError.apiKeyMissing {
                        os.Logger.content.info("Perigon: skipped (no API key configured). Add a key in Settings → Data Services to enable.")
                        return .empty
                    } catch {
                        os.Logger.content.warning("Perigon fetch failed: \(error.localizedDescription)")
                        return .empty
                    }
                }

                // NewsAPI — M&A focused query
                // Separate from the persona-driven query above, this
                // specifically targets acquisition/merger news from
                // financial sources to feed the M&A intelligence pipeline.
                group.addTask {
                    do {
                        let articles = try await NewsAPIClient.shared.fetchMAArticles()
                        return .newsAPI(articles)
                    } catch HermesError.apiKeyMissing {
                        // Same key as general NewsAPI — if missing, already logged above
                        return .empty
                    } catch {
                        os.Logger.content.warning("NewsAPI M&A fetch failed: \(error.localizedDescription)")
                        return .empty
                    }
                }

                // arXiv
                group.addTask {
                    do {
                        let entries = try await ArxivClient.shared.searchPapers(
                            categories: arxivCategoriesToUse,
                            keywords: keywords,
                            maxResults: min(maxItems, 20)
                        )
                        return .arxiv(entries)
                    } catch {
                        os.Logger.content.warning("arXiv fetch failed: \(error.localizedDescription)")
                        return .empty
                    }
                }

                // RSS feeds
                if !rssFeeds.isEmpty {
                    let feedsCopy = rssFeeds.map { (url: $0.url, sourceName: $0.sourceName) }
                    group.addTask {
                        let items = await RSSFeedClient.shared.fetchFeeds(feedsCopy)
                        return .rss(items)
                    }
                }

                // YouTube
                group.addTask {
                    do {
                        let videos = try await YouTubeAPIClient.shared.searchVideos(
                            keywords: keywords,
                            maxResults: min(maxItems, 10)
                        )
                        return .youtube(videos)
                    } catch HermesError.apiKeyMissing {
                        os.Logger.content.info("YouTube: skipped (no API key configured). Add a key in Settings → API Keys to enable.")
                        return .empty
                    } catch {
                        os.Logger.content.warning("YouTube fetch failed: \(error.localizedDescription)")
                        return .empty
                    }
                }

                // Podcasts
                if !podcastFeeds.isEmpty {
                    let feedsCopy = podcastFeeds.map { (url: $0.url, sourceName: $0.sourceName) }
                    let maxItemsCopy = podcastFeeds.map { ($0.sourceName, $0.maxItems) }
                    group.addTask {
                        let items = await RSSFeedClient.shared.fetchFeeds(feedsCopy)
                        var limited: [RSSItem] = []
                        let limitsBySource = Dictionary(uniqueKeysWithValues: maxItemsCopy)
                        let grouped = Dictionary(grouping: items, by: { $0.sourceName })
                        for (source, sourceItems) in grouped {
                            if let maxItems = limitsBySource[source] ?? nil {
                                let sorted = sourceItems.sorted { ($0.pubDate ?? .distantPast) > ($1.pubDate ?? .distantPast) }
                                limited.append(contentsOf: sorted.prefix(maxItems))
                            } else {
                                limited.append(contentsOf: sourceItems)
                            }
                        }
                        return .podcasts(limited)
                    }
                }

                // Collect all raw results
                var results: [RawSourceResult] = []
                for await result in group {
                    results.append(result)
                }
                return results
            }
        }.value

        // Normalize on @MainActor (fast, CPU-only — no I/O)
        var allItems: [ContentItem] = []
        for result in rawResults {
            switch result {
            case .newsAPI(let articles):
                allItems.append(contentsOf: normalizeNewsAPI(articles: articles))
            case .perigon(let articles):
                allItems.append(contentsOf: normalizePerigon(articles: articles))
            case .arxiv(let entries):
                allItems.append(contentsOf: normalizeArxiv(entries: entries))
            case .rss(let items):
                allItems.append(contentsOf: normalizeRSS(items: items))
            case .youtube(let videos):
                allItems.append(contentsOf: YouTubeSource.normalize(videos: videos))
            case .podcasts(let items):
                let normalizedPodcasts = normalizePodcasts(items: items)
                let relevantPodcasts = normalizedPodcasts.filter { item in
                    let aiScore = AIRelevanceScorer.score(
                        title: item.title,
                        excerpt: item.rawExcerpt,
                        source: item.sourceName
                    )
                    return aiScore >= AppConstants.Pipeline.podcastRelevanceThreshold
                }
                allItems.append(contentsOf: relevantPodcasts)
            case .empty:
                break
            }
        }

        return allItems
    }

    // MARK: - Single Market Data Fetch

    /// Fetches market data for a single symbol using a health-aware
    /// provider fallback chain.
    ///
    /// Tries providers in order: Finnhub → Alpha Vantage → Polygon.io,
    /// but skips any provider that is currently in cooldown (exceeded
    /// its consecutive failure threshold). This prevents the cascade
    /// pattern where every symbol wastes time on a known-bad provider
    /// before falling through.
    ///
    /// Each provider records its success/failure with `providerHealth`,
    /// enabling the system to self-heal: once a provider's cooldown
    /// expires, it is retried and restored on success.
    private func fetchMarketDataForSymbol(
        symbol: String,
        name: String,
        type: MarketDataType
    ) async -> MarketData? {
        // Capture provider availability on the main actor before
        // entering the detached task (providerHealth is @MainActor).
        let finnhubAvailable = providerHealth.isAvailable(.finnhub)
        let alphaVantageAvailable = providerHealth.isAvailable(.alphaVantage)
        let polygonAvailable = providerHealth.isAvailable(.polygon)

        // Sendable wrapper for market data result + provider outcome.
        // Allows the detached task to report which provider succeeded/failed.
        struct FetchOutcome: Sendable {
            let data: MarketData?
            let finnhubFailed: Bool
            let alphaVantageFailed: Bool
            let polygonFailed: Bool
            let succeededProvider: MarketDataProviderHealth.Provider?
        }

        // Shielded from cooperative cancellation so SwiftUI view-lifecycle
        // cancellation doesn't kill in-flight URLSession requests.
        let outcome: FetchOutcome = await Task.detached {
            var finnhubFailed = false
            var alphaVantageFailed = false
            var polygonFailed = false

            // Try Finnhub first (real-time) if available
            if finnhubAvailable {
                do {
                    let quote = try await FinnhubClient.shared.fetchQuote(symbol: symbol)
                    let data = FinnhubClient.shared.normalizeToMarketData(
                        quote: quote,
                        symbol: symbol,
                        name: name,
                        dataType: type
                    )
                    return FetchOutcome(
                        data: data,
                        finnhubFailed: false,
                        alphaVantageFailed: false,
                        polygonFailed: false,
                        succeededProvider: .finnhub
                    )
                } catch {
                    finnhubFailed = true
                    os.Logger.market.debug("Finnhub failed for \(symbol): \(error.localizedDescription)")
                }
            }

            // Fallback to Alpha Vantage if available
            if alphaVantageAvailable {
                do {
                    let quote = try await AlphaVantageClient.shared.fetchQuote(symbol: symbol)
                    let data = AlphaVantageClient.shared.normalizeToMarketData(
                        quote: quote,
                        name: name,
                        dataType: type
                    )
                    return FetchOutcome(
                        data: data,
                        finnhubFailed: finnhubFailed,
                        alphaVantageFailed: false,
                        polygonFailed: false,
                        succeededProvider: .alphaVantage
                    )
                } catch {
                    alphaVantageFailed = true
                    os.Logger.market.debug("Alpha Vantage failed for \(symbol): \(error.localizedDescription)")
                }
            }

            // Fallback to Polygon.io (previous close) if available
            if polygonAvailable {
                do {
                    let bar = try await PolygonAPIClient.shared.fetchPreviousClose(symbol: symbol)
                    let data = PolygonAPIClient.shared.normalizeToMarketData(
                        bar: bar,
                        symbol: symbol,
                        name: name,
                        dataType: type
                    )
                    return FetchOutcome(
                        data: data,
                        finnhubFailed: finnhubFailed,
                        alphaVantageFailed: alphaVantageFailed,
                        polygonFailed: false,
                        succeededProvider: .polygon
                    )
                } catch {
                    polygonFailed = true
                    os.Logger.market.warning("All available market sources failed for \(symbol): \(error.localizedDescription)")
                }
            }

            return FetchOutcome(
                data: nil,
                finnhubFailed: finnhubFailed,
                alphaVantageFailed: alphaVantageFailed,
                polygonFailed: polygonFailed,
                succeededProvider: nil
            )
        }.value

        // Update provider health on the main actor
        if outcome.finnhubFailed { providerHealth.recordFailure(for: .finnhub) }
        if outcome.alphaVantageFailed { providerHealth.recordFailure(for: .alphaVantage) }
        if outcome.polygonFailed { providerHealth.recordFailure(for: .polygon) }

        if let provider = outcome.succeededProvider {
            providerHealth.recordSuccess(for: provider)
        }

        return outcome.data
    }

    // MARK: - Normalization

    /// Normalizes NewsAPI articles into ContentItem models.
    private func normalizeNewsAPI(articles: [NewsAPIArticle]) -> [ContentItem] {
        articles.compactMap { article in
            guard let title = article.title, !title.isEmpty,
                  let urlString = article.url,
                  let url = URL(string: urlString) else {
                return nil
            }

            let sourceName = article.source.name ?? "Unknown"
            let tier = classifySource(name: sourceName)
            let excerpt = (article.description ?? article.content ?? "").htmlEntityDecoded

            return ContentItem(
                title: title.htmlEntityDecoded,
                sourceURL: url,
                sourceName: sourceName,
                sourceTier: tier,
                sourceCredibilityScore: credibilityScore(for: tier),
                author: article.author,
                publishedAt: parseISO8601Date(article.publishedAt) ?? .now,
                contentType: classifyContentType(title: title, excerpt: excerpt),
                rawExcerpt: String(excerpt.prefix(500)),
                rawContent: article.content,
                imageURL: article.urlToImage.flatMap { URL(string: $0) }
            )
        }
    }

    /// Normalizes Perigon articles into ContentItem models.
    ///
    /// Maps Perigon's enriched metadata (source name, sentiment, categories)
    /// into the ContentItem format. Perigon articles typically have higher
    /// metadata quality than NewsAPI, so source tier is assessed from the
    /// Perigon source domain/name.
    private func normalizePerigon(articles: [PerigonArticle]) -> [ContentItem] {
        articles.compactMap { article in
            guard !article.title.isEmpty,
                  let url = URL(string: article.url) else {
                return nil
            }

            let sourceName = article.source?.name ?? article.source?.domain ?? "Perigon"
            let tier = classifySource(name: sourceName)
            let excerpt = (article.description ?? article.content ?? "").htmlEntityDecoded

            return ContentItem(
                title: article.title.htmlEntityDecoded,
                sourceURL: url,
                sourceName: sourceName,
                sourceTier: tier,
                sourceCredibilityScore: credibilityScore(for: tier),
                author: article.authorsByline,
                publishedAt: parseISO8601Date(article.pubDate) ?? .now,
                contentType: classifyContentType(title: article.title, excerpt: excerpt),
                rawExcerpt: String(excerpt.prefix(500)),
                rawContent: article.content,
                imageURL: article.imageUrl.flatMap { URL(string: $0) }
            )
        }
    }

    /// Normalizes arXiv entries into ContentItem models.
    private func normalizeArxiv(entries: [ArxivEntry]) -> [ContentItem] {
        entries.compactMap { entry in
            guard let url = entry.abstractURL else { return nil }

            return ContentItem(
                title: entry.title.htmlEntityDecoded,
                sourceURL: url,
                sourceName: "arXiv",
                sourceTier: .emerging,
                sourceCredibilityScore: 75,
                author: entry.authors.prefix(3).joined(separator: ", "),
                publishedAt: entry.published,
                contentType: .research,
                rawExcerpt: String(entry.summary.htmlEntityDecoded.prefix(500)),
                rawContent: entry.summary
            )
        }
    }

    /// Normalizes RSS items into ContentItem models.
    private func normalizeRSS(items: [RSSItem]) -> [ContentItem] {
        items.compactMap { item in
            guard !item.title.isEmpty,
                  let url = URL(string: item.link) else {
                return nil
            }

            let tier = classifySource(name: item.sourceName)
            var contentType = classifyContentType(title: item.title, excerpt: item.description)

            // Opinion sources should be tagged as commentary,
            // but strategic content types take precedence — M&A,
            // earnings, and regulatory classification should not
            // be overwritten by source-level categorization.
            let opinionSources: Set<String> = [
                "Project Syndicate", "Brookings Institution", "Stratechery", "Benedict Evans"
            ]
            let strategicTypes: Set<ContentType> = [.maActivity, .earnings, .regulatory]
            if opinionSources.contains(item.sourceName) && !strategicTypes.contains(contentType) {
                contentType = .commentary
            }

            return ContentItem(
                title: item.title,
                sourceURL: url,
                sourceName: item.sourceName,
                sourceTier: tier,
                sourceCredibilityScore: credibilityScore(for: tier),
                author: item.author,
                publishedAt: item.pubDate ?? .now,
                contentType: contentType,
                rawExcerpt: String(item.description.prefix(500)),
                rawContent: nil,
                imageURL: item.imageURL.flatMap { URL(string: $0) }
            )
        }
    }

    // MARK: - Deduplication

    /// Deduplicates incoming items against the current batch and existing database items.
    ///
    /// **Within-batch dedup:** Removes items with duplicate URLs or near-identical
    /// titles to prevent the same article from appearing multiple times.
    ///
    /// **Existing-item upsert:** When an incoming item's URL matches a persisted item,
    /// the existing item's `ingestedAt` timestamp is refreshed. This keeps content
    /// "fresh" across pipeline runs without creating duplicates. The incoming item
    /// is excluded from the new-items array.
    private func deduplicate(
        items: [ContentItem],
        modelContext: ModelContext
    ) -> [ContentItem] {
        // Build URL → existing item lookup for upsert
        var existingByURL: [String: ContentItem] = [:]
        do {
            let descriptor = FetchDescriptor<ContentItem>()
            let existing = try modelContext.fetch(descriptor)
            for item in existing {
                existingByURL[item.sourceURL.absoluteString] = item
            }
        } catch {
            os.Logger.content.warning("Dedup fetch failed: \(error.localizedDescription)")
        }

        var seenURLs = Set<String>()
        var seenTitles = Set<String>()
        var deduped: [ContentItem] = []
        var refreshedCount = 0

        for item in items {
            let urlKey = item.sourceURL.absoluteString
            let titleKey = normalizeTitle(item.title)

            // Within-batch dedup: skip if URL or title already seen in this batch
            if seenURLs.contains(urlKey) || seenTitles.contains(titleKey) {
                continue
            }

            // Existing-item upsert: refresh metadata instead of creating a duplicate
            if let existingItem = existingByURL[urlKey] {
                existingItem.ingestedAt = .now
                refreshedCount += 1
                // Mark URL as seen but don't add to deduped (already in DB)
                seenURLs.insert(urlKey)
                seenTitles.insert(titleKey)
                continue
            }

            seenURLs.insert(urlKey)
            seenTitles.insert(titleKey)
            deduped.append(item)
        }

        if refreshedCount > 0 {
            os.Logger.content.info("Dedup: refreshed \(refreshedCount) existing items, \(deduped.count) new items")
        }

        return deduped
    }

    /// Aggressively normalizes a title for deduplication comparison.
    ///
    /// Strips punctuation, lowercases, collapses whitespace, and removes
    /// common stop words. This catches near-duplicates like:
    /// - "OpenAI Launches GPT-5" vs "OpenAI launches GPT-5 model"
    /// - "Google's New AI Chip" vs "Google's new AI chip."
    private func normalizeTitle(_ title: String) -> String {
        let stopWords: Set<String> = [
            "the", "a", "an", "is", "are", "was", "were", "be", "been",
            "has", "have", "had", "do", "does", "did", "will", "would",
            "could", "should", "may", "might", "can", "shall",
            "of", "in", "to", "for", "with", "on", "at", "from", "by",
            "and", "or", "but", "not", "no", "if", "then",
            "its", "it", "this", "that", "these", "those",
            "new", "says", "said", "report", "reports", "model",
        ]

        let lowered = title.lowercased()
        // Remove punctuation
        let cleaned = lowered.unicodeScalars
            .filter { CharacterSet.alphanumerics.union(.whitespaces).contains($0) }
            .reduce(into: "") { $0 += String($1) }
        // Split, remove stop words, rejoin
        let words = cleaned.split(separator: " ")
            .map(String.init)
            .filter { !stopWords.contains($0) && !$0.isEmpty }
        return words.joined(separator: " ")
    }

    // MARK: - Storage

    /// Persists new content items to SwiftData with retry on transient failures.
    ///
    /// Throws if persistence fails after all retry attempts, allowing callers
    /// to distinguish between "nothing to store" (returns 0) and
    /// "storage failed" (throws).
    ///
    /// - Parameters:
    ///   - items: Content items to persist.
    ///   - modelContext: The SwiftData context.
    /// - Returns: Number of items stored.
    /// - Throws: If `modelContext.save()` fails after retries.
    private func store(items: [ContentItem], modelContext: ModelContext) async throws -> Int {
        guard !items.isEmpty else { return 0 }

        for item in items {
            // Classify region if not already set
            if item.regionRaw == nil || item.regionRaw?.isEmpty == true {
                let region = ContentRegion.classify(
                    title: item.title,
                    excerpt: item.rawExcerpt,
                    source: item.sourceName
                )
                item.regionRaw = region.rawValue
            }
            modelContext.insert(item)
        }

        // Retry up to 2 additional times on transient save failures
        let maxAttempts = 3
        for attempt in 1...maxAttempts {
            do {
                try modelContext.save()
                return items.count
            } catch {
                os.Logger.persistence.warning("Content store attempt \(attempt)/\(maxAttempts) failed: \(error.localizedDescription)")
                if attempt < maxAttempts {
                    // Brief pause before retry (100ms) — non-blocking
                    try? await Task.sleep(for: .milliseconds(100))
                } else {
                    throw error
                }
            }
        }

        // Unreachable, but satisfies the compiler
        return 0
    }

    /// Upserts market data — updates if symbol exists, inserts if new.
    private func upsertMarketData(_ data: MarketData, modelContext: ModelContext) {
        let symbol = data.symbol
        let predicate = #Predicate<MarketData> { $0.symbol == symbol }

        do {
            let descriptor = FetchDescriptor<MarketData>(predicate: predicate)
            let existing = try modelContext.fetch(descriptor)

            if let existing = existing.first {
                existing.currentPrice = data.currentPrice
                existing.previousClose = data.previousClose
                existing.change = data.change
                existing.changePercent = data.changePercent
                existing.dayHigh = data.dayHigh
                existing.dayLow = data.dayLow
                existing.volume = data.volume
                existing.lastUpdated = .now
            } else {
                modelContext.insert(data)
            }
        } catch {
            os.Logger.persistence.warning("Market data upsert failed for \(symbol): \(error.localizedDescription)")
            modelContext.insert(data)
        }
    }

    // MARK: - Classification Helpers

    /// Classifies a source name into a credibility tier.
    private func classifySource(name: String) -> SourceTier {
        let premiumSources: Set<String> = [
            "Reuters", "Bloomberg", "Financial Times", "Wall Street Journal",
            "The Economist", "Associated Press", "BBC News", "CNBC",
            "The New York Times", "The Washington Post"
        ]
        let establishedSources: Set<String> = [
            "TechCrunch", "Ars Technica", "The Verge", "Wired",
            "MIT Technology Review", "The Information", "Axios",
            "Stratechery", "VentureBeat", "ZDNet"
        ]

        if premiumSources.contains(name) { return .premium }
        if establishedSources.contains(name) { return .established }
        if name.contains("arXiv") || name.contains("Substack") { return .emerging }
        return .established // Default to established for unknown sources
    }

    /// Maps tier to a numeric credibility score.
    private func credibilityScore(for tier: SourceTier) -> Int {
        switch tier {
        case .premium:     90
        case .established: 75
        case .emerging:    60
        case .social:      40
        }
    }

    /// Classifies content type from title and excerpt keywords.
    private func classifyContentType(title: String, excerpt: String) -> ContentType {
        let text = "\(title) \(excerpt)".lowercased()

        if text.contains("earnings") || text.contains("revenue") || text.contains("quarterly") {
            return .earnings
        }
        if text.contains("acqui") || text.contains("merger") || text.contains("buyout")
            || text.contains("takeover") || text.contains("m&a")
            || text.contains("spinoff") || text.contains("spin-off")
            || text.contains("divestiture") || text.contains("divest")
            || text.contains("consolidat") || text.contains("joint venture")
            || (text.contains("stake") && (text.contains("billion") || text.contains("million")))
            || (text.contains("deal") && (text.contains("billion") || text.contains("million")))
            || (text.contains("bid") && (text.contains("billion") || text.contains("million")))
            || (text.contains("purchase") && (text.contains("billion") || text.contains("million")))
            || (text.contains("buy") && (text.contains("billion") || text.contains("million")))
        {
            return .maActivity
        }
        if text.contains("regulat") || text.contains("sec ") || text.contains("compliance") || text.contains("antitrust") {
            return .regulatory
        }
        if text.contains("analysis") || text.contains("survey") || text.contains("forecast") {
            return .analysis
        }
        if text.contains("commentary") || text.contains("opinion") || text.contains("editorial") {
            return .commentary
        }
        if text.contains("research") || text.contains("paper") || text.contains("study") {
            return .tech  // Tech industry content mentioning research; genuine scholarly
                          // content is classified by source in normalizeArxiv() et al.
        }
        return .news
    }

    /// Parses an ISO 8601 date string.
    private func parseISO8601Date(_ string: String?) -> Date? {
        guard let string else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.date(from: string)
            ?? ISO8601DateFormatter().date(from: string)
    }

    // MARK: - Persona Extraction

    /// Extracts search keywords from the user's persona for API queries.
    private func extractSearchKeywords(from persona: UserPersona?) -> [String] {
        guard let persona else { return ["technology", "business", "finance"] }

        var keywords: [String] = []

        if let primary = persona.primaryIndustry {
            keywords.append(primary.sectorName)
            keywords.append(contentsOf: primary.subSectors.map(\.name))
        }

        for interest in persona.secondaryInterests {
            keywords.append(interest.sectorName)
        }

        // Ensure we have at least some keywords
        if keywords.isEmpty {
            keywords = ["technology", "business", "finance"]
        }

        return keywords
    }

    /// Extracts arXiv categories from the user's persona.
    ///
    /// Maps the user's primary industry sector to relevant arXiv categories.
    /// Falls back to general AI/ML categories when no persona is available.
    private func extractArxivCategories(from persona: UserPersona?) -> [String] {
        guard let persona,
              let primary = persona.primaryIndustry else {
            return ["cs.AI", "cs.CL", "cs.LG", "cs.CV", "stat.ML"]
        }

        // Map sector names to relevant arXiv categories
        let sectorCategories: [String: [String]] = [
            "Artificial Intelligence & Machine Learning": ["cs.AI", "cs.LG", "cs.CL", "cs.CV", "cs.MA", "stat.ML"],
            "Cloud & Infrastructure": ["cs.DC", "cs.NI", "cs.AI", "cs.LG"],
            "Cybersecurity": ["cs.CR", "cs.AI", "cs.LG"],
            "Developer Tools & DevOps": ["cs.SE", "cs.PL", "cs.AI", "cs.LG"],
            "Fintech & Digital Banking": ["q-fin.GN", "q-fin.CP", "cs.AI", "cs.LG", "econ.GN"],
            "HealthTech & BioTech": ["cs.AI", "cs.LG", "q-bio.QM", "stat.ML"],
            "Robotics & Autonomous Systems": ["cs.RO", "cs.AI", "cs.CV", "cs.LG"],
            "Quantum Computing": ["quant-ph", "cs.AI", "cs.LG"],
            "Enterprise SaaS": ["cs.AI", "cs.SE", "cs.LG"],
            "E-Commerce & Retail Tech": ["cs.AI", "cs.IR", "cs.LG", "econ.GN"],
            "Semiconductors & Hardware": ["cs.AR", "cs.AI", "cs.LG"],
            "Climate & Clean Tech": ["cs.AI", "cs.LG", "physics.ao-ph"],
        ]

        if let categories = sectorCategories[primary.sectorName], !categories.isEmpty {
            return categories
        }

        // Default AI/ML categories for unmapped sectors
        return ["cs.AI", "cs.CL", "cs.LG", "cs.CV", "stat.ML"]
    }

    // MARK: - Pre-enrichment

    /// Pre-enriches the top N most recent articles in the background.
    ///
    /// Called after pipeline completion to warm up enrichment cache.
    /// Non-blocking — runs at utility priority and doesn't affect UI.
    ///
    /// - Parameters:
    ///   - count: Number of top articles to pre-enrich.
    ///   - modelContext: The SwiftData context for fetching articles.
    private func preEnrichTopArticles(count: Int, modelContext: ModelContext) async {
        do {
            // Fetch most recent articles for pre-enrichment
            var descriptor = FetchDescriptor<ContentItem>()
            descriptor.sortBy = [SortDescriptor(\.publishedAt, order: .reverse)]
            descriptor.fetchLimit = count

            let topArticles = try modelContext.fetch(descriptor)

            os.Logger.content.info("Pre-enriching \(topArticles.count) top articles")

            // Pre-enrich each article
            for article in topArticles {
                do {
                    // Only enrich if not already cached
                    if article.enrichment == nil {
                        _ = try await ContentEnricher.shared.enrich(
                            item: article,
                            persona: nil,
                            depth: .standard,
                            modelContext: modelContext
                        )
                        // Small delay to avoid overwhelming the AI service
                        try await Task.sleep(nanoseconds: 100_000_000) // 0.1 seconds
                    }
                } catch {
                    os.Logger.content.debug("Pre-enrichment skipped for \(article.title): \(error.localizedDescription)")
                }
            }

            os.Logger.content.info("Pre-enrichment complete")
        } catch {
            os.Logger.content.warning("Pre-enrichment fetch failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Persona Extraction

    /// Extracts RSS feed URLs from the user's persona/defaults.
    private func extractRSSFeeds(from persona: UserPersona?) -> [(url: URL, sourceName: String)] {
        // Expanded tech/business feeds with diverse, high-quality AI-focused sources.
        // In a production system, these would be configured per industry preset.
        let defaults: [(String, String)] = [
            // Core tech news (high-quality, established)
            ("https://feeds.bbci.co.uk/news/business/rss.xml", "BBC Business"),
            ("https://techcrunch.com/feed/", "TechCrunch"),
            ("https://arstechnica.com/feed/", "Ars Technica"),
            ("https://www.theverge.com/rss/index.xml", "The Verge"),
            ("https://www.wired.com/feed/rss", "Wired"),

            // AI and ML focused
            ("https://www.technologyreview.com/feed/", "MIT Technology Review"),
            ("https://venturebeat.com/feed/", "VentureBeat"),
            ("https://simonwillison.net/atom/everything/", "Simon Willison"),

            // Opinion & Editorial sources
            ("https://www.project-syndicate.org/rss", "Project Syndicate"),
            ("https://www.brookings.edu/feeds/rss/research/", "Brookings Institution"),
            ("https://stratechery.com/feed/", "Stratechery"),
            ("https://www.ben-evans.com/benedictevans?format=rss", "Benedict Evans"),
        ]

        return defaults.compactMap { urlString, name in
            guard let url = URL(string: urlString) else { return nil }
            return (url: url, sourceName: name)
        }
    }

    /// Extracts podcast RSS feed URLs for AI-relevant content.
    ///
    /// Feeds with `maxItems` set will be truncated to the most recent N episodes
    /// after parsing, preventing enormous archives from overloading the pipeline.
    private func extractPodcastFeeds() -> [(url: URL, sourceName: String, maxItems: Int?)] {
        let podcastFeeds: [(String, String, Int?)] = [
            ("https://lexfridman.com/feed/podcast/", "Lex Fridman Podcast", 20),
            ("https://feeds.simplecast.com/l2i9YnTd", "Hard Fork", nil),
            ("https://rss2.flightcast.com/xmsftuzjjykcmqwolaqn6mdn", "Diary of a CEO", nil),
            ("https://changelog.com/practicalai/feed", "Practical AI", nil),
        ]

        return podcastFeeds.compactMap { urlString, name, maxItems in
            guard let url = URL(string: urlString) else { return nil }
            return (url: url, sourceName: name, maxItems: maxItems)
        }
    }

    /// Normalizes podcast RSS items into ContentItem models with podcast content type.
    private func normalizePodcasts(items: [RSSItem]) -> [ContentItem] {
        items.compactMap { item in
            guard !item.title.isEmpty,
                  let url = URL(string: item.link) else {
                return nil
            }

            let tier = classifySource(name: item.sourceName)

            return ContentItem(
                title: item.title.htmlEntityDecoded,
                sourceURL: url,
                sourceName: item.sourceName,
                sourceTier: tier,
                sourceCredibilityScore: credibilityScore(for: tier),
                author: item.author,
                publishedAt: item.pubDate ?? .now,
                contentType: .podcast,
                rawExcerpt: String(item.description.prefix(500)),
                rawContent: nil,
                imageURL: item.imageURL.flatMap { URL(string: $0) }
            )
        }
    }
}
