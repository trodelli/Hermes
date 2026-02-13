//
//  ProfileEditView.swift
//  Hermes
//
//  Created for Phase 15: Settings & Appearance.
//
//  Full-screen editor for persona properties: primary industry,
//  secondary interests, and cross-sector tags. Reuses the
//  `IndustryCard` component from onboarding and loads taxonomy
//  data from `TaxonomyService`.
//
//  - SeeAlso: `SettingsViewModel` for save operations
//  - SeeAlso: `TaxonomyService` for sector data
//  - SeeAlso: `IndustryCard` for selection UI

import SwiftUI
import SwiftData
import PhotosUI

// MARK: - Profile Edit View

struct ProfileEditView: View {

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // MARK: - State

    @State private var viewModel: SettingsViewModel
    @State private var sectors: [IndustryTaxonomy.Sector] = []
    @State private var crossSectorTags: [IndustryTaxonomy.CrossSectorTag] = []

    // Avatar & Name
    @State private var displayName: String = ""
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var avatarImage: UIImage?
    @State private var selectedDepth: DepthLevel = .standard

    // Industry selections
    @State private var selectedPrimarySectorId: String?
    @State private var selectedSecondarySectorIds: Set<String> = []
    @State private var selectedTagIds: Set<String> = []
    @State private var selectedWritingStyle: WritingStylePreset = .strategist
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var hasChanges = false

    // MARK: - Initialization

