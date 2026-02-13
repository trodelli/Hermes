//
//  NewsView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI
import SwiftData
import os.log

// MARK: - News View

/// The primary intelligence stream in Hermes.
///
/// Combines a category segment control with a date-organized,
/// searchable content feed. Supports pull-to-refresh, inline
/// card expansion with AI enrichment, and category-filtered views.
///
/// Structure:
/// 1. Category Segment Control (News / Op-Eds / Scholarly)
/// 2. Searchable, scrollable feed with sticky date headers
/// 3. Content cards with inline expansion
///
/// - SeeAlso: `NewsViewModel` for data orchestration
/// - SeeAlso: UI/UX Design Document §10 — News View
struct NewsView: View {

    // MARK: - State

    @State private var viewModel = NewsViewModel()
    @State private var shareURL: IdentifiableURL? = nil
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HermesDesign.Spacing.sectionSpacing) {
                    // Category picker
                    CategorySegmentControl(selectedCategory: $viewModel.selectedCategory)

                    // Regional filter
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: HermesDesign.Spacing.sm) {
                            regionFilterPill(nil, label: "All Regions")
                            ForEach(ContentRegion.allCases.filter { $0 != .global }, id: \.self) { region in
                                regionFilterPill(region, label: region.rawValue)
                            }
                        }
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                    }

                    // Content feed
                    if viewModel.isLoading {
                        loadingState
                    } else if viewModel.groupedContent.isEmpty {
                        if !viewModel.searchText.isEmpty {
                            ContentUnavailableView(
                                "No Results",
                                systemImage: "magnifyingglass",
                                description: Text("No articles found for \"\(viewModel.searchText)\". Try different terms.")
                            )
                            .padding(.top, HermesDesign.Spacing.xl)
                        } else {
                            ContentUnavailableView(
                                "No Articles Yet",
                                systemImage: "newspaper",
                                description: Text(viewModel.errorMessage ?? "Fresh content is being gathered. Pull to refresh.")
                            )
                            .padding(.top, HermesDesign.Spacing.xl)
                        }
                    } else {
                        NewsFeedView(
                            groups: viewModel.groupedContent,
                            expandedItemID: viewModel.expandedItemID,
                            isEnrichmentLoading: viewModel.isEnrichmentLoading,
                            onToggleExpand: { item in
                                hermesWithAnimation(HermesDesign.Motion.spring) {
                                    viewModel.toggleExpand(item: item, modelContext: modelContext)
                                }
                            },
                            onSave: { item in
                                saveItem(item)
                            },
                            onShare: { item in
                                shareItem(item)
                            },
                            onTermTapped: { term in
                                appState.navigateToReport(topic: term.term)
                            }
                        )
                        .hermesContentTransition(value: viewModel.selectedCategory)
                        .hermesContentTransition(value: viewModel.selectedRegion)
                    }
                }
            }
            .navigationTitle("News")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.visible, for: .tabBar)
            .searchable(
                text: $viewModel.searchText,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: "Search articles"
            )
            .refreshable {
                await viewModel.refreshContent(modelContext: modelContext, appState: appState)
            }
            .task {
                await viewModel.loadContent(modelContext: modelContext, appState: appState)
            }
            .onChange(of: viewModel.selectedCategory) {
                hermesWithAnimation(HermesDesign.Motion.spring) {
                    viewModel.filterContentLocally(modelContext: modelContext, appState: appState)
                }
            }
            .task(id: viewModel.searchText) {
                // Debounce search input — wait 300ms before filtering locally
                do {
                    try await Task.sleep(for: .milliseconds(300))
                } catch {
                    return // Cancelled by new keystroke — expected behavior
                }
                viewModel.filterContentLocally(modelContext: modelContext, appState: appState)
            }
            .onChange(of: viewModel.selectedRegion) {
                hermesWithAnimation(HermesDesign.Motion.spring) {
                    viewModel.filterContentLocally(modelContext: modelContext, appState: appState)
                }
            }
            .sheet(item: $shareURL) { identifiable in
                ShareSheet(activityItems: [identifiable.url])
                    .presentationDetents([.medium, .large])
            }
        }
    }

    // MARK: - Region Filter

    /// Creates a region filter pill button.
    private func regionFilterPill(_ region: ContentRegion?, label: String) -> some View {
        Button {
            viewModel.selectedRegion = region
            HermesDesign.Haptic.light()
        } label: {
            HStack(spacing: HermesDesign.Spacing.xs) {
                if let region = region {
                    Image(systemName: region.icon)
                        .font(.system(size: 12))
                }
                Text(label)
                    .font(.caption)
            }
            .padding(.horizontal, HermesDesign.Spacing.sm)
            .padding(.vertical, HermesDesign.Spacing.xs)
            .foregroundColor(viewModel.selectedRegion == region ? .white : .primary)
            .background(
                viewModel.selectedRegion == region
                    ? Color.accentColor
                    : Color.secondary.opacity(0.2)
            )
            .clipShape(Capsule())
        }
    }

    // MARK: - Loading State

    private var loadingState: some View {
        VStack(spacing: HermesDesign.Spacing.cardGap) {
            ForEach(0..<4, id: \.self) { _ in
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                    // Source badge placeholder
                    RoundedRectangle(cornerRadius: HermesDesign.Radius.small)
                        .fill(Color.secondary.opacity(0.15))
                        .frame(width: 80, height: 18)

                    // Title placeholders
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.secondary.opacity(0.2))
                        .frame(height: 16)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.secondary.opacity(0.15))
                        .frame(width: 260, height: 16)

                    // Excerpt placeholder
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.secondary.opacity(0.12))
                        .frame(height: 14)

                    // Metadata placeholder
                    HStack {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.1))
                            .frame(width: 60, height: 12)

                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.1))
                            .frame(width: 80, height: 12)
                    }
                }
                .hermesCard()
            }
            .hermesRedacted(true)
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        }
    }

    // MARK: - Actions

    /// Toggles the saved state of a content item and persists immediately.
    private func saveItem(_ item: ContentItem) {
        item.isSaved.toggle()
        if item.isSaved {
            SignalCollector.recordSave(item: item, modelContext: modelContext)
        }
        do {
            try modelContext.save()
        } catch {
            Logger.persistence.error("Failed to persist save state: \(error.localizedDescription)")
        }
        HermesDesign.Haptic.medium()
    }

    /// Shares a content item via the system share sheet.
    private func shareItem(_ item: ContentItem) {
        SignalCollector.recordShare(item: item, modelContext: modelContext)
        shareURL = IdentifiableURL(url: item.sourceURL)
    }
}

// MARK: - Identifiable URL Wrapper

/// Lightweight wrapper to make URLs identifiable for `.sheet(item:)`.
private struct IdentifiableURL: Identifiable {
    let id = UUID()
    let url: URL
}


// MARK: - Previews

#Preview {
    NewsView()
        .environment(AppState())
        .modelContainer(PersistenceController.preview().container!)
}
