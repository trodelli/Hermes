//
//  MarketDataView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Market Data View

/// Main Markets sub-tab showing watch list, regional indexes, industry stocks,
/// and emerging companies.
///
/// Structure:
/// 1. Watch List — user's watched symbols
/// 2. Regional Indexes — Americas, Europe, Asia-Pacific indices
/// 3. AI Industry Stocks — persona-relevant equities not in watch list
/// 4. Emerging — recently discovered high-momentum companies
///
/// - SeeAlso: UI/UX Design Document §12.1 — Markets View Layout
struct MarketDataView: View {

    // MARK: - Properties

    let viewModel: MarketsViewModel
    var onSelectItem: (MarketData) -> Void = { _ in }

    // MARK: - Body

    var body: some View {
        VStack(spacing: HermesDesign.Spacing.sectionSpacing) {
            if viewModel.isSearchActive {
                searchResultsView
            } else {
                // Watch List
                WatchListSection(
                    watchedItems: viewModel.watchList,
                    onSelect: onSelectItem
                )

                // Regional Indexes
                if !viewModel.indexes.isEmpty {
                    regionalIndexSections
                }

                // Emerging Companies
                if !viewModel.emergingCompanies.isEmpty {
                    emergingSection
                }

                // Market Intelligence (Central Bank Watch, Sector Analysis, Upcoming Events)
                MarketIntelligenceSection(
                    stocks: viewModel.industryStocks + viewModel.indexes + viewModel.watchList
                )

                // Market Movers (top gainers/losers intelligence)
                if viewModel.industryStocks.count >= 4 {
                    marketMoversSection
                }

                // Industry Stocks
                if !viewModel.industryStocks.isEmpty {
                    stocksSection
                }
            }
        }
    }

    // MARK: - Search Results

    private var searchResultsView: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            // Combine local filtered + API results, deduplicated by symbol
            let combinedResults: [MarketData] = {
                var seen = Set<String>()
                var results: [MarketData] = []
                for item in viewModel.filteredWatchList + viewModel.filteredIndexes + viewModel.filteredIndustryStocks + viewModel.apiSearchResults {
                    if seen.insert(item.symbol).inserted {
                        results.append(item)
                    }
                }
                return results
            }()

