//
//  SaveToCollectionSheet.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI
import SwiftData

// MARK: - Save to Collection Sheet

/// Bottom sheet presented when saving a content item to a collection.
///
/// Shows all available collections with checkmarks indicating
/// which ones already contain the item. Tapping toggles membership.
///
/// Includes a "New Collection" row at the bottom for inline creation.
///
/// - SeeAlso: `CollectionsViewModel` for toggle/add/remove logic
/// - SeeAlso: Content cards across all views for the save trigger
struct SaveToCollectionSheet: View {

    // MARK: - Properties

    let item: ContentItem
    @State private var viewModel = CollectionsViewModel()
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var showNewCollection = false
    @State private var newCollectionName = ""

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                // Existing collections
                Section("Collections") {
                    ForEach(viewModel.collections, id: \.id) { collection in
                        collectionToggleRow(collection)
                    }
                }

                // New collection inline
                Section {
                    if showNewCollection {
                        HStack(spacing: HermesDesign.Spacing.sm) {
                            TextField("Collection name", text: $newCollectionName)
                                .textInputAutocapitalization(.words)

                            Button("Add") {
                                createAndAddToNew()
                            }
                            .disabled(newCollectionName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                            .font(.hermesCaption.weight(.semibold))
                            .foregroundStyle(Color.hermesAccent)
                        }
                    } else {
                        Button {
                            hermesWithAnimation(HermesDesign.Motion.quickSpring) {
                                showNewCollection = true
                            }
                        } label: {
                            Label("New Collection", systemImage: "plus.circle.fill")
                                .foregroundStyle(Color.hermesAccent)
                        }
                    }
                }
            }
            .navigationTitle("Save to Collection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                viewModel.loadCollections(modelContext: modelContext)
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: - Row

    private func collectionToggleRow(_ collection: ContentCollection) -> some View {
        let isInCollection = viewModel.itemIsInCollection(item, collection: collection)

        return Button {
            hermesWithAnimation(HermesDesign.Motion.quickSpring) {
                HermesDesign.Haptic.selection()
                viewModel.toggleItem(
                    item,
                    in: collection,
                    modelContext: modelContext
                )
            }
        } label: {
            HStack {
                Image(systemName: collection.isDefault ? "bookmark.fill" : "folder.fill")
                    .foregroundStyle(Color.hermesAccent.opacity(0.7))
                    .frame(width: 24)

                Text(collection.name)
                    .font(.hermesBody)
                    .foregroundStyle(.primary)

                Spacer()

                if isInCollection {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.hermesAccent)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    Image(systemName: "circle")
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Create & Add

    private func createAndAddToNew() {
        let name = newCollectionName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }

        viewModel.createCollection(name: name, modelContext: modelContext)

        // Add item to the newly created collection
        if let newCollection = viewModel.collections.last(where: { $0.name == name }) {
            viewModel.addItem(item, to: newCollection, modelContext: modelContext)
        }

        HermesDesign.Haptic.success()
        newCollectionName = ""
        showNewCollection = false
    }
}

// MARK: - Previews

#Preview {
    SaveToCollectionSheet(item: MockDataProvider.contentItems().first!)
        .environment(AppState())
        .modelContainer(PersistenceController.preview().container!)
}
