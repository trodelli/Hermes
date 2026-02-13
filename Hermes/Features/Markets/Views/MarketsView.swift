//
//  MarketsView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI
import SwiftData

// MARK: - Markets View

/// Top-level Markets tab combining market data and M&A deals.
///
/// Structure:
/// 1. Sub-tab picker (Markets / M&A Deals)
/// 2. Conditional rendering: `MarketDataView` or `MADealsView`
/// 3. Navigation to `CompanyProfileView` and `DealDetailView`
///
/// - SeeAlso: `MarketsViewModel` for data orchestration
/// - SeeAlso: UI/UX Design Document §12 — Markets View
struct MarketsView: View {

    // MARK: - State

    @State private var viewModel = MarketsViewModel()
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @State private var navigationPath = NavigationPath()
    @State private var searchTask: Task<Void, Never>?

    // MARK: - Body

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ScrollView {
                VStack(spacing: HermesDesign.Spacing.sectionSpacing) {
                    // Sub-tab picker
                    tabPicker
                        .padding(.top, HermesDesign.Spacing.sm)

                    // Content
                    if viewModel.isLoading {
                        loadingState
                    } else {
                        switch viewModel.selectedTab {
                        case .markets:
                            MarketDataView(
                                viewModel: viewModel,
                                onSelectItem: { item in
                                    navigationPath.append(item)
                                }
                            )

                        case .maDeals:
                            MADealsView(
                                deals: viewModel.deals,
                                onSelect: { deal in
                                    navigationPath.append(deal)
                                }
                            )
                        }
                    }
                }
            }
            .navigationTitle("Markets")
            .toolbarBackground(.visible, for: .tabBar)
            .searchable(text: $viewModel.searchText, prompt: "Search companies, stocks, indexes...")
            .onChange(of: viewModel.searchText) { _, newValue in
                searchTask?.cancel()
                searchTask = Task {
                    try? await Task.sleep(for: .milliseconds(400))
                    guard !Task.isCancelled else { return }
                    await viewModel.searchSymbols(query: newValue, modelContext: modelContext)
                }
            }
            .refreshable {
                await viewModel.refreshData(modelContext: modelContext, appState: appState)
            }
            .task {
                await viewModel.loadData(modelContext: modelContext, appState: appState)
            }
            .onChange(of: appState.currentTier) {
                Task {
                    await viewModel.refreshData(modelContext: modelContext, appState: appState)
                }
            }
            .navigationDestination(for: MarketData.self) { data in
                CompanyProfileView(marketData: data)
            }
            .navigationDestination(for: MADeal.self) { deal in
                DealDetailView(deal: deal)
            }
        }
    }

    // MARK: - Tab Picker

    private var tabPicker: some View {
        Picker("Section", selection: $viewModel.selectedTab) {
            ForEach(MarketsTab.allCases, id: \.self) { tab in
                Label(tab.displayName, systemImage: tab.icon)
                    .tag(tab)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        .accessibilityIdentifier(AccessibilityID.Markets.marketDataSection)
        .onChange(of: viewModel.selectedTab) {
            HermesDesign.Haptic.selection()
        }
    }

    // MARK: - Loading State

    private var loadingState: some View {
        VStack(spacing: HermesDesign.Spacing.cardGap) {
            ForEach(0..<5, id: \.self) { _ in
                HStack {
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.2))
                            .frame(width: 60, height: 16)

                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.15))
                            .frame(width: 120, height: 12)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: HermesDesign.Spacing.xs) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.2))
                            .frame(width: 80, height: 16)

                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.12))
                            .frame(width: 60, height: 12)
                    }
                }
                .padding(.vertical, HermesDesign.Spacing.sm)
                .padding(.horizontal, HermesDesign.Spacing.cardPadding)
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
            .hermesRedacted(true)
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        }
    }
}

// MARK: - Previews

#Preview {
    MarketsView()
        .environment(AppState())
        .modelContainer(PersistenceController.preview().container!)
}
