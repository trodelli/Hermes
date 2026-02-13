//
//  MockDataProvider.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Foundation
import os.log

// MARK: - Mock Data Provider

/// Provides realistic static content for offline development,
/// SwiftUI previews, and testing.
///
/// **Usage policy:** Mock data should only be served when:
/// - No API keys are configured (Tier 0)
/// - Running in SwiftUI Preview mode
/// - Explicitly requested for unit/integration tests
///
/// The `guardUsage()` method logs a diagnostic warning whenever
/// mock data is served outside of Preview mode. This helps trace
/// unintended fallback paths at Tier 1+ where live data should be
/// used instead.
///
/// Usage:
/// ```swift
/// let items = MockDataProvider.contentItems()
/// let market = MockDataProvider.marketData()
/// let enrichment = MockDataProvider.enrichmentData()
/// ```
enum MockDataProvider {

    // MARK: - Environment Detection

    private static let log = Logger(subsystem: "theway.ink.Hermes", category: "mock-data")

    /// Whether we are running inside a SwiftUI Preview canvas.
    static var isPreviewEnvironment: Bool {
        ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"
    }

    /// Whether we are running inside a unit/integration test host.
    static var isTestEnvironment: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    /// Logs a diagnostic warning when mock data is served
    /// outside of Preview or Test environments.
    ///
    /// Call this at the top of each public data method so that
    /// inappropriate mock usage surfaces immediately in the console.
    private static func guardUsage(caller: String = #function) {
        guard !isPreviewEnvironment, !isTestEnvironment else { return }
        log.warning(
            "MockDataProvider.\(caller) called outside of Preview/Test environment. Ensure this is intentional (Tier 0 fallback)."
        )
    }

    // MARK: - Content Items

    /// Generates an array of realistic mock `ContentItem` models.
    ///
    /// Covers all content types (news, analysis, research, etc.)
    /// with varied source tiers and timestamps.
    ///
    /// - Parameter count: Number of items to generate (default 15).
    /// - Returns: Array of mock `ContentItem` instances.
    static func contentItems(count: Int = 15) -> [ContentItem] {
        guardUsage()
        let templates = contentTemplates()
        var items: [ContentItem] = []

        for i in 0..<min(count, templates.count) {
            let template = templates[i]
            guard let sourceURL = URL(string: template.url) else {
                Logger.content.warning("MockDataProvider: Invalid URL in template: \(template.url)")
                continue
            }
            let item = ContentItem(
                title: template.title,
                sourceURL: sourceURL,
                sourceName: template.source,
                sourceTier: template.tier,
                sourceCredibilityScore: template.credibility,
                author: template.author,
                publishedAt: Date.now.addingTimeInterval(-Double(i) * 3600),
                contentType: template.type,
                rawExcerpt: template.excerpt,
                rawContent: template.content,
                imageURL: nil
            )
            // Classify region from content
            item.region = ContentRegion.classify(
                title: template.title,
                excerpt: template.excerpt,
                source: template.source
            )
            items.append(item)
        }

        return items
    }

    // MARK: - Market Data

