//
//  SettingsProfileSectionView.swift
//  Hermes
//
//  Created for Phase 15: Settings & Appearance.
//  Updated for Phase 4: Profile section overhaul.
//
//  Displays the user's identity summary within the Settings form:
//  avatar, display name, primary industry, and interests as styled chips.
//
//  - SeeAlso: `ProfileEditView` for editing
//  - SeeAlso: Implementation Roadmap Task 4.2

import SwiftUI
import SwiftData

// MARK: - Settings Profile Section

/// Displays the user's identity, industry, and interests with
/// navigation to the full profile editor.
struct SettingsProfileSectionView: View {

    /// The user's persona from SwiftData.
    let persona: UserPersona?

    /// The settings view model for navigation to ProfileEditView.
    var viewModel: SettingsViewModel? = nil

    // MARK: - Body

    var body: some View {
        Section {
            if let persona {
                // Avatar + Name row
                HStack(spacing: HermesDesign.Spacing.md) {
                    avatarView(for: persona)

                    VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                        Text((persona.displayName ?? "").isEmpty ? "Set up your profile" : persona.displayName ?? "")
                            .font(.hermesBodyStandard)
                            .fontWeight(.semibold)
                            .foregroundStyle((persona.displayName ?? "").isEmpty ? .secondary : .primary)

                        if let industry = persona.primaryIndustry {
                            HStack(spacing: HermesDesign.Spacing.xxs) {
                                Image(systemName: industryIcon(for: industry.sectorId))
                                    .font(.system(size: 10))
                                    .foregroundStyle(Color.hermesAccent)
                                Text(industry.sectorName)
                                    .font(.hermesCaption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    Spacer()
                }
                .padding(.vertical, HermesDesign.Spacing.xs)

                // Navigation to full profile editor
                if let viewModel {
                    NavigationLink {
                        ProfileEditView(viewModel: viewModel)
                    } label: {
                        HStack(spacing: HermesDesign.Spacing.xs) {
                            Image(systemName: "pencil.and.list.clipboard")
                                .foregroundStyle(Color.hermesAccent)
                            Text("Edit Full Profile")
                                .font(.hermesBodySmall)
                                .foregroundStyle(Color.hermesAccent)
                            Spacer()
                        }
                    }
                    .padding(.top, HermesDesign.Spacing.xxs)
                }
            } else {
                // No persona loaded — empty state
                ContentUnavailableView {
                    Label("No Profile", systemImage: "person.crop.circle.badge.questionmark")
                } description: {
                    Text("Complete onboarding to set up your profile.")
                }
                .frame(maxWidth: .infinity)
            }
        } header: {
            Text("Profile")
        } footer: {
            if persona != nil {
                Text("Your industry context shapes AI-powered intelligence and recommendations.")
            }
        }
    }

    // MARK: - Avatar

    @ViewBuilder
    private func avatarView(for persona: UserPersona) -> some View {
        if let imageData = persona.avatarImageData,
           let uiImage = UIImage(data: imageData) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
                .frame(width: 48, height: 48)
                .clipShape(Circle())
        } else {
            ZStack {
                Circle()
                    .fill(Color.hermesAccent.opacity(0.12))
                    .frame(width: 48, height: 48)

                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(Color.hermesAccent.opacity(0.6))
            }
        }
    }

    // MARK: - Interest Chips

    @ViewBuilder
    private func interestChips(for persona: UserPersona) -> some View {
        let interests = persona.secondaryInterests

        // Use a FlowLayout-like wrapping with LazyVGrid
        let columns = [GridItem(.adaptive(minimum: 90, maximum: 160), spacing: HermesDesign.Spacing.xs)]

        LazyVGrid(columns: columns, alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            ForEach(interests, id: \.sectorId) { interest in
                HStack(spacing: 4) {
                    Image(systemName: industryIcon(for: interest.sectorId))
                        .font(.system(size: 9))
                    Text(interest.sectorName)
                        .font(.system(size: 10, weight: .medium))
                }
                .padding(.horizontal, HermesDesign.Spacing.sm)
                .padding(.vertical, 4)
                .background(Color.hermesAccent.opacity(0.08))
                .foregroundStyle(Color.hermesAccent)
                .clipShape(Capsule())
            }
        }
    }

    // MARK: - Industry Icon Mapping

    /// Maps sector IDs to appropriate SF Symbols.
    private func industryIcon(for sectorId: String) -> String {
        switch sectorId.lowercased() {
        case let id where id.contains("tech") || id.contains("software"):
            return "desktopcomputer"
        case let id where id.contains("energy") || id.contains("sustain"):
            return "bolt.fill"
        case let id where id.contains("aero") || id.contains("defense"):
            return "airplane"
        case let id where id.contains("financ") || id.contains("bank"):
            return "banknote.fill"
        case let id where id.contains("health") || id.contains("pharma"):
            return "heart.fill"
        case let id where id.contains("gov") || id.contains("public"):
            return "building.columns.fill"
        case let id where id.contains("retail") || id.contains("consumer"):
            return "cart.fill"
        case let id where id.contains("media") || id.contains("entertainment"):
            return "play.tv.fill"
        case let id where id.contains("telecom"):
            return "antenna.radiowaves.left.and.right"
        case let id where id.contains("real") || id.contains("estate"):
            return "house.fill"
        case let id where id.contains("auto") || id.contains("transport"):
            return "car.fill"
        case let id where id.contains("manufact") || id.contains("industrial"):
            return "gearshape.2.fill"
        default:
            return "building.2.fill"
        }
    }
}

// MARK: - Previews

#Preview("With Persona") {
    NavigationStack {
        Form {
            SettingsProfileSectionView(
                persona: UserPersona(
                    primaryIndustry: IndustrySelection(
                        sectorId: "tech",
                        sectorName: "Technology & Software",
                        subSectors: [],
                        crossSectorTags: []
                    )
                )
            )
        }
    }
}

#Preview("No Persona") {
    NavigationStack {
        Form {
            SettingsProfileSectionView(persona: nil)
        }
    }
}
