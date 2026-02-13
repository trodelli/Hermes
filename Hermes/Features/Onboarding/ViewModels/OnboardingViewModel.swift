//
//  OnboardingViewModel.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import Foundation
import Observation
import SwiftData
import os.log

// MARK: - Onboarding View Model

/// Manages all state and logic for the complete onboarding flow.
///
/// Responsibilities:
/// - Loads the industry taxonomy from the bundled resource
/// - Tracks all user selections across the six onboarding steps
/// - Validates the selected AI provider's API key
/// - Creates the `UserPersona` SwiftData entity on completion
/// - Stores the API key in the Keychain
/// - Sets the preferred AI provider in `AIProviderRegistry`
/// - Marks onboarding as complete in `AppState`
@Observable
@MainActor
final class OnboardingViewModel {

    // MARK: - Step State

    var currentStep: OnboardingStep = .welcome

    // MARK: - Taxonomy Data

    private(set) var sectors: [IndustryTaxonomy.Sector] = []
    private(set) var crossSectorTags: [IndustryTaxonomy.CrossSectorTag] = []

    // MARK: - Step 2: Your World

    var selectedSectorId: String?

    // MARK: - Step 3: Refine

    var selectedSubSectorIds: Set<String> = []

    // MARK: - Step 4: Your Horizons

    var secondaryInterestIds: Set<String> = []
    var selectedCrossSectorTagIds: Set<String> = []

    // MARK: - Step 5: AI Provider & API Key

    var selectedProvider: AIProviderID?
    var apiKey: String = ""
    private(set) var apiKeyValidationState: APIKeyValidationState = .empty

    // MARK: - Load Taxonomy

    /// Loads the industry taxonomy from the bundled JSON resource.
    func loadTaxonomy() async {
        do {
            let taxonomy = try await TaxonomyService.shared.loadTaxonomy()
            sectors = taxonomy.sectors.sorted { $0.displayOrder < $1.displayOrder }
            crossSectorTags = taxonomy.crossSectorTags
            Logger.onboarding.info("Taxonomy loaded: \(self.sectors.count) sectors, \(self.crossSectorTags.count) tags")
        } catch {
            Logger.onboarding.error("Failed to load taxonomy: \(error.localizedDescription)")
            // Non-fatal: views will show empty state
        }
    }

    // MARK: - Computed Properties

    /// The name of the currently selected primary sector.
    var selectedSectorName: String {
        sectors.first { $0.id == selectedSectorId }?.name ?? ""
    }

    /// Sub-sectors for the currently selected primary sector.
    var selectedSectorSubSectors: [IndustryTaxonomy.SubSector] {
        guard let sectorId = selectedSectorId,
              let sector = sectors.first(where: { $0.id == sectorId }) else { return [] }
        return sector.subSectors
    }

    /// Remaining sectors (excluding the primary selection) for secondary interests.
    var remainingSectors: [IndustryTaxonomy.Sector] {
        sectors.filter { $0.id != selectedSectorId }
    }

    /// Names of selected sub-sectors.
    var selectedSubSectorNames: [String] {
        let subSectors = selectedSectorSubSectors
        return subSectors.filter { selectedSubSectorIds.contains($0.id) }.map(\.name)
    }

    /// Names of selected secondary interests.
    var secondaryInterestNames: [String] {
        let sectorNames = sectors.filter { secondaryInterestIds.contains($0.id) }.map(\.name)
        let tagNames = crossSectorTags.filter { selectedCrossSectorTagIds.contains($0.id) }.map(\.name)
        return sectorNames + tagNames
    }

    // MARK: - Sub-sector Population

    /// Pre-selects all sub-sectors when entering the Refine step.
    func populateSubSectorSelections() {
        selectedSubSectorIds = Set(selectedSectorSubSectors.map(\.id))
    }

    // MARK: - API Key Validation

    /// Validates the entered API key for the selected AI provider.
    ///
    /// Routes validation to the appropriate provider via `AIProviderRegistry`.
    /// Falls back to Claude-specific validation if no provider is selected.
    func validateAPIKey() async {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            apiKeyValidationState = .empty
            return
        }

        let provider = selectedProvider ?? .claude
        apiKeyValidationState = .validating
        Logger.onboarding.info("Validating \(provider.displayName) API key...")

