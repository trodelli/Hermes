//
//  CollectionDetailView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI
import SwiftData

// MARK: - Collection Detail View

/// Displays the content items within a single collection.
///
/// Provides:
/// - List of content items with metadata
/// - Swipe-to-remove items
/// - Rename via the navigation title edit
/// - Delete collection (custom only) via toolbar
///
/// - SeeAlso: `CollectionsViewModel` for data operations
/// - SeeAlso: `CollectionsListView` for the parent view
struct CollectionDetailView: View {

    // MARK: - Properties

    let collection: ContentCollection
    @Bindable var viewModel: CollectionsViewModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // MARK: - Body

    var body: some View {
        Group {
            if collection.items.isEmpty {
                emptyState
            } else {
                itemsList
            }
        }
        .navigationTitle(collection.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            if !collection.isDefault {
                ToolbarItem(placement: .destructiveAction) {
                    Button(role: .destructive) {
                        viewModel.deleteCollection(
                            collection,
                            modelContext: modelContext
                        )
                        dismiss()
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
        }
    }

    // MARK: - Items List

    private var itemsList: some View {
        ScrollView {
            LazyVStack(spacing: HermesDesign.Spacing.cardGap) {
                ForEach(collection.items, id: \.id) { item in
                    itemRow(item)
                }
            }
            .padding(.horizontal, HermesDesign.Spacing.contentMargin)
            .padding(.vertical, HermesDesign.Spacing.md)
        }
    }

    private func itemRow(_ item: ContentItem) -> some View {
        HStack(alignment: .top, spacing: HermesDesign.Spacing.md) {
            // Source tier indicator
            RoundedRectangle(cornerRadius: 2)
                .fill(tierColor(item.sourceTier))
                .frame(width: 4, height: 44)

            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                Text(item.title)
                    .font(.hermesBody)
                    .fontWeight(.medium)
                    .lineLimit(2)

                HStack(spacing: HermesDesign.Spacing.xs) {
                    Text(item.sourceName)
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.secondary)

                    Text("•")
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.tertiary)

                    Text(item.publishedAt.formatted(.relative(presentation: .named)))
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            // Remove button
            Button {
                hermesWithAnimation(HermesDesign.Motion.spring) {
                    viewModel.removeItem(
                        item,
                        from: collection,
                        modelContext: modelContext
                    )
                }
            } label: {
                Image(systemName: "minus.circle.fill")
                    .font(.callout)
                    .foregroundStyle(.red.opacity(0.7))
            }
            .buttonStyle(.plain)
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: HermesDesign.Spacing.lg) {
            Image(systemName: "tray")
                .font(.system(size: 48))
                .foregroundStyle(.quaternary)

            VStack(spacing: HermesDesign.Spacing.xs) {
                Text("No Items Yet")
                    .font(.hermesSubheadline)
                    .fontWeight(.semibold)

                Text("Save articles, trends, and reports\nto this collection.")
                    .font(.hermesCaption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(HermesDesign.Spacing.huge)
    }

    // MARK: - Helpers

    /// Maps source tier to an accent color for the side indicator.
    private func tierColor(_ tier: SourceTier) -> Color {
        switch tier {
        case .premium: Color.hermesAccent
        case .established: .blue
        case .emerging: .green
        case .social: .secondary
        }
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        CollectionDetailView(
            collection: .savedItems(),
            viewModel: CollectionsViewModel()
        )
    }
    .environment(AppState())
    .modelContainer(PersistenceController.preview().container!)
}