    /// Generates an array of realistic mock `MarketData` models.
    ///
    /// Includes major indexes (S&P 500, NASDAQ, Dow Jones)
    /// and representative tech/finance stocks.
    static func marketData() -> [MarketData] {
        guardUsage()
        // Regional Indexes
        let indexes: [MarketData] = [
            MarketData(
                symbol: "SPY", name: "S&P 500 ETF", dataType: .index,
                currentPrice: 5234.18, previousClose: 5198.72,
                change: 35.46, changePercent: 0.68,
                dayHigh: 5241.55, dayLow: 5195.30,
                volume: 82_450_000,
                region: .americas, isWatched: true
            ),
            MarketData(
                symbol: "QQQ", name: "NASDAQ-100 ETF", dataType: .index,
                currentPrice: 18_472.35, previousClose: 18_389.12,
                change: 83.23, changePercent: 0.45,
                dayHigh: 18_501.80, dayLow: 18_350.25,
                volume: 48_230_000,
                region: .americas, isWatched: true
            ),
            MarketData(
                symbol: "DJI", name: "Dow Jones Industrial", dataType: .index,
                currentPrice: 39_872.50, previousClose: 39_650.10,
                change: 222.40, changePercent: 0.56,
                dayHigh: 39_920.00, dayLow: 39_580.30,
                volume: 38_100_000,
                region: .americas
            ),
            MarketData(
                symbol: "DAX", name: "DAX 40", dataType: .index,
                currentPrice: 18_135.20, previousClose: 18_012.45,
                change: 122.75, changePercent: 0.68,
                dayHigh: 18_180.00, dayLow: 17_985.50,
                volume: 12_400_000,
                region: .europe
            ),
            MarketData(
                symbol: "FTSE", name: "FTSE 100", dataType: .index,
                currentPrice: 7_892.30, previousClose: 7_845.10,
                change: 47.20, changePercent: 0.60,
                dayHigh: 7_910.50, dayLow: 7_830.00,
                volume: 8_500_000,
                region: .europe
            ),
            MarketData(
                symbol: "NKY", name: "Nikkei 225", dataType: .index,
                currentPrice: 38_745.80, previousClose: 38_420.15,
                change: 325.65, changePercent: 0.85,
                dayHigh: 38_890.00, dayLow: 38_350.20,
                volume: 15_200_000,
                region: .asiaPacific
            ),
            MarketData(
                symbol: "HSI", name: "Hang Seng Index", dataType: .index,
                currentPrice: 17_245.60, previousClose: 17_110.30,
                change: 135.30, changePercent: 0.79,
                dayHigh: 17_320.00, dayLow: 17_050.40,
                volume: 9_800_000,
                region: .asiaPacific
            ),
        ]

        // AI & Tech Company Universe
        let stocks: [MarketData] = [
            MarketData(
                symbol: "AAPL", name: "Apple Inc.", dataType: .stock,
                currentPrice: 248.76, previousClose: 245.12,
                change: 3.64, changePercent: 1.49,
                dayHigh: 250.10, dayLow: 244.80,
                volume: 54_120_000,
                marketCap: 3_180_000, peRatio: 33.2,
                week52High: 260.10, week52Low: 168.50,
                isWatched: true
            ),
            MarketData(
                symbol: "MSFT", name: "Microsoft Corp.", dataType: .stock,
                currentPrice: 422.35, previousClose: 418.90,
                change: 3.45, changePercent: 0.82,
                dayHigh: 424.10, dayLow: 417.50,
                volume: 28_340_000,
                marketCap: 3_150_000, peRatio: 36.8,
                week52High: 430.82, week52Low: 332.15,
                isWatched: true
            ),
            MarketData(
                symbol: "NVDA", name: "NVIDIA Corp.", dataType: .stock,
                currentPrice: 875.40, previousClose: 862.15,
                change: 13.25, changePercent: 1.54,
                dayHigh: 882.30, dayLow: 858.70,
                volume: 42_560_000,
                marketCap: 2_160_000, peRatio: 72.5,
                week52High: 920.00, week52Low: 475.20,
                isWatched: true
            ),
            MarketData(
                symbol: "GOOGL", name: "Alphabet Inc.", dataType: .stock,
                currentPrice: 178.92, previousClose: 176.45,
                change: 2.47, changePercent: 1.40,
                dayHigh: 179.85, dayLow: 175.90,
                volume: 22_810_000,
                marketCap: 2_220_000, peRatio: 24.1,
                week52High: 185.30, week52Low: 128.80
            ),
            MarketData(
                symbol: "META", name: "Meta Platforms", dataType: .stock,
                currentPrice: 612.40, previousClose: 605.80,
                change: 6.60, changePercent: 1.09,
                dayHigh: 615.20, dayLow: 602.30,
                volume: 18_900_000,
                marketCap: 1_560_000, peRatio: 28.9,
                week52High: 620.50, week52Low: 390.10
            ),
            MarketData(
                symbol: "AMZN", name: "Amazon.com", dataType: .stock,
                currentPrice: 208.15, previousClose: 205.80,
                change: 2.35, changePercent: 1.14,
                dayHigh: 209.40, dayLow: 204.50,
                volume: 35_200_000,
                marketCap: 2_180_000, peRatio: 58.3,
                week52High: 215.90, week52Low: 151.60
            ),
            MarketData(
                symbol: "AMD", name: "Advanced Micro Devices", dataType: .stock,
                currentPrice: 182.30, previousClose: 178.65,
                change: 3.65, changePercent: 2.04,
                dayHigh: 184.10, dayLow: 177.20,
                volume: 28_400_000,
                marketCap: 295_000, peRatio: 44.2,
                week52High: 195.80, week52Low: 116.40
            ),
            MarketData(
                symbol: "TSM", name: "Taiwan Semiconductor", dataType: .stock,
                currentPrice: 168.45, previousClose: 165.20,
                change: 3.25, changePercent: 1.97,
                dayHigh: 170.10, dayLow: 164.80,
                volume: 14_600_000,
                marketCap: 870_000, peRatio: 29.8,
                week52High: 175.20, week52Low: 98.50
            ),
            MarketData(
                symbol: "ASML", name: "ASML Holding", dataType: .stock,
                currentPrice: 912.50, previousClose: 905.30,
                change: 7.20, changePercent: 0.80,
                dayHigh: 918.40, dayLow: 900.10,
                volume: 3_200_000,
                marketCap: 359_000, peRatio: 42.1,
                week52High: 950.00, week52Low: 615.80
            ),
            MarketData(
                symbol: "AVGO", name: "Broadcom Inc.", dataType: .stock,
                currentPrice: 1_420.80, previousClose: 1_405.30,
                change: 15.50, changePercent: 1.10,
                dayHigh: 1_430.00, dayLow: 1_398.60,
                volume: 6_100_000,
                marketCap: 665_000, peRatio: 35.6,
                week52High: 1_460.00, week52Low: 890.20
            ),
            MarketData(
                symbol: "CRM", name: "Salesforce", dataType: .stock,
                currentPrice: 312.80, previousClose: 308.45,
                change: 4.35, changePercent: 1.41,
                dayHigh: 314.90, dayLow: 306.20,
                volume: 8_900_000,
                marketCap: 305_000, peRatio: 48.7,
                week52High: 325.00, week52Low: 212.30
            ),
            MarketData(
                symbol: "PLTR", name: "Palantir Technologies", dataType: .stock,
                currentPrice: 42.80, previousClose: 41.95,
                change: 0.85, changePercent: 2.03,
                dayHigh: 43.20, dayLow: 41.50,
                volume: 32_400_000,
                marketCap: 95_000, peRatio: 178.5,
                week52High: 45.60, week52Low: 15.80
            ),
            MarketData(
                symbol: "SNOW", name: "Snowflake", dataType: .stock,
                currentPrice: 198.60, previousClose: 195.20,
                change: 3.40, changePercent: 1.74,
                dayHigh: 200.50, dayLow: 194.10,
                volume: 5_800_000,
                marketCap: 66_000, peRatio: 0,
                week52High: 220.40, week52Low: 132.50
            ),
            MarketData(
                symbol: "AI", name: "C3.ai", dataType: .stock,
                currentPrice: 34.20, previousClose: 33.15,
                change: 1.05, changePercent: 3.17,
                dayHigh: 35.10, dayLow: 32.80,
                volume: 12_300_000,
                marketCap: 4_200, peRatio: 0,
                week52High: 42.80, week52Low: 18.90
            ),
            MarketData(
                symbol: "INTC", name: "Intel Corp.", dataType: .stock,
                currentPrice: 34.85, previousClose: 34.20,
                change: 0.65, changePercent: 1.90,
                dayHigh: 35.30, dayLow: 33.90,
                volume: 42_100_000,
                marketCap: 148_000, peRatio: 0,
                week52High: 52.30, week52Low: 26.10
            ),
        ]

        return indexes + stocks
    }

