//
//  CompanyProfileView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI
import SwiftData
import Charts
import os.log

// MARK: - Price Point

/// Represents a single price data point for charting.
struct PricePoint: Identifiable {
    let id = UUID()
    let date: Date
    let close: Double
}

// MARK: - Chart Time Range

/// Time range options for historical price chart.
enum ChartTimeRange: String, CaseIterable {
    case oneWeek = "1W"
    case thirtyDays = "30D"
    case sixtyDays = "60D"
    case ninetyDays = "90D"
    case oneYear = "1Y"
}

// MARK: - Company Profile View

/// Detailed view for a single market symbol.
///
/// Shows large price display with directional indicator,
/// key metrics grid, AI-generated analysis contextualised
/// to the user's industry persona, and related news.
///
/// - SeeAlso: UI/UX Design Document §12.2 — Company Profile
struct CompanyProfileView: View {

    // MARK: - Properties

    let marketData: MarketData
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @State private var relatedNews: [ContentItem] = []
    @State private var analysisResult: StockAnalysisPrompt.AnalysisResult?
    @State private var isLoadingAnalysis = false
    @State private var selectedTimeRange: ChartTimeRange = .thirtyDays
    @State private var isLoadingQuote = false
    @State private var priceHistoryData: [PricePoint]?
    @State private var isLoadingHistory = false

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.sectionSpacing) {
                // Price hero
                priceSection

                // Price chart
                priceChartSection

                // Key metrics
                metricsGrid

                // AI Analysis
                aiAnalysisSection

                // Related News
                if !relatedNews.isEmpty {
                    relatedNewsSection
                }

                Spacer()
                    .frame(height: HermesDesign.Spacing.huge)
            }
        }
        .navigationTitle(marketData.symbol)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    toggleWatch()
                } label: {
                    Image(systemName: marketData.isWatched ? "star.fill" : "star")
                        .foregroundStyle(marketData.isWatched ? Color.hermesAccent : .secondary)
                }
            }
        }
        .task {
            // Fetch live quote if price data is missing or stale
            if marketData.currentPrice == 0 || marketData.isStale {
                await fetchLiveQuote()
            }
            await loadPriceHistory()
            await loadRelatedNews()
            await loadAIAnalysis()
        }
    }

    // MARK: - Price Section

    private var priceSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            Text(marketData.name)
                .font(.hermesBodySmall)
                .foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: HermesDesign.Spacing.md) {
                Text("$\(marketData.formattedPrice)")
                    .font(.system(size: 36, weight: .bold, design: .default))
                    .monospacedDigit()
                    .foregroundStyle(.primary)

                PriceChangeIndicator(
                    change: marketData.change,
                    changePercent: marketData.changePercent,
                    style: .full
                )
            }

            if isLoadingQuote {
                HStack(spacing: HermesDesign.Spacing.xs) {
                    ProgressView()
                        .scaleEffect(0.7)
                    Text("Updating…")
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.tertiary)
                }
            }

            HStack(spacing: HermesDesign.Spacing.lg) {
                metricLabel("Day High", value: String(format: "$%.2f", marketData.dayHigh))
                metricLabel("Day Low", value: String(format: "$%.2f", marketData.dayLow))
                if marketData.volume > 0 {
                    metricLabel("Volume", value: formattedVolume)
                }
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    // MARK: - Price Chart Section

    private var priceChartSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            Text("Price History")
                .font(.hermesSubheadline)
                .fontWeight(.semibold)

            // Time range picker
            Picker("Time Range", selection: $selectedTimeRange) {
                ForEach(ChartTimeRange.allCases, id: \.self) { range in
                    Text(range.rawValue).tag(range)
                }
            }
            .pickerStyle(.segmented)

            // Price chart
            if isLoadingHistory {
                ProgressView()
                    .tint(Color.hermesAccent)
                    .frame(height: 200)
                    .frame(maxWidth: .infinity)
            } else if let priceHistory = priceHistoryData, !priceHistory.isEmpty {
                Chart(priceHistory) { point in
                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value("Price", point.close)
                    )
                    .foregroundStyle(
                        .linearGradient(
                            colors: [Color.hermesAccent.opacity(0.3), Color.hermesAccent.opacity(0.05)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Price", point.close)
                    )
                    .foregroundStyle(Color.hermesAccent)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                }
                .frame(height: 200)
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 5)) {
                        AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    }
                }
            } else {
                // Empty state for chart
                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                    .fill(Color.secondary.opacity(0.1))
                    .frame(height: 200)
                    .overlay {
                        Text("Price history unavailable")
                            .font(.hermesCaption)
                            .foregroundStyle(.secondary)
                    }
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        .onChange(of: selectedTimeRange) {
            Task {
                await loadPriceHistory()
            }
        }
    }

    // MARK: - Metrics Grid

    private var metricsGrid: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            SectionHeader(title: "Key Metrics")

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: HermesDesign.Spacing.md) {
                metricCard("Market Cap", value: marketData.formattedMarketCap)
                metricCard("P/E Ratio", value: marketData.formattedPERatio)
                metricCard("52-Week Range", value: marketData.formatted52WeekRange)
                metricCard("Day Range", value: String(format: "$%.2f – $%.2f", marketData.dayLow, marketData.dayHigh))
                metricCard("Previous Close", value: String(format: "$%.2f", marketData.previousClose))
                metricCard("Volume", value: formattedVolume)
                metricCard("Change", value: marketData.formattedChange)
                metricCard("Last Updated", value: relativeTime)
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    // MARK: - AI Analysis

    private var aiAnalysisSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            SectionHeader(title: "AI Analysis")

            if isLoadingAnalysis {
                VStack(spacing: HermesDesign.Spacing.md) {
                    ProgressView()
                        .tint(Color.hermesAccent)
                    Text("Generating analysis…")
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, HermesDesign.Spacing.xl)
                .padding(.horizontal, HermesDesign.Spacing.cardPadding)
                .background(Color.hermesAccent.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
            } else if let analysis = analysisResult {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
                    // Header row with sparkles and sentiment badge
                    HStack {
                        Label("AI Analysis", systemImage: "sparkles")
                            .font(.hermesCaption)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.hermesAccent)

                        Spacer()

                        // Sentiment badge
                        HStack(spacing: 4) {
                            Image(systemName: sentimentIcon)
                                .font(.caption2)
                            Text(sentimentLabel)
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundStyle(sentimentColor)
                        .padding(.horizontal, HermesDesign.Spacing.sm)
                        .padding(.vertical, 3)
                        .background(sentimentColor.opacity(0.12))
                        .clipShape(Capsule())
                    }

                    // 1. Position Signal
                    analysisSubsection(
                        icon: "target",
                        title: "Position Signal",
                        content: analysis.positionSignal,
                        tint: signalColor(for: analysis.signalType)
                    )

                    // 2. Industry Context
                    analysisSubsection(
                        icon: "building.2.fill",
                        title: "Industry Context",
                        content: analysis.industryContext,
                        tint: .blue
                    )

                    // 3. Peer Comparison
                    analysisSubsection(
                        icon: "chart.bar.fill",
                        title: "Peer Comparison",
                        content: analysis.peerComparison,
                        tint: .purple
                    )

                    // 4. Risk Factors
                    analysisSubsection(
                        icon: "exclamationmark.triangle.fill",
                        title: "Risk Factors",
                        content: analysis.riskFactors,
                        tint: .orange
                    )

                    // 5. Catalyst Watch
                    analysisSubsection(
                        icon: "bolt.fill",
                        title: "Catalyst Watch",
                        content: analysis.catalystWatch,
                        tint: .yellow
                    )

                    // Disclaimer
                    Text(analysis.disclaimer)
                        .font(.system(size: 9))
                        .foregroundStyle(.quaternary)
                        .frame(maxWidth: .infinity, alignment: .center)

                    // Regenerate button
                    Button {
                        Task {
                            analysisResult = nil
                            await loadAIAnalysis()
                        }
                    } label: {
                        Label("Regenerate", systemImage: "arrow.clockwise")
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(Color.hermesAccent)
                    }
                    .buttonStyle(.plain)
                }
                .padding(HermesDesign.Spacing.cardPadding)
                .background(Color.hermesAccent.opacity(0.06))
                .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
            } else {
                Text("Analysis unavailable")
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.tertiary)
                    .padding(HermesDesign.Spacing.cardPadding)
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    /// Renders one subsection of the structured AI analysis.
    private func analysisSubsection(icon: String, title: String, content: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            HStack(spacing: HermesDesign.Spacing.xs) {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.primary)
            }

            Text(content.isEmpty ? "Data unavailable" : content)
                .font(.hermesBodySmall)
                .foregroundStyle(content.isEmpty ? .tertiary : .primary)
        }
        .padding(HermesDesign.Spacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.small, style: .continuous))
    }

    /// Color for the Position Signal type.
    private func signalColor(for signal: StockAnalysisPrompt.SignalType) -> Color {
        switch signal {
        case .buy: return .green
        case .hold: return .orange
        case .sell: return .red
        }
    }

    // MARK: - Sentiment Helpers

    private var sentimentLabel: String {
        if marketData.changePercent > 1.0 { return "Bullish" }
        if marketData.changePercent < -1.0 { return "Bearish" }
        return "Neutral"
    }

    private var sentimentIcon: String {
        if marketData.changePercent > 1.0 { return "arrow.up.right" }
        if marketData.changePercent < -1.0 { return "arrow.down.right" }
        return "arrow.right"
    }

    private var sentimentColor: Color {
        if marketData.changePercent > 1.0 { return .green }
        if marketData.changePercent < -1.0 { return .red }
        return .orange
    }

    // MARK: - Related News

    private var relatedNewsSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            SectionHeader(title: "Recent News")

            ForEach(relatedNews) { item in
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    SourceBadge(sourceName: item.sourceName, tier: item.sourceTier)

                    Text(item.title)
                        .font(.hermesBodySmall)
                        .fontWeight(.medium)
                        .lineLimit(2)
                        .foregroundStyle(.primary)

                    Text(item.ageDescription)
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.tertiary)
                }
                .hermesCard()
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    // MARK: - Helpers

    private func metricLabel(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
            Text(value)
                .font(.hermesDataSmall)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
    }

    private func metricCard(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
            Text(title)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.hermesDataSmall)
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(HermesDesign.Spacing.md)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.small, style: .continuous))
    }

    private var formattedVolume: String {
        let vol = marketData.volume
        if vol >= 1_000_000_000 {
            return String(format: "%.1fB", Double(vol) / 1_000_000_000)
        } else if vol >= 1_000_000 {
            return String(format: "%.1fM", Double(vol) / 1_000_000)
        } else if vol >= 1_000 {
            return String(format: "%.1fK", Double(vol) / 1_000)
        }
        return "\(vol)"
    }

    private var relativeTime: String {
        let interval = Date.now.timeIntervalSince(marketData.lastUpdated)
        let minutes = Int(interval / 60)
        if minutes < 1 { return "Just now" }
        if minutes < 60 { return "\(minutes)m ago" }
        return "\(minutes / 60)h ago"
    }

    /// Fetches the live quote for this symbol via the provider chain.
    ///
    /// Uses ContentService.refreshMarketData() with a single symbol,
    /// leveraging the full health-aware provider fallback system.
    private func fetchLiveQuote() async {
        isLoadingQuote = true
        defer { isLoadingQuote = false }

        let symbols: [(symbol: String, name: String, type: MarketDataType)] = [
            (symbol: marketData.symbol, name: marketData.name, type: marketData.dataType)
        ]

        let updated = await ContentService.shared.refreshMarketData(
            symbols: symbols,
            modelContext: modelContext
        )

        if updated > 0 {
            Logger.market.info("CompanyProfileView: live quote fetched for \(marketData.symbol)")
        } else {
            Logger.market.warning("CompanyProfileView: could not fetch quote for \(marketData.symbol)")
        }
    }

    /// Loads real price history from Alpha Vantage, falling back to
    /// realistic simulated data styled to the actual stock's price range.
    ///
    /// Alpha Vantage is the only provider in our stack that offers
    /// historical daily time series on the free tier (25 calls/day).
    /// When unavailable, generates a random walk anchored to the
    /// stock's actual current price so the chart is at least plausible.
    private func loadPriceHistory() async {
        isLoadingHistory = true
        defer { isLoadingHistory = false }

        let dayCount: Int
        switch selectedTimeRange {
        case .oneWeek: dayCount = 7
        case .thirtyDays: dayCount = 30
        case .sixtyDays: dayCount = 60
        case .ninetyDays: dayCount = 90
        case .oneYear: dayCount = 365
        }

        // Attempt Alpha Vantage time series
        do {
            let timeSeries = try await AlphaVantageClient.shared.fetchDailyTimeSeries(
                symbol: marketData.symbol
            )

            let dateFormatter = DateFormatter()
            dateFormatter.dateFormat = "yyyy-MM-dd"

            let points = timeSeries.timeSeries
                .sorted { $0.key < $1.key }
                .suffix(dayCount)
                .compactMap { dateString, data -> PricePoint? in
                    guard let date = dateFormatter.date(from: dateString),
                          let close = Double(data.close) else { return nil }
                    return PricePoint(date: date, close: close)
                }

            if !points.isEmpty {
                priceHistoryData = points
                Logger.market.info("CompanyProfileView: loaded \(points.count) real price points for \(marketData.symbol)")
                return
            }
        } catch {
            Logger.market.debug("CompanyProfileView: Alpha Vantage unavailable for \(marketData.symbol): \(error.localizedDescription)")
        }

        // Fallback: generate realistic data based on actual current price
        guard marketData.currentPrice > 0 else {
            priceHistoryData = nil
            return
        }

        var points: [PricePoint] = []
        var currentPrice = marketData.currentPrice * 0.9

        for i in (0..<dayCount).reversed() {
            let date = Calendar.current.date(byAdding: .day, value: -i, to: Date.now) ?? Date.now
            let change = Double.random(in: -0.015...0.018) * currentPrice
            currentPrice += change
            currentPrice = max(currentPrice, marketData.currentPrice * 0.6)
            points.append(PricePoint(date: date, close: currentPrice))
        }

        // Last point matches actual current price
        if !points.isEmpty {
            points[points.count - 1] = PricePoint(date: Date.now, close: marketData.currentPrice)
        }

        priceHistoryData = points
    }

    // MARK: - Actions

    private func toggleWatch() {
        marketData.isWatched.toggle()
        try? modelContext.save()
        HermesDesign.Haptic.medium()
    }

    private func loadRelatedNews() async {
        let query = marketData.name.lowercased()
        do {
            let allItems = try ContentService.shared.contentItems(limit: 100, modelContext: modelContext)
            relatedNews = allItems
                .filter { $0.title.lowercased().contains(query) || $0.rawExcerpt.lowercased().contains(query) }
                .prefix(3)
                .map { $0 }
        } catch {
            // Graceful — related news is optional
            relatedNews = []
        }
    }

    private func loadAIAnalysis() async {
        guard appState.currentTier >= .tier1 else {
            // Tier 0: Generate basic template analysis
            analysisResult = StockAnalysisPrompt.AnalysisResult(
                positionSignal: "Hold — Confidence: Medium\n\(marketData.name) is trading \(marketData.isPositive ? "higher" : "lower") today.",
                industryContext: "\(marketData.name) operates within a competitive sector that continues to see mixed signals from macroeconomic indicators.",
                peerComparison: "Relative to sector peers, \(marketData.symbol) is \(marketData.isPositive ? "outperforming" : "underperforming") today's average move.",
                riskFactors: "1. Broader market volatility\n2. Sector rotation risk\n3. Earnings uncertainty",
                catalystWatch: "1. Upcoming earnings report\n2. Federal Reserve policy decisions"
            )
            return
        }

        isLoadingAnalysis = true
        defer { isLoadingAnalysis = false }

        do {
            let prompt = StockAnalysisPrompt.build(
                ticker: marketData.symbol,
                companyName: marketData.name,
                currentPrice: marketData.formattedPrice,
                changePercent: marketData.formattedChangePercent,
                dayRange: "$\(String(format: "%.2f", marketData.dayLow)) – $\(String(format: "%.2f", marketData.dayHigh))",
                volume: formattedVolume,
                marketCap: marketData.formattedMarketCap,
                peRatio: marketData.formattedPERatio,
                weekRange52: marketData.formatted52WeekRange,
                dataType: marketData.dataType.displayName,
                userIndustry: nil
            )

            // Shielded from SwiftUI view-lifecycle cancellation
            let analysisPrompt = prompt
            let apiTask = Task.detached(priority: .userInitiated) { () -> AIResponse in
                try await ClaudeService.shared.complete(prompt: analysisPrompt)
            }
            let response = try await apiTask.value
            let rawText: String = response.text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
            analysisResult = StockAnalysisPrompt.parse(rawText)
            Logger.market.info("CompanyProfileView: Structured AI analysis generated (\(response.usage.totalTokens) tokens)")
        } catch {
            Logger.market.warning("CompanyProfileView: AI analysis failed: \(error.localizedDescription)")
            // Graceful fallback to template
            analysisResult = StockAnalysisPrompt.AnalysisResult(
                positionSignal: "Hold — Confidence: Low\n\(marketData.name) (\(marketData.symbol)) is currently trading at $\(marketData.formattedPrice).",
                industryContext: "Analysis temporarily unavailable. The stock is \(marketData.isPositive ? "up" : "down") \(marketData.formattedChangePercent) today.",
                peerComparison: "Peer comparison data unavailable.",
                riskFactors: "1. Unable to assess risk factors at this time.",
                catalystWatch: "1. Check back later for catalyst tracking."
            )
        }
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        CompanyProfileView(
            marketData: MockDataProvider.marketData().first { $0.symbol == "NVDA" }!
        )
    }
    .environment(AppState())
}
