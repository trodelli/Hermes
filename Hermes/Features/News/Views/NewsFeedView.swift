//
//  NewsFeedView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 — Thread isEnrichmentLoading to ContentCardView
//  so the shimmer skeleton displays while AI enrichment is in progress.

import SwiftUI
import SwiftData

// MARK: - News Feed View

/// Date-organized, vertically scrolling content feed.
///
/// Uses `LazyVStack` with pinned section headers for sticky
/// `DateHeaderView` behavior. Each section contains content cards
/// that expand inline to reveal AI enrichment.
///
/// - SeeAlso: UI/UX Design Document §10.1 — News View Layout
/// - SeeAlso: `DateGroup` for the grouped data model
struct NewsFeedView: View {

    // MARK: - Properties

    let groups: [DateGroup]
    let expandedItemID: UUID?
    var isEnrichmentLoading: Bool = false
    var onToggleExpand: (ContentItem) -> Void = { _ in }
    var onSave: (ContentItem) -> Void = { _ in }
    var onShare: (ContentItem) -> Void = { _ in }
    var onTermTapped: ((LearnMoreTerm) -> Void)? = nil

    // MARK: - Body

    var body: some View {
        if groups.isEmpty {
            emptyState
        } else {
            LazyVStack(spacing: HermesDesign.Spacing.cardGap, pinnedViews: [.sectionHeaders]) {
                ForEach(groups) { group in
                    Section {
                        ForEach(group.items) { item in
                            ContentCardView(
                                item: item,
                                isExpanded: expandedItemID == item.id,
                                isEnrichmentLoading: isEnrichmentLoading && expandedItemID == item.id,
                                onTap: { onToggleExpand(item) },
                                onSave: { onSave(item) },
                                onShare: { onShare(item) },
                                onTermTapped: onTermTapped
                            )
                            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                            .id(item.id)
                        }
                    } header: {
                        DateHeaderView(date: group.date)
                    }
                }
            }
            .accessibilityIdentifier(AccessibilityID.News.feedView)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: HermesDesign.Spacing.lg) {
            Image(systemName: "newspaper")
                .font(.system(size: 40))
                .foregroundStyle(.quaternary)

            Text("No articles found")
                .font(.hermesSubheadline)
                .foregroundStyle(.secondary)

            Text("Try switching categories or adjusting your search.")
                .font(.hermesCaption)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, HermesDesign.Spacing.huge)
    }
}

// MARK: - Previews

#Preview {
    ScrollView {
        NewsFeedView(
            groups: [
                DateGroup(
                    id: Calendar.current.startOfDay(for: .now),
                    date: .now,
                    items: Array(MockDataProvider.contentItems().prefix(3))
                ),
                DateGroup(
                    id: Calendar.current.startOfDay(
                        for: Calendar.current.date(byAdding: .day, value: -1, to: .now)!
                    ),
                    date: Calendar.current.date(byAdding: .day, value: -1, to: .now)!,
                    items: Array(MockDataProvider.contentItems().suffix(2))
                )
            ],
            expandedItemID: nil
        )
    }
    .environment(AppState())
}