    // MARK: - Enrichment Data

    /// Generates a mock `EnrichmentData` instance for preview.
    ///
    /// Includes a summary, key insight, takeaways, actions,
    /// and learn-more terms — representative of a standard-depth
    /// enrichment from Claude.
    static func enrichmentData() -> EnrichmentData {
        guardUsage()
        return EnrichmentData(
            summary: """
            **NVIDIA** reported Q4 FY2026 revenue of $38.1B, exceeding \
            analyst consensus of $36.8B by 3.5%. Data center revenue \
            drove the beat at $32.4B (+78% YoY), fueled by sustained \
            enterprise AI infrastructure spending. [Source: NVIDIA IR]
            """,
            keyInsight: """
            The real signal is the enterprise adoption curve — 60% of \
            Fortune 500 companies now run NVIDIA-accelerated AI workloads, \
            up from 38% in Q4 FY2025. This suggests AI infrastructure \
            spend is transitioning from experimental to operational capex.
            """,
            keyTakeaways: [
                "Data center revenue grew 78% YoY to $32.4B, comprising 85% of total revenue",
                "Gaming segment recovered to $3.8B (+12% YoY) on strong RTX 50-series demand",
                "Gross margins expanded to 76.2%, up from 74.8% in Q3, on improved Blackwell yields",
                "Forward guidance of $38.5–$40.0B for Q1 FY2027 implies continued acceleration"
            ],
            suggestedActions: [
                "Review AI infrastructure budget allocation for FY2027 planning cycle",
                "Assess competitive positioning against AMD MI400 series announced last week",
                "Evaluate on-premise vs. cloud GPU procurement strategy"
            ],
            learnMoreTerms: [
                LearnMoreTerm(
                    term: "Blackwell architecture",
                    definition: "NVIDIA's latest GPU architecture for data centers",
                    context: "Technology"
                ),
                LearnMoreTerm(
                    term: "Enterprise AI capex cycle",
                    definition: "The shift from experimental to operational AI spending",
                    context: "Strategy"
                )
            ],
            depthLevel: .standard
        )
    }

    // MARK: - M&A Deals

    /// Generates an array of realistic mock `MADeal` models.
    ///
    /// Covers varied deal statuses, sizes, and sectors for
    /// offline development and preview use.
    static func maDeals() -> [MADeal] {
        [
            MADeal(
                acquirerName: "Adobe",
                targetName: "DesignSync",
                dealValueBillions: 4.2,
                status: .pending,
                announcedDate: Date.now.addingTimeInterval(-14 * 86400),
                industrySector: "Technology",
                relevanceScore: 0.75
            ),
            MADeal(
                acquirerName: "Microsoft",
                targetName: "Nuance Communications",
                dealValueBillions: 19.7,
                status: .completed,
                announcedDate: Date.now.addingTimeInterval(-90 * 86400),
                industrySector: "Healthcare AI",
                aiAnalysis: """
                Microsoft's acquisition of Nuance strengthens its position \
                in healthcare AI, integrating clinical documentation and \
                ambient intelligence into Azure and Teams. For technology \
                executives, this signals accelerated enterprise AI adoption \
                in regulated industries.
                """,
                relevanceScore: 0.85
            ),
            MADeal(
                acquirerName: "Broadcom",
                targetName: "VMware",
                dealValueBillions: 61.0,
                status: .completed,
                announcedDate: Date.now.addingTimeInterval(-120 * 86400),
                industrySector: "Infrastructure",
                relevanceScore: 0.60
            ),
            MADeal(
                acquirerName: "Alphabet",
                targetName: "Wiz",
                dealValueBillions: 32.0,
                status: .approved,
                announcedDate: Date.now.addingTimeInterval(-30 * 86400),
                industrySector: "Cybersecurity",
                relevanceScore: 0.80
            ),
            MADeal(
                acquirerName: "Amazon",
                targetName: "iRobot",
                dealValueBillions: 1.7,
                status: .blocked,
                announcedDate: Date.now.addingTimeInterval(-180 * 86400),
                industrySector: "Consumer Electronics",
                relevanceScore: 0.35
            ),
        ]
    }

    // MARK: - Reports

