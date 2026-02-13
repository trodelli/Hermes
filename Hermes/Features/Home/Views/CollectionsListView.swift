//
//  CollectionsListView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI
import SwiftData

// MARK: - Collections List View

/// Displays all user collections with item counts and management actions.
///
/// Structure:
/// 1. Grid of collection cards with icon, name, and count
/// 2. "New Collection" button
/// 3. Swipe-to-delete for custom collections
/// 4. Navigation to `CollectionDetailView`
///
/// - SeeAlso: `CollectionsViewModel` for data operations
/// - SeeAlso: UI/UX Design Document §9.3 — Collections
struct CollectionsListView: View {

    // MARK: - State

    @State private var viewModel = CollectionsViewModel()
    @Environment(\.modelContext) private var modelContext
    @State private var showNewCollectionSheet = false
    @State private var newCollectionName = ""

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: HermesDesign.Spacing.cardGap) {
                    ForEach(viewModel.collections, id: \.id) { collection in
                        NavigationLink {
                            CollectionDetailView(
                                collection: collection,
                                viewModel: viewModel
                            )
                        } label: {
                            collectionRow(collection)
                        }
                        .buttonStyle(.plain)
                        .contextMenu {
                            if !collection.isDefault {
                                Button(role: .destructive) {
                                    viewModel.deleteCollection(
                                        collection,
                                        modelContext: modelContext
                                    )
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }

                    // New Collection Button
                    newCollectionButton
                }
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                .padding(.vertical, HermesDesign.Spacing.md)
            }
            .navigationTitle("Collections")
            .task {
                viewModel.loadCollections(modelContext: modelContext)
            }
            .sheet(isPresented: $showNewCollectionSheet) {
                newCollectionSheet
            }
        }
    }

    // MARK: - Collection Row

    private func collectionRow(_ collection: ContentCollection) -> some View {
        HStack(spacing: HermesDesign.Spacing.md) {
            // Icon
            Image(systemName: collection.isDefault ? "bookmark.fill" : "folder.fill")
                .font(.title3)
                .foregroundStyle(Color.hermesAccent)
                .frame(width: 36, height: 36)
                .background(Color.hermesAccent.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.small))

            // Name & count
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                Text(collection.name)
                    .font(.hermesBody)
                    .fontWeight(.medium)
                    .foregroundStyle(.primary)

                Text("\(collection.itemCount) item\(collection.itemCount == 1 ? "" : "s")")
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(HermesDesign.Spacing.cardPadding)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
    }

    // MARK: - New Collection Button

    private var newCollectionButton: some View {
        Button {
            showNewCollectionSheet = true
        } label: {
            HStack(spacing: HermesDesign.Spacing.sm) {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Color.hermesAccent)

                Text("New Collection")
                    .font(.hermesBody)
                    .fontWeight(.medium)
                    .foregroundStyle(Color.hermesAccent)

                Spacer()
            }
            .padding(HermesDesign.Spacing.cardPadding)
            .background(Color.hermesAccent.opacity(0.06))
            .clipShape(
                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous)
                    .strokeBorder(Color.hermesAccent.opacity(0.2), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - New Collection Sheet

    private var newCollectionSheet: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Collection name", text: $newCollectionName)
                        .textInputAutocapitalization(.words)
                }
            }
            .navigationTitle("New Collection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        newCollectionName = ""
                        showNewCollectionSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        viewModel.createCollection(
                            name: newCollectionName,
                            modelContext: modelContext
                        )
                        newCollectionName = ""
                        showNewCollectionSheet = false
                    }
                    .disabled(newCollectionName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Previews

#Preview {
    CollectionsListView()
        .environment(AppState())
        .modelContainer(PersistenceController.preview().container!)
}
