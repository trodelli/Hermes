//
//  TrendsView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI
import SwiftData

// MARK: - Trends View

/// The most visually rich and dynamic view in Hermes — a curated
/// content feed closer to a social discovery surface than a news stream.
///
/// Structure:
/// 1. Horizontal category filter pills
/// 2. Masonry-style mixed layout feed (`TrendsFeedView`)
/// 3. Push navigation to `TrendDetailView`
///
/// The Trends view creates visual energy through varied card sizes
/// (large hero, medium thumbnail, compact text-only), video content
/// with play overlays, and category-tinted badges.
///
/// - SeeAlso: `TrendsViewModel` for data orchestration
/// - SeeAlso: UI/UX Design Document §13 — Trends View
struct TrendsView: View {

    // MARK: - State

    @Environment(AppState.self) private var appState
    @State private var viewModel: TrendsViewModel?
    @Environment(\.modelContext) private var modelContext
    @State private var navigationPath = NavigationPath()

    /// Lazily-initialized view model, backed by appState from the environment.
    private var vm: TrendsViewModel {
        if let viewModel { return viewModel }
        // Fallback — will be replaced in .task
        return TrendsViewModel(appState: appState)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack(path: $navigationPath) {
            GeometryReader { geometry in
                let contentWidth = geometry.size.width - (2 * HermesDesign.Spacing.contentMargin)
                let columnWidth = (contentWidth - HermesDesign.Spacing.cardGap) / 2

                ScrollView {
                    VStack(spacing: HermesDesign.Spacing.sectionSpacing) {
                        // Category filter pills
                        categoryFilterBar
                            .padding(.top, HermesDesign.Spacing.sm)

                        // Content feed
                        if vm.isLoading {
                            loadingState
                        } else {
                            TrendsFeedView(
                                items: vm.filteredItems,
                                viewModel: vm,
                                expandedItemID: vm.expandedItemID,
                                columnWidth: columnWidth,
                                onToggleExpand: { item in
                                    hermesWithAnimation(HermesDesign.Motion.spring) {
                                        vm.toggleExpand(item: item, modelContext: modelContext)
                                    }
                                },
                                onSave: { item in
                                    saveItem(item)
                                },
                                onShare: { item in
                                    shareItem(item)
                                },
                                onSelect: { item in
                                    navigationPath.append(item.id)
                                }
                            )
                        }
                    }
                }
            }
            .navigationTitle("Trends")
            .toolbarBackground(.visible, for: .tabBar)
            .searchable(
                text: Binding(
                    get: { vm.searchText },
                    set: { vm.searchText = $0 }
                ),
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: "Search trends"
            )
            .refreshable {
                await vm.refreshContent(modelContext: modelContext)
            }
            .task {
                if viewModel == nil {
                    viewModel = TrendsViewModel(appState: appState)
                }
                await viewModel?.loadContent(modelContext: modelContext)
            }
            .navigationDestination(for: UUID.self) { itemID in
                if let item = vm.trendItems.first(where: { $0.id == itemID }) {
                    TrendDetailView(
                        item: item,
                        category: vm.trendCategory(for: item),
                        onSave: { saveItem(item) },
                        onShare: { shareItem(item) }
                    )
                }
            }
            .onChange(of: appState.pendingArticleID) { _, articleID in
                guard let articleID else { return }
                // Push the article onto the navigation stack
                navigationPath.append(articleID)
                // Consume the pending ID so it doesn't re-trigger
                appState.pendingArticleID = nil
            }
        }
    }

    // MARK: - Category Filter Bar

    private var categoryFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: HermesDesign.Spacing.sm) {
                ForEach(TrendCategory.allCases) { category in
                    categoryPill(category)
                }
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        }
        .accessibilityIdentifier(AccessibilityID.Trends.categoryFilter)
    }

    private func categoryPill(_ category: TrendCategory) -> some View {
        let isSelected = vm.selectedCategory == category

        return Button {
            hermesWithAnimation(HermesDesign.Motion.quickSpring) {
                vm.selectedCategory = category
            }
            HermesDesign.Haptic.selection()
        } label: {
            HStack(spacing: HermesDesign.Spacing.xs) {
                Image(systemName: category.icon)
                    .font(.system(size: 11, weight: .semibold))

                Text(category.displayName)
                    .font(.hermesCaptionSmall)
                    .fontWeight(.medium)
            }
            .padding(.horizontal, HermesDesign.Spacing.md)
            .padding(.vertical, HermesDesign.Spacing.sm)
            .background(
                isSelected
                    ? Color.hermesAccent
                    : Color(.tertiarySystemGroupedBackground)
            )
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(AccessibilityID.Trends.categoryBadge(category.displayName))
        .accessibilityLabel(category.displayName)
        .accessibilityValue(isSelected ? "Selected" : "Not selected")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Loading State

    private var loadingState: some View {
        VStack(spacing: HermesDesign.Spacing.cardGap) {
            // Large card skeleton
            RoundedRectangle(cornerRadius: HermesDesign.Radius.large)
                .fill(Color.secondary.opacity(0.15))
                .frame(height: 260)

            // Half pair skeleton
            HStack(spacing: HermesDesign.Spacing.cardGap) {
                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                    .fill(Color.secondary.opacity(0.12))
                    .frame(height: 200)

                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                    .fill(Color.secondary.opacity(0.12))
                    .frame(height: 200)
            }

            // Banner skeleton
            RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                .fill(Color.secondary.opacity(0.10))
                .frame(height: HermesDesign.TrendCard.bannerHeight)

            // Half pair skeleton
            HStack(spacing: HermesDesign.Spacing.cardGap) {
                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                    .fill(Color.secondary.opacity(0.08))
                    .frame(height: 200)

                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                    .fill(Color.secondary.opacity(0.08))
                    .frame(height: 200)
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        .hermesRedacted(true)
    }

    // MARK: - Actions

    /// Toggles the saved state of a content item.
    private func saveItem(_ item: ContentItem) {
        item.isSaved.toggle()
        if item.isSaved {
            SignalCollector.recordSave(item: item, modelContext: modelContext)
        }
        HermesDesign.Haptic.medium()
    }

    /// Records a share signal for a content item.
    /// The actual sharing is handled by native `ShareLink` at the card/detail level.
    private func shareItem(_ item: ContentItem) {
        SignalCollector.recordShare(item: item, modelContext: modelContext)
    }
}

// MARK: - Previews

#Preview {
    TrendsView()
        .environment(AppState())
        .modelContainer(PersistenceController.preview().container!)
}