    /// Generates an array of mock `Report` models for offline previews.
    ///
    /// Includes reports with varied topics, lengths, and statuses
    /// to demonstrate the full report history experience.
    static func reports() -> [Report] {
        guardUsage()
        return [
            Report(
                topic: "AI Adoption in Healthcare 2026",
                content: """
                # AI Adoption in Healthcare: 2026 Market Intelligence Report

                ## Executive Summary
                Artificial intelligence adoption in the healthcare sector has reached \
                an inflection point in 2026, with 67% of hospital systems now deploying \
                at least one AI-driven clinical tool. Diagnostic imaging leads adoption, \
                followed by drug discovery and clinical documentation. Regulatory clarity \
                from the FDA's streamlined AI/ML approval pathway has been the primary catalyst.

                ## Key Findings

                1. **Diagnostic AI reaches mainstream adoption**
                   FDA-cleared AI diagnostic tools now cover 23 medical specialties, \
                   up from 14 in 2024. Radiology AI alone reduced diagnostic errors by \
                   31% in pilot programs across 200+ hospitals. [Source: FDA Database]

                2. **Drug discovery timelines compress dramatically**
                   AI-assisted drug candidates are reaching Phase 2 trials 40% faster than \
                   traditional approaches. Three AI-discovered drugs received FDA approval \
                   in 2025, validating the approach. [Source: Nature Medicine]

                3. **Clinical documentation transforms patient care**
                   Ambient AI documentation tools reduced physician administrative burden \
                   by 3.2 hours per day on average, correlating with improved patient \
                   satisfaction scores. [Source: JAMA Health Forum]

                ## Market Correlation
                Healthcare AI stocks outperformed the broader market by 18% in Q4 2025, \
                with the Healthcare AI ETF (HAIX) gaining 24.3%. Key beneficiaries include \
                companies with FDA-cleared products and established hospital partnerships.

                ## Strategic Implications
                - Hospital system CIOs should accelerate procurement timelines for proven AI tools
                - Regulatory moats are forming around companies with multiple FDA clearances
                - Integration with existing EHR systems remains the primary adoption barrier

                ## Risk Assessment
                Data privacy concerns and algorithmic bias in underrepresented populations \
                pose medium-probability, high-impact risks. Regulatory backlash from adverse \
                events could slow the approval pipeline.

                ## Recommended Actions
                1. Audit current AI diagnostic tool portfolio against FDA-cleared alternatives
                2. Establish vendor evaluation criteria prioritizing clinical validation data
                3. Invest in AI literacy programs for clinical staff
                4. Monitor CMS reimbursement policy changes for AI-assisted procedures

                ## Sources
                [1] FDA AI/ML Medical Device Database, [2] Nature Medicine Vol. 32, \
                [3] JAMA Health Forum, [4] Bloomberg Intelligence
                """,
                wordCount: 312,
                generatedAt: Date.now.addingTimeInterval(-2 * 86400),
                status: .completed,
                tokenUsage: 1850
            ),
            Report(
                topic: "Transformer Model Comparison 2026",
                content: """
                # Transformer Model Comparison: Enterprise Performance Analysis

                ## Executive Summary
                The large language model landscape in early 2026 features fierce competition \
                among five major providers. Claude 4, GPT-5, Gemini Ultra 2.0, Llama 4, \
                and Mistral Large 3 each offer distinct advantages depending on use case, \
                cost sensitivity, and deployment requirements.

                ## Key Findings

                1. **Claude 4 leads in reasoning and safety benchmarks**
                   Anthropic's Claude 4 achieves state-of-the-art scores on MMLU-Pro (94.2%), \
                   HumanEval (96.1%), and the new SafetyBench framework. Its Constitutional AI \
                   approach provides measurably more predictable enterprise behavior. [Source: Anthropic]

                2. **GPT-5 dominates multimodal tasks**
                   OpenAI's GPT-5 sets the benchmark for vision-language tasks and real-time \
                   audio processing. Enterprise adoption is strong in customer service and \
                   content creation workflows. [Source: OpenAI]

                3. **Open-source models close the gap**
                   Meta's Llama 4 (400B parameters) achieves 92% of Claude 4's performance \
                   on key benchmarks at zero licensing cost, making it attractive for \
                   cost-sensitive and on-premise deployments. [Source: Meta AI]

                ## Recommended Actions
                1. Establish multi-model evaluation framework with task-specific benchmarks
                2. Consider hybrid deployment with proprietary models for high-stakes tasks
                3. Monitor Llama 4 fine-tuning ecosystem for domain-specific advantages

                ## Sources
                [1] Anthropic Technical Report, [2] OpenAI System Card, [3] Meta AI Blog
                """,
                wordCount: 228,
                generatedAt: Date.now.addingTimeInterval(-5 * 86400),
                status: .completed,
                tokenUsage: 1420
            ),
            Report(
                topic: "Semiconductor Supply Chain Resilience",
                content: """
                # Semiconductor Supply Chain Resilience: Strategic Assessment

                ## Executive Summary
                Global semiconductor supply chains are undergoing the most significant \
                restructuring since the industry's inception. Geopolitical tensions, \
                combined with $350B+ in government subsidies across the US, EU, and Japan, \
                are creating parallel supply ecosystems that prioritize resilience over \
                pure cost efficiency.

                ## Key Findings

                1. **CHIPS Act investments begin producing results**
                   TSMC's Arizona fab commenced volume production of 4nm chips in Q4 2025, \
                   marking the first advanced-node manufacturing on US soil. Intel's Ohio \
                   facility is on track for 2027 production. [Source: SEMI]

                2. **China accelerates domestic capability**
                   SMIC achieved 5nm-equivalent production using multi-patterning DUV, \
                   demonstrating that export controls slow but do not prevent advancement. \
                   Domestic chip production grew 28% YoY. [Source: IC Insights]

                ## Recommended Actions
                1. Diversify chip procurement across at least two geographic supply chains
                2. Establish strategic inventory buffers for mission-critical components
                3. Monitor TSMC Arizona yield rates as leading indicator of US fab viability

                ## Sources
                [1] SEMI Industry Report, [2] IC Insights Q4 2025, [3] BCG Analysis
                """,
                wordCount: 195,
                generatedAt: Date.now.addingTimeInterval(-8 * 86400),
                status: .completed,
                tokenUsage: 1180
            ),
        ]
    }