        // Store key temporarily so the provider can find it during validation
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            try await KeychainService.shared.storeAPIKey(trimmedKey, for: provider.keychainIdentifier)
        } catch {
            apiKeyValidationState = .error(message: "Could not store key securely.")
            return
        }

        // Validate via the provider's isConfigured + a lightweight completion
        let registryProvider = AIProviderRegistry.shared.provider(for: provider)
        do {
            let testPrompt = AIPrompt(
                systemPrompt: "You are a helpful assistant.",
                userMessage: "Reply with exactly: OK",
                maxTokens: 10,
                temperature: 0.0
            )
            _ = try await registryProvider.complete(prompt: testPrompt)
            apiKeyValidationState = .valid
            Logger.onboarding.info("\(provider.displayName) API key validated successfully")
        } catch {
            // Remove the invalid key
            try? await KeychainService.shared.deleteAPIKey(for: provider.keychainIdentifier)

            let errorDescription = error.localizedDescription.lowercased()
            if errorDescription.contains("401") || errorDescription.contains("invalid") || errorDescription.contains("unauthorized") {
                apiKeyValidationState = .invalid(message: "Invalid API key. Check your key and try again.")
                Logger.onboarding.warning("\(provider.displayName) API key validation failed: invalid key")
            } else if errorDescription.contains("429") || errorDescription.contains("rate") {
                apiKeyValidationState = .error(message: "Rate limited. Try again in a moment.")
                Logger.onboarding.warning("\(provider.displayName) API key validation rate limited")
            } else {
                apiKeyValidationState = .error(message: "Validation failed. Check your connection.")
                Logger.onboarding.error("\(provider.displayName) API key validation error: \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Onboarding Completion

    /// Finalizes the onboarding flow:
    /// 1. Stores the API key in the Keychain (if provided)
    /// 2. Creates the `UserPersona` in SwiftData
    /// 3. Marks `AppState.isOnboardingComplete = true`
    func completeOnboarding(appState: AppState, modelContext: ModelContext) async {
        Logger.onboarding.info("Completing onboarding...")

        // Capture all selections synchronously BEFORE any await suspension
        // points — prevents SwiftUI view lifecycle from resetting @Observable
        // state mid-flight during async operations.
        let capturedSectorId = selectedSectorId
        let capturedSectors = sectors
        let capturedSubSectorIds = selectedSubSectorIds
        let capturedSecondaryIds = secondaryInterestIds
        let capturedTagIds = selectedCrossSectorTagIds
        let capturedAPIKey = apiKey
        let capturedKeyState = apiKeyValidationState
        let capturedProvider = selectedProvider

        Logger.onboarding.debug("completeOnboarding state: selectedSectorId=\(capturedSectorId ?? "nil"), sectors.count=\(capturedSectors.count), step=\(self.currentStep.rawValue)")

        // 1. Store API key and set preferred provider
        if !capturedAPIKey.isEmpty && capturedKeyState == .valid {
            let provider = capturedProvider ?? .claude
            let trimmedKey = capturedAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
            do {
                try await KeychainService.shared.storeAPIKey(trimmedKey, for: provider.keychainIdentifier)
                await AIProviderRegistry.shared.setPreferredProvider(provider)
                Logger.onboarding.info("\(provider.displayName) API key stored, set as preferred provider")
            } catch {
                Logger.onboarding.error("Failed to store API key: \(error.localizedDescription)")
            }
        }

        // 2. Build industry selection
        let primaryIndustry: IndustrySelection
        let secondaryInterests: [IndustrySelection]
        let industryContext: String

        if let sectorId = capturedSectorId,
           let sector = capturedSectors.first(where: { $0.id == sectorId }) {
            // Normal flow: user selected an industry
            let sectorSubSectors = sector.subSectors
            let subSectorSelections = sectorSubSectors
                .filter { capturedSubSectorIds.contains($0.id) }
                .map { IndustrySelection.SubSectorSelection(id: $0.id, name: $0.name, weight: $0.defaultWeight) }

            primaryIndustry = IndustrySelection(
                sectorId: sector.id,
                sectorName: sector.name,
                subSectors: subSectorSelections,
                crossSectorTags: Array(capturedTagIds)
            )

            secondaryInterests = capturedSectors
                .filter { capturedSecondaryIds.contains($0.id) }
                .map { sec in
                    IndustrySelection(
                        sectorId: sec.id,
                        sectorName: sec.name,
                        subSectors: sec.subSectors.map {
                            IndustrySelection.SubSectorSelection(id: $0.id, name: $0.name, weight: $0.defaultWeight)
                        },
                        crossSectorTags: []
                    )
                }

            industryContext = sector.preset.industryContext
        } else {
            // Quick-start flow: user skipped industry selection.
            // Create a minimal "General" persona so the app can proceed
            // to Tier 0 with mock/aggregated content.
            Logger.onboarding.info("No primary sector selected — completing with general persona (Tier 0)")

            primaryIndustry = IndustrySelection(
                sectorId: "general",
                sectorName: "General",
                subSectors: [],
                crossSectorTags: Array(capturedTagIds)
            )
            secondaryInterests = []
            industryContext = "General executive intelligence across all industries."
        }

        // 3. Create and persist UserPersona in SwiftData
        let persona = UserPersona(
            primaryIndustry: primaryIndustry,
            secondaryInterests: secondaryInterests,
            crossSectorTags: Array(capturedTagIds)
        )
        persona.industryContextDescription = industryContext

        modelContext.insert(persona)
        do {
            try modelContext.save()
            Logger.onboarding.info("UserPersona persisted to SwiftData")
        } catch {
            Logger.onboarding.error("Failed to persist UserPersona: \(error.localizedDescription)")
        }

        Logger.onboarding.info("""
        Persona created:
          Primary: \(primaryIndustry.sectorName)
          Sub-sectors: \(primaryIndustry.subSectors.map(\.name).joined(separator: ", "))
          Secondary: \(secondaryInterests.map(\.sectorName).joined(separator: ", "))
          Tags: \(Array(capturedTagIds).joined(separator: ", "))
          API Key: \(capturedKeyState == .valid ? "configured" : "not configured")
          Context: \(industryContext.prefix(80))...
        """)

        // 4. Mark onboarding complete
        appState.isOnboardingComplete = true
    }
}
