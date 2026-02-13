//
//  HomeView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI
import SwiftData

// MARK: - Home View

/// The executive's daily starting point in Hermes.
///
/// Aggregates intelligence across content, markets, and trends
/// into a scrollable dashboard. Sections are composed vertically:
///
/// 1. Morning Briefing Banner (expand/collapse)
/// 2. Depth Control Toggle (Brief / Standard / Deep)
/// 3. Featured Intelligence Card (hero)
/// 4. Top Reads Section (vertical list)
/// 5. Market Snapshot Section (horizontal scroll)
/// 6. Trend Spotlight Section (horizontal scroll)
///
/// Supports pull-to-refresh, skeleton loading during initial load,
/// and empty states for each section.
///
/// - SeeAlso: `HomeViewModel` for data orchestration
/// - SeeAlso: UI/UX Design Document §9 — Home View
struct HomeView: View {

    // MARK: - State

    @State private var viewModel = HomeViewModel()
    @State private var isShowingSettings = false
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @Environment(VoiceBriefingService.self) private var voiceService

    // MARK: - Computed

    /// Whether the full briefing player should be shown.
    private var showBriefingPlayer: Bool {
        voiceService.currentContentTitle == "Morning Briefing"
            && (voiceService.isPlaying || voiceService.isPaused)
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: HermesDesign.Spacing.sectionSpacing) {

                    // Error Banner
                    if let errorMessage = viewModel.errorMessage {
                        HStack(spacing: HermesDesign.Spacing.sm) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text(errorMessage)
                                .font(.hermesCaption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button {
                                viewModel.errorMessage = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.tertiary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(HermesDesign.Spacing.md)
                        .background(Color.orange.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.small, style: .continuous))
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                    }

                    // Morning Briefing
                    MorningBriefingBanner(
                        briefing: viewModel.morningBriefing,
                        isLoading: viewModel.isLoading || viewModel.isBriefingLoading,
                        onListen: { briefing in
                            voiceService.play(briefing: briefing)
                        }
                    )

                    // Depth Control
                    DepthControlToggle()

                    // Featured Intelligence
                    if viewModel.isLoading {
                        featuredLoadingState
                    } else if let featured = viewModel.featuredItem {
                        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
                            SectionHeader(title: "Featured Article", subtitle: "Top story right now")

                            FeaturedArticleThumbnail(item: featured)
                                .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                            ContentCardView(
                                item: featured,
                                isExpanded: viewModel.expandedFeaturedItemID == featured.id,
                                style: .featured,
                                isEnrichmentLoading: viewModel.isEnrichmentLoading
                                    && viewModel.expandedFeaturedItemID == featured.id,
                                onTap: {
                                    hermesWithAnimation(HermesDesign.Motion.spring) {
                                        viewModel.toggleFeaturedExpand(
                                            item: featured,
                                            modelContext: modelContext
                                        )
                                    }
                                },
                                onRetryEnrichment: {
                                    await viewModel.loadEnrichment(
                                        for: featured,
                                        modelContext: modelContext,
                                        appState: appState
                                    )
                                },
                                onTermTapped: { term in
                                    appState.navigateToReport(topic: term.term)
                                }
                            )
                            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                            .offset(y: -HermesDesign.Spacing.xxl)
                            .padding(.bottom, -HermesDesign.Spacing.xxl)
                            .zIndex(1)
                        }
                    }

                    // Top Reads
                    if viewModel.isLoading {
                        topReadsLoadingState
                    } else {
                        TopReadsSection(
                            items: viewModel.topReads,
                            expandedItemID: viewModel.expandedTopReadItemID,
                            isEnrichmentLoading: viewModel.isEnrichmentLoading,
                            onToggleExpand: { item in
                                hermesWithAnimation(HermesDesign.Motion.spring) {
                                    viewModel.toggleTopReadExpand(
                                        item: item,
                                        modelContext: modelContext
                                    )
                                }
                            },
                            onTermTapped: { term in
                                appState.navigateToReport(topic: term.term)
                            }
                        )
                    }

                    // Market Snapshot
                    MarketSnapshotSection(
                        data: viewModel.marketSnapshot,
                        emptyMessage: appState.currentTier >= .tier1 && appState.currentTier < .tier3
                            ? "Market data requires a financial API key (Finnhub, Alpha Vantage, or Polygon.io). Configure in Settings → Data Services."
                            : nil,
                        onToggleFavorite: { item in
                            item.isWatched.toggle()
                            try? modelContext.save()
                        }
                    )
                        .hermesRedacted(viewModel.isLoading)

                    // Trend Spotlight
                    TrendSpotlightSection(
                        topics: viewModel.trendTopics,
                        onTrendTapped: { _ in
                            appState.activeTab = .trends
                        },
                        onArticleTapped: { articleID in
                            // Navigate to the Trends tab and open the article
                            appState.activeTab = .trends
                            appState.pendingArticleID = articleID
                        }
                    )
                        .hermesRedacted(viewModel.isLoading)

                    // On This Day in Tech
                    if !viewModel.isLoading {
                        OnThisDaySection(
                            entry: OnThisDayProvider.todayEntry() ?? OnThisDayProvider.fallbackEntry()
                        )
                    }
                }
                .padding(.top, HermesDesign.Spacing.md)
                .padding(.bottom, HermesDesign.Spacing.xxxl)
            }
            .navigationTitle("Home")
            .toolbarBackground(.visible, for: .tabBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isShowingSettings = true
                        HermesDesign.Haptic.light()
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .hermesAccessibleButton(
                        AccessibilityID.Home.settingsButton,
                        label: "Settings",
                        hint: "Opens settings and preferences"
                    )
                }
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsView()
            }
            .refreshable {
                await viewModel.refreshData(modelContext: modelContext, appState: appState)
            }
            .task {
                await viewModel.loadData(modelContext: modelContext, appState: appState)
            }
            .onChange(of: appState.currentTier) { oldValue, newValue in
                // Only refresh if tier upgraded after content already loaded
                // (e.g., user added an API key in Settings). Skip the initial
                // resolution that fires concurrently with .task { loadData() }.
                guard !viewModel.isLoading, newValue > oldValue else { return }
                Task {
                    await viewModel.refreshData(modelContext: modelContext, appState: appState)
                }
            }
            .safeAreaInset(edge: .bottom) {
                if showBriefingPlayer {
                    VoiceBriefingPlayerView(service: voiceService)
                }
            }
        }
    }

    // MARK: - Loading States

    /// Skeleton placeholder for the Featured Intelligence card.
    private var featuredLoadingState: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            // Thumbnail placeholder
            RoundedRectangle(cornerRadius: HermesDesign.Radius.large)
                .fill(Color.secondary.opacity(0.12))
                .frame(height: HermesDesign.FeaturedArticle.thumbnailHeight)

            // Source badge placeholder
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.secondary.opacity(0.15))
                .frame(width: 80, height: 20)

            // Headline placeholder
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.secondary.opacity(0.2))
                .frame(height: 22)

            // Excerpt placeholders
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.secondary.opacity(0.15))
                .frame(height: 16)

            RoundedRectangle(cornerRadius: 4)
                .fill(Color.secondary.opacity(0.12))
                .frame(width: 200, height: 16)
        }
        .hermesFeaturedCard()
        .hermesRedacted(true)
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    /// Skeleton placeholder for the Top Reads section.
    private var topReadsLoadingState: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            SectionHeader(title: "Top Reads", subtitle: "Today's essentials")

            VStack(spacing: HermesDesign.Spacing.cardGap) {
                ForEach(0..<3, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                        // Source badge placeholder
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.15))
                            .frame(width: 80, height: 18)

                        // Headline placeholder
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.15))
                            .frame(height: 14)

                        // Metadata placeholder
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.12))
                            .frame(width: 120, height: 12)
                    }
                    .hermesCard()
                }
            }
            .hermesRedacted(true)
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        }
    }
}

// MARK: - Previews

#Preview {
    HomeView()
        .environment(AppState())
        .modelContainer(PersistenceController.preview().container!)
}