    // MARK: - Trend Items

    /// Generates trend-specific content items for the Trends feed.
    ///
    /// Returns items with varied content types and image URLs
    /// to demonstrate the masonry layout with large, medium,
    /// and compact card variants.
    static func trendItems() -> [ContentItem] {
        let templates: [(title: String, source: String, url: String, tier: SourceTier,
                          author: String?, type: ContentType, excerpt: String, content: String,
                          imageURL: String?)] = [
            (
                title: "Claude 4.0 Launches with Breakthrough Reasoning Capabilities",
                source: "Anthropic Blog",
                url: "https://anthropic.com/mock/claude-4",
                tier: .established,
                author: "Anthropic Research",
                type: .news,
                excerpt: "Anthropic's latest model sets new benchmarks across reasoning, coding, and safety evaluations, marking a significant leap in AI assistant capabilities.",
                content: "Claude 4.0 introduces a new architecture that achieves state-of-the-art performance on complex reasoning tasks while maintaining the safety properties that define the Claude family. Early enterprise adopters report 40% productivity improvements in knowledge-intensive workflows.",
                imageURL: "https://images.unsplash.com/photo-1677442136019-21780ecad995?w=800"
            ),
            (
                title: "Breakthrough in Protein Folding Prediction Using Hybrid ML Models",
                source: "Nature",
                url: "https://nature.com/mock/protein-ml",
                tier: .premium,
                author: "Chen et al.",
                type: .tech,
                excerpt: "A new hybrid approach combining transformer architectures with physics-based simulations achieves 99.2% accuracy in protein structure prediction.",
                content: "The research team demonstrated that combining learned representations with physical constraints produces more reliable predictions than either approach alone, with implications for drug discovery pipelines across the pharmaceutical industry.",
                imageURL: "https://images.unsplash.com/photo-1532187863486-abf9dbad1b69?w=800"
            ),
            (
                title: "Senate AI Hearing: Key Moments from Yesterday's Landmark Session",
                source: "CSPAN",
                url: "https://cspan.org/mock/ai-hearing",
                tier: .established,
                author: nil,
                type: .commentary,
                excerpt: "Senators grilled AI company executives on safety, bias, and economic impact in a 6-hour marathon hearing that may shape upcoming legislation.",
                content: "The hearing featured testimony from CEOs of five major AI companies and covered topics ranging from deepfake regulation to AI's impact on employment. Several senators signaled support for a federal AI licensing framework.",
                imageURL: "https://images.unsplash.com/photo-1529107386315-e1a2ed48a620?w=800"
            ),
            (
                title: "Perplexity Launches Enterprise Search Platform",
                source: "TechCrunch",
                url: "https://techcrunch.com/mock/perplexity-enterprise",
                tier: .established,
                author: "Kyle Wiggers",
                type: .news,
                excerpt: "The AI search startup launches a $40/user/month enterprise product with source-verified answers and integration with existing knowledge bases.",
                content: "Perplexity Enterprise connects to internal documents, Slack, and email to provide AI-powered search across organizational knowledge. Early customers report 60% reduction in time spent searching for internal information.",
                imageURL: nil
            ),
            (
                title: "How Fortune 500 CIOs Are Using AI Agents in 2026",
                source: "Harvard Business Review",
                url: "https://hbr.org/mock/ai-agents-cio",
                tier: .premium,
                author: "Sarah Chen",
                type: .analysis,
                excerpt: "A survey of 200 CIOs reveals that autonomous AI agents are moving from pilot programs to production workloads, with procurement and customer service leading adoption.",
                content: "The data shows a clear pattern: companies that deployed AI agents in contained, well-defined workflows saw ROI within 6 months, while those pursuing broad automation struggled with governance and reliability concerns.",
                imageURL: "https://images.unsplash.com/photo-1551288049-bebda4e38f71?w=800"
            ),
            (
                title: "Apple's On-Device AI Chip Outperforms Cloud Inference",
                source: "Ars Technica",
                url: "https://arstechnica.com/mock/apple-ai-chip",
                tier: .established,
                author: "Samuel Axon",
                type: .news,
                excerpt: "Benchmarks reveal Apple's M5 Neural Engine processes 40B parameter models locally with latency under 50ms, challenging the cloud-first AI paradigm.",
                content: "The M5's dedicated transformer accelerator enables real-time inference for models up to 40 billion parameters without network connectivity. Privacy-conscious enterprises are particularly interested in the on-device capability for sensitive data processing.",
                imageURL: nil
            ),
            (
                title: "Open Source LLM Reaches GPT-4 Level at 1/10th the Cost",
                source: "Hacker News",
                url: "https://news.ycombinator.com/mock/open-source-llm",
                tier: .social,
                author: nil,
                type: .news,
                excerpt: "A community-trained open source model achieves parity with GPT-4 on major benchmarks, sparking debate about the future of proprietary AI models.",
                content: "The model, trained collaboratively by a consortium of academic institutions, uses a novel mixture-of-experts approach that dramatically reduces compute requirements while maintaining output quality on standard evaluations.",
                imageURL: nil
            ),
            (
                title: "The Rise of AI-Powered Design Tools: A Visual Revolution",
                source: "Wired",
                url: "https://wired.com/mock/ai-design-tools",
                tier: .established,
                author: "Lauren Goode",
                type: .commentary,
                excerpt: "From Figma's AI features to standalone generators, AI is fundamentally changing how products are designed — and designers are divided on the impact.",
                content: "Design teams report using AI for initial ideation and rapid prototyping, but the consensus is clear: AI accelerates exploration but cannot replace the judgment and empathy that define exceptional design work.",
                imageURL: "https://images.unsplash.com/photo-1558655146-9f40138edfeb?w=800"
            ),
            (
                title: "Semiconductor Shortage Returns: TSMC 3nm Capacity Fully Booked Through 2027",
                source: "Bloomberg",
                url: "https://bloomberg.com/mock/tsmc-capacity",
                tier: .premium,
                author: "Ian King",
                type: .earnings,
                excerpt: "TSMC's advanced node capacity is fully committed through 2027, driven by unprecedented AI chip demand from NVIDIA, AMD, and Apple.",
                content: "The capacity crunch reflects explosive growth in AI training and inference hardware demand. Companies without existing TSMC allocations face 18-month lead times for cutting-edge manufacturing slots.",
                imageURL: nil
            ),
            (
                title: "AI Ethics Board Proposes Global Safety Standards Framework",
                source: "MIT Technology Review",
                url: "https://technologyreview.com/mock/ai-safety-framework",
                tier: .established,
                author: "Will Douglas Heaven",
                type: .analysis,
                excerpt: "An international AI ethics consortium releases a comprehensive framework for evaluating AI system safety, with backing from 24 countries and major tech companies.",
                content: "The framework introduces tiered safety requirements based on capability level and deployment scope, with mandatory testing protocols for systems exceeding defined capability thresholds. Industry response has been cautiously positive.",
                imageURL: "https://images.unsplash.com/photo-1620712943543-bcc4688e7485?w=800"
            ),
            (
                title: "Quantum Computing Meets AI: Google's Willow Breaks New Ground",
                source: "Google AI Blog",
                url: "https://ai.google/mock/willow-quantum",
                tier: .established,
                author: "Google Quantum AI",
                type: .tech,
                excerpt: "Google's Willow quantum processor demonstrates practical quantum advantage for specific ML optimization tasks, opening a new frontier in AI hardware.",
                content: "The breakthrough shows quantum circuits can accelerate certain kinds of neural network training by orders of magnitude, though broadly applicable quantum ML remains years away from production readiness.",
                imageURL: "https://images.unsplash.com/photo-1635070041078-e363dbe005cb?w=800"
            ),
            (
                title: "Robotics Startup Raises $2B to Deploy AI-Powered Warehouse Automation",
                source: "The Information",
                url: "https://theinformation.com/mock/robotics-warehouse",
                tier: .established,
                author: "Kate Clark",
                type: .news,
                excerpt: "The largest robotics funding round in history aims to deploy 50,000 AI-powered robots across Amazon, Walmart, and FedEx facilities by 2028.",
                content: "The robots use a combination of computer vision, reinforcement learning, and foundation models to handle unstructured warehouse tasks that previous automation systems couldn't manage, including mixed-item picking and soft goods handling.",
                imageURL: nil
            ),
        ]

        return templates.enumerated().compactMap { index, t in
            guard let sourceURL = URL(string: t.url) else {
                Logger.content.warning("MockDataProvider: Invalid URL in trend template: \(t.url)")
                return nil
            }
            return ContentItem(
                title: t.title,
                sourceURL: sourceURL,
                sourceName: t.source,
                sourceTier: t.tier,
                sourceCredibilityScore: t.tier == .premium ? 90 : (t.tier == .established ? 80 : 65),
                author: t.author,
                publishedAt: Date.now.addingTimeInterval(-Double(index) * 5400),
                contentType: t.type,
                rawExcerpt: t.excerpt,
                rawContent: t.content,
                imageURL: t.imageURL.flatMap { URL(string: $0) }
            )
        }
    }