            if viewModel.isSearching {
                HStack {
                    Spacer()
                    ProgressView()
                        .padding(.vertical, HermesDesign.Spacing.xl)
                    Spacer()
                }
            } else if combinedResults.isEmpty {
                VStack(spacing: HermesDesign.Spacing.md) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 36))
                        .foregroundStyle(.quaternary)

                    Text("No results for \"\(viewModel.searchText)\"")
                        .font(.hermesSubheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, HermesDesign.Spacing.huge)
            } else {
                SectionHeader(title: "\(combinedResults.count) Results")
                    .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                VStack(spacing: 0) {
                    ForEach(combinedResults, id: \.symbol) { item in
                        Button {
                            onSelectItem(item)
                        } label: {
                            MarketDataCell(data: item)
                        }
                        .buttonStyle(.plain)

                        if item.symbol != combinedResults.last?.symbol {
                            Divider()
                                .padding(.leading, HermesDesign.Spacing.cardPadding)
                        }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
                .hermesShadow(HermesDesign.Elevation.card)
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            }
        }
    }

    // MARK: - Regional Index Sections

    /// Displays indexes grouped by geographic region with region headers.
    private var regionalIndexSections: some View {
        VStack(spacing: HermesDesign.Spacing.sectionSpacing) {
            // Display in a stable order: Americas, Europe, Asia-Pacific, Global
            ForEach(MarketRegion.allCases, id: \.self) { region in
                if let regionIndexes = viewModel.indexesByRegion[region],
                   !regionIndexes.isEmpty {
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
                        // Region header with icon
                        HStack(spacing: HermesDesign.Spacing.sm) {
                            Image(systemName: region.icon)
                                .font(.hermesCaption)
                                .foregroundStyle(Color.hermesAccent)
                            SectionHeader(title: region.rawValue)
                        }
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                        VStack(spacing: 0) {
                            ForEach(regionIndexes, id: \.symbol) { item in
                                Button {
                                    onSelectItem(item)
                                } label: {
                                    MarketDataCell(data: item)
                                }
                                .buttonStyle(.plain)

                                if item.symbol != regionIndexes.last?.symbol {
                                    Divider()
                                        .padding(.leading, HermesDesign.Spacing.cardPadding)
                                }
                            }
                        }
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
                        .hermesShadow(HermesDesign.Elevation.card)
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                    }
                }
            }
        }
    }

    // MARK: - Emerging Companies

    /// Surfaces newly discovered or high-momentum AI companies.
    private var emergingSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            HStack(spacing: HermesDesign.Spacing.sm) {
                Image(systemName: "sparkles")
                    .font(.hermesCaption)
                    .foregroundStyle(Color.hermesAccent)
                SectionHeader(title: "Emerging")
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: HermesDesign.Spacing.md) {
                    ForEach(viewModel.emergingCompanies, id: \.symbol) { item in
                        Button {
                            onSelectItem(item)
                        } label: {
                            emergingCard(item)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            }
        }
    }

    private func emergingCard(_ item: MarketData) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            // Symbol and name at top
            VStack(alignment: .leading, spacing: 2) {
                Text(item.symbol)
                    .font(.hermesBodySmall)
                    .fontWeight(.bold)
                    .foregroundStyle(.primary)

                Text(item.name)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            // Company description — fills the visual gap
            if let description = MarketDataUniverse.descriptionMap[item.symbol] {
                Text(description)
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            // Price and change at bottom, with room to breathe
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                Text("$\(item.formattedPrice)")
                    .font(.hermesDataSmall)
                    .monospacedDigit()
                    .foregroundStyle(.primary)

                PriceChangeIndicator(
                    change: item.change,
                    changePercent: item.changePercent,
                    style: .compact
                )
            }
        }
        .frame(width: 140, height: 140)
        .padding(HermesDesign.Spacing.md)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
        .hermesShadow(HermesDesign.Elevation.card)
    }

    // MARK: - Industry Stocks

    private var stocksSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            SectionHeader(title: "AI & Tech Stocks")
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)

            VStack(spacing: 0) {
                ForEach(viewModel.filteredIndustryStocks, id: \.symbol) { item in
                    Button {
                        onSelectItem(item)
                    } label: {
                        MarketDataCell(data: item)
                    }
                    .buttonStyle(.plain)

                    if item.symbol != viewModel.filteredIndustryStocks.last?.symbol {
                        Divider()
                            .padding(.leading, HermesDesign.Spacing.cardPadding)
                    }
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
            .hermesShadow(HermesDesign.Elevation.card)
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        }
    }

    // MARK: - Market Movers

    private var marketMoversSection: some View {
        let allStocks = viewModel.industryStocks + viewModel.watchList
        let sorted = allStocks.sorted { $0.changePercent > $1.changePercent }
        let gainers = Array(sorted.prefix(3))
        let losers = Array(sorted.suffix(3).reversed())

        return VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            HStack(spacing: HermesDesign.Spacing.sm) {
                Image(systemName: "bolt.fill")
                    .font(.hermesCaption)
                    .foregroundStyle(Color.hermesAccent)
                SectionHeader(title: "Market Movers")
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)

            HStack(spacing: HermesDesign.Spacing.md) {
                // Gainers
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                        Text("Top Gainers")
                            .font(.hermesCaptionSmall)
                            .fontWeight(.semibold)
                            .foregroundStyle(.secondary)
                    }

                    ForEach(gainers, id: \.symbol) { item in
                        Button {
                            onSelectItem(item)
                        } label: {
                            moverRow(item, isGainer: true)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Losers
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.down.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.red)
                        Text("Top Losers")
                            .font(.hermesCaptionSmall)
                            .fontWeight(.semibold)
                            .foregroundStyle(.secondary)
                    }

                    ForEach(losers, id: \.symbol) { item in
                        Button {
                            onSelectItem(item)
                        } label: {
                            moverRow(item, isGainer: false)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(HermesDesign.Spacing.cardPadding)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
            .hermesShadow(HermesDesign.Elevation.card)
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        }
    }

    private func moverRow(_ item: MarketData, isGainer: Bool) -> some View {
        HStack(spacing: HermesDesign.Spacing.xs) {
            Text(item.symbol)
                .font(.hermesCaptionSmall)
                .fontWeight(.medium)
                .foregroundStyle(.primary)
                .frame(width: 44, alignment: .leading)

            Spacer()

            Text(item.formattedChangePercent)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundStyle(isGainer ? .green : .red)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Previews

#Preview {
    ScrollView {
        MarketDataView(viewModel: MarketsViewModel())
    }
}