    init(viewModel: SettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: HermesDesign.Spacing.xxl) {
                // Avatar & Name
                avatarNameSection

                if isLoading {
                    ProgressView("Loading taxonomy…")
                        .padding(.top, HermesDesign.Spacing.huge)
                } else if let error = errorMessage {
                    errorSection(error)
                } else {
                    // Content Depth
                    contentDepthSection

                    Divider()
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                    // Primary industry
                    primaryIndustrySection

                    Divider()
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                    // Secondary interests
                    secondaryInterestsSection

                    Divider()
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                    // Cross-sector tags
                    crossSectorTagsSection

                    Divider()
                        .padding(.horizontal, HermesDesign.Spacing.contentMargin)

                    // Writing Style
                    writingStyleSection
                }

                Spacer(minLength: HermesDesign.Spacing.huge)
            }
        }
        .navigationTitle("Edit Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Save") {
                    saveChanges()
                }
                .fontWeight(.semibold)
                .disabled(!hasChanges || selectedPrimarySectorId == nil)
            }
        }
        .task {
            await loadTaxonomyData()
        }
        .onChange(of: selectedPhotoItem) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    avatarImage = image
                    hasChanges = true
                }
            }
        }
    }

    // MARK: - Avatar & Name Section

    private var avatarNameSection: some View {
        VStack(spacing: HermesDesign.Spacing.md) {
            // Avatar
            ZStack(alignment: .bottomTrailing) {
                if let avatarImage {
                    Image(uiImage: avatarImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 80, height: 80)
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(Color.hermesAccent.opacity(0.12))
                        .frame(width: 80, height: 80)
                        .overlay(
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 44))
                                .foregroundStyle(Color.hermesAccent.opacity(0.5))
                        )
                }

                let accentColor = Color.hermesAccent
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    Image(systemName: "camera.circle.fill")
                        .font(.system(size: 24))
                        .foregroundStyle(accentColor)
                        .background(Circle().fill(.ultraThickMaterial).frame(width: 22, height: 22))
                }
                .offset(x: 2, y: 2)
            }

            // Display Name
            VStack(spacing: HermesDesign.Spacing.xs) {
                Text("Display Name")
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)

                TextField("Enter your name", text: $displayName)
                    .font(.hermesBodyStandard)
                    .fontWeight(.medium)
                    .multilineTextAlignment(.center)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, HermesDesign.Spacing.lg)
                    .padding(.vertical, HermesDesign.Spacing.sm)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.small))
                    .padding(.horizontal, HermesDesign.Spacing.huge)
                    .onChange(of: displayName) { _, _ in hasChanges = true }
            }

            Text("Refine your profile to improve AI-powered recommendations.")
                .font(.hermesCaption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, HermesDesign.Spacing.xl)
        }
        .padding(.top, HermesDesign.Spacing.lg)
    }

    // MARK: - Content Depth Section

    private var contentDepthSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            sectionHeader(
                title: "Content Depth",
                subtitle: "How detailed should AI-generated content be?"
            )

            Picker("Depth", selection: $selectedDepth) {
                ForEach(DepthLevel.allCases, id: \.self) { level in
                    Text(level.displayName).tag(level)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: selectedDepth) { _, _ in hasChanges = true }

            Text(depthDescription)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    private var depthDescription: String {
        switch selectedDepth {
        case .brief:
            return "Concise summaries focused on key takeaways. Best for quick scanning."
        case .standard:
            return "Balanced analysis with context and implications. Recommended for most users."
        case .deep:
            return "Comprehensive analysis with data, sourcing, and strategic implications."
        }
    }

    // MARK: - Writing Style Section

    private var writingStyleSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            sectionHeader(
                title: "Writing Style",
                subtitle: "How AI adapts its voice to your executive profile."
            )

            VStack(spacing: HermesDesign.Spacing.sm) {
                ForEach(WritingStylePreset.allCases, id: \.rawValue) { preset in
                    writingStyleCard(preset)
                }
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    /// A selectable card for a writing style preset.
    private func writingStyleCard(_ preset: WritingStylePreset) -> some View {
        let isSelected = selectedWritingStyle == preset

        return Button {
            hermesWithAnimation(HermesDesign.Motion.spring) {
                selectedWritingStyle = preset
                hasChanges = true
            }
            HermesDesign.Haptic.selection()
        } label: {
            HStack(spacing: HermesDesign.Spacing.md) {
                // Icon
                Image(systemName: preset.icon)
                    .font(.system(size: 20))
                    .foregroundStyle(isSelected ? Color.hermesAccent : .secondary)
                    .frame(width: 36)

                // Text
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                    HStack {
                        Text(preset.displayName)
                            .font(.hermesBodySmall)
                            .fontWeight(.medium)
                            .foregroundStyle(isSelected ? .primary : .secondary)

                        Spacer()

                        Text(preset.targetPersona)
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.tertiary)
                    }

                    Text(preset.description)
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                }

                // Checkmark
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.hermesAccent)
                        .font(.body)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(HermesDesign.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: HermesDesign.Radius.small)
                    .fill(isSelected ? Color.hermesAccent.opacity(0.08) : Color(.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: HermesDesign.Radius.small)
                    .strokeBorder(isSelected ? Color.hermesAccent.opacity(0.3) : .clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Primary Industry Section

    private var primaryIndustrySection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            sectionHeader(
                title: "Primary Industry",
                subtitle: "Your core sector. This shapes all intelligence."
            )

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: HermesDesign.Spacing.sm),
                    GridItem(.flexible(), spacing: HermesDesign.Spacing.sm),
                    GridItem(.flexible(), spacing: HermesDesign.Spacing.sm)
                ],
                spacing: HermesDesign.Spacing.sm
            ) {
                ForEach(sectors) { sector in
                    IndustryCard(
                        sector: sector,
                        isSelected: selectedPrimarySectorId == sector.id,
                        action: {
                            hermesWithAnimation(HermesDesign.Motion.quickSpring) {
                                selectedPrimarySectorId = sector.id
                                // Remove from secondary if selected as primary
                                selectedSecondarySectorIds.remove(sector.id)
                                hasChanges = true
                            }
                        }
                    )
                }
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    // MARK: - Secondary Interests Section

    private var secondaryInterestsSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            sectionHeader(
                title: "Secondary Interests",
                subtitle: "Industries you monitor. Select up to 3."
            )

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: HermesDesign.Spacing.sm),
                    GridItem(.flexible(), spacing: HermesDesign.Spacing.sm),
                    GridItem(.flexible(), spacing: HermesDesign.Spacing.sm)
                ],
                spacing: HermesDesign.Spacing.sm
            ) {
                ForEach(availableSecondarySectors) { sector in
                    IndustryCard(
                        sector: sector,
                        isSelected: selectedSecondarySectorIds.contains(sector.id),
                        action: {
                            hermesWithAnimation(HermesDesign.Motion.quickSpring) {
                                toggleSecondaryInterest(sector.id)
                                hasChanges = true
                            }
                        }
                    )
                }
            }

            if selectedSecondarySectorIds.count >= 3 {
                Text("Maximum of 3 secondary interests reached.")
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.orange)
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    // MARK: - Cross-Sector Tags Section

    private var crossSectorTagsSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
            sectionHeader(
                title: "Cross-Sector Themes",
                subtitle: "Themes that span multiple industries."
            )

            FlowLayout(spacing: HermesDesign.Spacing.sm) {
                ForEach(crossSectorTags) { tag in
                    TagChip(
                        name: tag.name,
                        isSelected: selectedTagIds.contains(tag.id),
                        action: {
                            hermesWithAnimation(HermesDesign.Motion.quickSpring) {
                                toggleTag(tag.id)
                                hasChanges = true
                            }
                        }
                    )
                }
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    // MARK: - Error State

    private func errorSection(_ message: String) -> some View {
        ContentUnavailableView {
            Label("Unable to Load", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("Retry") {
                Task { await loadTaxonomyData() }
            }
        }
    }

    // MARK: - Helpers

    private func sectionHeader(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
            Text(title)
                .font(.hermesSubheadline)

            Text(subtitle)
                .font(.hermesCaption)
                .foregroundStyle(.secondary)
        }
    }

    /// Sectors available for secondary selection (excludes primary).
    private var availableSecondarySectors: [IndustryTaxonomy.Sector] {
        sectors.filter { $0.id != selectedPrimarySectorId }
    }

    private func toggleSecondaryInterest(_ sectorId: String) {
        if selectedSecondarySectorIds.contains(sectorId) {
            selectedSecondarySectorIds.remove(sectorId)
        } else if selectedSecondarySectorIds.count < 3 {
            selectedSecondarySectorIds.insert(sectorId)
        }
    }

    private func toggleTag(_ tagId: String) {
        if selectedTagIds.contains(tagId) {
            selectedTagIds.remove(tagId)
        } else {
            selectedTagIds.insert(tagId)
        }
    }

    // MARK: - Data Loading

    private func loadTaxonomyData() async {
        isLoading = true
        defer { isLoading = false }

        do {
            sectors = try await TaxonomyService.shared.sectors()
            crossSectorTags = try await TaxonomyService.shared.crossSectorTags()

            // Pre-populate selections from existing persona
            if let persona = viewModel.persona {
                displayName = persona.displayName ?? ""
                selectedDepth = persona.preferredDepth
                selectedWritingStyle = persona.writingStyle
                selectedPrimarySectorId = persona.primaryIndustry?.sectorId
                selectedSecondarySectorIds = Set(persona.secondaryInterests.map(\.sectorId))
                selectedTagIds = Set(persona.crossSectorTagIds)

                // Load avatar
                if let imageData = persona.avatarImageData {
                    avatarImage = UIImage(data: imageData)
                }
            }
        } catch {
            errorMessage = "Failed to load industry data. Please try again."
        }
    }

    // MARK: - Save

    private func saveChanges() {
        guard let persona = viewModel.persona,
              let primaryId = selectedPrimarySectorId,
              let primarySector = sectors.first(where: { $0.id == primaryId }) else {
            return
        }

        // Build primary industry selection
        let primarySelection = IndustrySelection(
            sectorId: primarySector.id,
            sectorName: primarySector.name,
            subSectors: primarySector.subSectors.map { sub in
                IndustrySelection.SubSectorSelection(
                    id: sub.id,
                    name: sub.name,
                    weight: sub.defaultWeight
                )
            },
            crossSectorTags: Array(selectedTagIds)
        )

        // Build secondary selections
        let secondarySelections = selectedSecondarySectorIds.compactMap { sectorId -> IndustrySelection? in
            guard let sector = sectors.first(where: { $0.id == sectorId }) else { return nil }
            return IndustrySelection(
                sectorId: sector.id,
                sectorName: sector.name,
                subSectors: sector.subSectors.map { sub in
                    IndustrySelection.SubSectorSelection(
                        id: sub.id,
                        name: sub.name,
                        weight: sub.defaultWeight
                    )
                },
                crossSectorTags: []
            )
        }

        // Apply to persona
        persona.displayName = displayName.trimmingCharacters(in: .whitespaces)
        persona.preferredDepth = selectedDepth
        persona.writingStyle = selectedWritingStyle
        persona.primaryIndustry = primarySelection
        persona.secondaryInterests = secondarySelections
        persona.crossSectorTagIds = Array(selectedTagIds)

        // Save avatar
        if let avatarImage {
            persona.avatarImageData = avatarImage.jpegData(compressionQuality: 0.7)
        }

        // Save
        viewModel.savePersona(modelContext: modelContext)
        HermesDesign.Haptic.success()
        dismiss()
    }
}

// MARK: - Tag Chip

/// A pill-shaped toggle chip for cross-sector tag selection.
struct TagChip: View {
    let name: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(name)
                .font(.hermesCaptionSmall)
                .fontWeight(.medium)
                .padding(.horizontal, HermesDesign.Spacing.md)
                .padding(.vertical, HermesDesign.Spacing.xs)
                .background(
                    Capsule()
                        .fill(isSelected ? Color.hermesAccent.opacity(0.15) : Color(.secondarySystemGroupedBackground))
                )
                .overlay(
                    Capsule()
                        .strokeBorder(isSelected ? Color.hermesAccent : Color.clear, lineWidth: 1.5)
                )
                .foregroundStyle(isSelected ? Color.hermesAccent : .secondary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
        .accessibilityHint(isSelected ? "Selected. Double tap to deselect." : "Double tap to select.")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}




// MARK: - Previews

#Preview {
    NavigationStack {
        ProfileEditView(viewModel: SettingsViewModel())
    }
    .modelContainer(PersistenceController.preview().container!)
}