    // MARK: - Content Templates


    private static func contentTemplates() -> [ContentTemplate] {
        [
            ContentTemplate(
                title: "Federal Reserve Signals Potential Rate Adjustment Amid Mixed Economic Data",
                source: "Reuters",
                url: "https://reuters.com/mock/fed-rate-signals",
                tier: .premium,
                credibility: 95,
                author: "Howard Schneider",
                type: .news,
                excerpt: "Federal Reserve officials indicated readiness to adjust monetary policy as incoming economic data presents a nuanced picture of the U.S. economy. The central bank's next meeting in March will be closely watched for signals on the trajectory of interest rates.",
                content: "Federal Reserve Chair Jerome Powell testified before the Senate Banking Committee that the central bank remains attentive to both inflation risks and labor market conditions. Recent data showing moderating inflation alongside robust job creation has created a complex decision matrix for policymakers."
            ),
            ContentTemplate(
                title: "NVIDIA Q4 Earnings Exceed Expectations on Data Center Demand",
                source: "Bloomberg",
                url: "https://bloomberg.com/mock/nvidia-q4",
                tier: .premium,
                credibility: 94,
                author: "Ian King",
                type: .earnings,
                excerpt: "NVIDIA reported fourth-quarter revenue of $38.1 billion, beating analyst estimates of $36.8 billion. The chipmaker's data center business, which includes AI accelerators, grew 78% year-over-year.",
                content: "The results underscore the sustained demand for AI computing infrastructure across cloud providers and enterprise customers. CEO Jensen Huang highlighted that 60% of Fortune 500 companies now run NVIDIA-accelerated AI workloads."
            ),
            ContentTemplate(
                title: "EU Antitrust Regulators Open Investigation Into Apple's AI Integration Practices",
                source: "Financial Times",
                url: "https://ft.com/mock/eu-apple-ai",
                tier: .premium,
                credibility: 93,
                author: "Javier Espinoza",
                type: .regulatory,
                excerpt: "European Commission investigators are examining whether Apple's integration of AI features across iOS creates unfair competitive advantages for its own services over third-party alternatives.",
                content: "The probe centers on Apple Intelligence's deep integration with Siri, Mail, and Safari, which competitors argue gives Apple's AI services preferential access to user data and system-level capabilities."
            ),
            ContentTemplate(
                title: "Analysis: The Semiconductor Supply Chain Is Reshaping Global Trade Patterns",
                source: "The Economist",
                url: "https://economist.com/mock/semiconductor-trade",
                tier: .premium,
                credibility: 91,
                author: nil,
                type: .analysis,
                excerpt: "The race to secure semiconductor manufacturing capacity is redrawing trade alliances and industrial policy across three continents. New fab investments in the US, EU, and Japan signal a fundamental shift from efficiency-optimized global supply chains.",
                content: "TSMC's Arizona fab, Intel's Ohio expansion, and Samsung's Texas facility represent over $150 billion in combined investment — the largest coordinated industrial policy response since the Marshall Plan."
            ),
            ContentTemplate(
                title: "Adobe to Acquire Design Collaboration Startup Figma Alternative for $4.2B",
                source: "TechCrunch",
                url: "https://techcrunch.com/mock/adobe-acquisition",
                tier: .established,
                credibility: 82,
                author: "Natasha Lomas",
                type: .maActivity,
                excerpt: "Adobe announced the acquisition of collaborative design platform DesignSync for $4.2 billion, its largest deal since the abandoned Figma acquisition. The move signals Adobe's continued push into real-time collaboration.",
                content: "The deal comes 18 months after regulatory pressure forced Adobe to abandon its $20 billion Figma bid. DesignSync, founded in 2022, has grown to 2 million users with enterprise adoption across 40% of Fortune 100 companies."
            ),
            ContentTemplate(
                title: "Scaling Laws for Neural Language Models: Reassessing Compute Efficiency",
                source: "arXiv",
                url: "https://arxiv.org/abs/mock/2602.12345",
                tier: .emerging,
                credibility: 75,
                author: "Zhang et al.",
                type: .research,
                excerpt: "We present updated scaling laws for transformer-based language models, demonstrating that current architectures achieve significantly higher quality-per-FLOP than predicted by Chinchilla-optimal scaling when fine-tuned with mixture-of-experts approaches.",
                content: "Our experiments across 180 model configurations show that sparse mixture-of-experts architectures can match dense model performance at 4x lower compute cost, challenging conventional scaling assumptions."
            ),
            ContentTemplate(
                title: "Commentary: Why AI Governance Needs a Safety-First Framework",
                source: "Stratechery",
                url: "https://stratechery.com/mock/ai-governance",
                tier: .established,
                credibility: 80,
                author: "Ben Thompson",
                type: .commentary,
                excerpt: "The current approach to AI regulation — reactive and jurisdiction-specific — is fundamentally mismatched to the global and rapid nature of AI development. A safety-first framework would invert the burden of proof.",
                content: "Rather than waiting for harms to emerge and then regulating, a safety-first framework would require demonstrated safety benchmarks before deployment at scale, similar to how pharmaceutical approval works."
            ),
            ContentTemplate(
                title: "Global EV Sales Surge 35% in January as China Dominates Production",
                source: "Reuters",
                url: "https://reuters.com/mock/ev-sales-january",
                tier: .premium,
                credibility: 92,
                author: "Norihiko Shirouzu",
                type: .news,
                excerpt: "Global electric vehicle sales rose 35% in January compared to the same month last year, with Chinese manufacturers accounting for 62% of worldwide EV production. BYD overtook Tesla in global deliveries for the first time.",
                content: "The shift in EV market leadership reflects China's aggressive industrial policy, vertical integration advantages, and growing export capabilities. European and Japanese automakers face mounting competitive pressure."
            ),
            ContentTemplate(
                title: "Healthcare AI Diagnostics Market Expected to Reach $45B by 2028",
                source: "Ars Technica",
                url: "https://arstechnica.com/mock/healthcare-ai-market",
                tier: .established,
                credibility: 78,
                author: "Beth Mole",
                type: .analysis,
                excerpt: "A comprehensive market analysis projects the healthcare AI diagnostics sector will grow from $12 billion in 2025 to $45 billion by 2028, driven by FDA clearance acceleration and hospital system adoption.",
                content: "Key growth drivers include radiology AI (40% of market), pathology automation, and genomic analysis tools. The FDA's streamlined approval pathway for AI/ML-based medical devices has reduced time-to-market by 60%."
            ),
            ContentTemplate(
                title: "Microsoft Announces $15B Investment in European AI Infrastructure",
                source: "Wall Street Journal",
                url: "https://wsj.com/mock/microsoft-eu-investment",
                tier: .premium,
                credibility: 94,
                author: "Aaron Tilley",
                type: .news,
                excerpt: "Microsoft committed $15 billion to building AI data centers across Europe, with major facilities planned in Germany, France, and the Nordic countries. The investment aims to address European data sovereignty concerns.",
                content: "The investment includes partnerships with local cloud providers and commitments to power facilities with 100% renewable energy. Microsoft CEO Satya Nadella framed the move as essential for European AI competitiveness."
            ),
            ContentTemplate(
                title: "Attention Mechanisms in Financial Time Series: A Survey",
                source: "arXiv",
                url: "https://arxiv.org/abs/mock/2602.67890",
                tier: .emerging,
                credibility: 72,
                author: "Chen, Liu, and Wang",
                type: .research,
                excerpt: "We survey 147 papers on attention-based models for financial time series prediction, categorizing approaches by architecture, training methodology, and prediction horizon. Multi-head temporal attention achieves state-of-the-art results.",
                content: "Our meta-analysis finds that transformer variants with domain-specific positional encodings outperform LSTM baselines by 12-18% on standard benchmarks, with particularly strong gains on multi-day prediction horizons."
            ),
            ContentTemplate(
                title: "SEC Proposes New Rules for AI-Driven Trading Algorithms",
                source: "Financial Times",
                url: "https://ft.com/mock/sec-ai-trading-rules",
                tier: .premium,
                credibility: 93,
                author: "Brooke Masters",
                type: .regulatory,
                excerpt: "The Securities and Exchange Commission proposed rules requiring firms to disclose AI model details, implement kill switches, and conduct quarterly stress tests for AI-driven trading strategies.",
                content: "The proposal responds to growing concerns about market stability risks from correlated AI trading strategies and would apply to any firm using machine learning models that execute more than 1,000 trades per day."
            ),
            ContentTemplate(
                title: "Anthropic Raises $5B Series E at $80B Valuation",
                source: "The Information",
                url: "https://theinformation.com/mock/anthropic-series-e",
                tier: .established,
                credibility: 84,
                author: "Amir Efrati",
                type: .news,
                excerpt: "AI safety company Anthropic closed a $5 billion Series E round led by Lightspeed Venture Partners and Google, valuing the Claude developer at $80 billion. The capital will fund compute infrastructure and research.",
                content: "The funding round makes Anthropic the third most valuable private company globally. CEO Dario Amodei indicated the capital would primarily fund training compute for next-generation models and expanding enterprise distribution."
            ),
            ContentTemplate(
                title: "Oil Prices Spike on Middle East Tensions, Analysts See Short-Term Volatility",
                source: "Bloomberg",
                url: "https://bloomberg.com/mock/oil-price-spike",
                tier: .premium,
                credibility: 93,
                author: "Grant Smith",
                type: .news,
                excerpt: "Brent crude surged 4.2% to $86.40 per barrel following escalated tensions in the Strait of Hormuz. Energy analysts project volatility but limited long-term price impact absent sustained supply disruption.",
                content: "The price movement reflects risk premium rather than fundamental supply constraint. OPEC+ spare capacity of 4.8 million barrels per day provides a buffer, though shipping insurance costs through the strait have tripled."
            ),
            ContentTemplate(
                title: "The State of Edge AI Deployment in Enterprise Manufacturing",
                source: "MIT Technology Review",
                url: "https://technologyreview.com/mock/edge-ai-manufacturing",
                tier: .established,
                credibility: 85,
                author: "James Temple",
                type: .analysis,
                excerpt: "A survey of 500 manufacturing executives reveals that 42% have deployed edge AI for quality control, predictive maintenance, or supply chain optimization — up from 18% two years ago.",
                content: "The most successful deployments share three characteristics: bottom-up adoption from factory floor engineers, clear ROI metrics tied to defect reduction, and integration with existing SCADA systems rather than rip-and-replace approaches."
            ),
        ]
    }

    // MARK: - Explainer Result

    /// Generates a mock `ExplainerResult` for intelligence loop previews.
    ///
    /// Represents a realistic AI-generated term explanation with
    /// related terms for nested exploration testing.
    static func explainerResult() -> ExplainerResult {
        ExplainerResult(
            term: "Blackwell architecture",
            explanation: """
            Blackwell is NVIDIA's next-generation GPU architecture, succeeding \
            Hopper (H100). It features a dual-die design with 208 billion transistors, \
            a second-generation Transformer Engine with FP4 precision support, \
            and NVLink interconnect capable of 1.8TB/s bandwidth between GPUs.
            """,
            relevance: """
            In the context of NVIDIA's Q4 earnings, Blackwell's production ramp \
            is the primary driver of forward guidance confidence. Pre-orders \
            exceed H100 launch levels, signaling sustained enterprise AI demand.
            """,
            industryImplication: """
            For technology executives evaluating AI infrastructure, Blackwell \
            represents a generational improvement in price-performance for \
            both training and inference workloads, potentially accelerating \
            ROI timelines for AI initiatives.
            """,
            relatedTerms: ["Transformer Engine", "NVLink", "FP4 precision"]
        )
    }

    // MARK: - Collections

    /// Generates mock `ContentCollection` models for offline previews.
    ///
    /// Includes the three default collections plus a custom collection.
    static func collections() -> [ContentCollection] {
        [
            ContentCollection.savedItems(),
            ContentCollection.boardPrep(),
            ContentCollection.research(),
            ContentCollection(name: "AI Strategy")
        ]
    }
}

// MARK: - Content Template

/// Internal template for generating mock content items.
private struct ContentTemplate {
    let title: String
    let source: String
    let url: String
    let tier: SourceTier
    let credibility: Int
    let author: String?
    let type: ContentType
    let excerpt: String
    let content: String
}
