//
//  OnboardingContainerView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI

// MARK: - Onboarding Step

/// The sequential steps of the onboarding wizard.
enum OnboardingStep: Int, CaseIterable, Comparable {
    case welcome = 0
    case yourWorld
    case refine
    case yourHorizons
    case apiKey
    case confirmation

    static func < (lhs: OnboardingStep, rhs: OnboardingStep) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// Steps that show the progress indicator (steps 1–4 of the wizard content).
    var showsProgress: Bool {
        switch self {
        case .yourWorld, .refine, .yourHorizons, .apiKey: true
        case .welcome, .confirmation: false
        }
    }

    /// 1-based index for progress display (steps 1–4).
    var progressIndex: Int {
        switch self {
        case .welcome: 0
        case .yourWorld: 1
        case .refine: 2
        case .yourHorizons: 3
        case .apiKey: 4
        case .confirmation: 0
        }
    }

    /// Total count of progress-tracked steps.
    static let progressStepCount = 4
}

// MARK: - Onboarding Container View

/// The container view managing the complete onboarding flow.
///
/// Hosts all six screens and provides step-based navigation
/// with animated transitions and an optional progress indicator.
struct OnboardingContainerView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel = OnboardingViewModel()

    /// Tracks navigation direction to animate transitions correctly.
    @State private var isMovingForward = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            // Step content
            Group {
                switch viewModel.currentStep {
                case .welcome:
                    WelcomeView {
                        advance()
                    }

                case .yourWorld:
                    YourWorldView(
                        sectors: viewModel.sectors,
                        selectedSectorId: $viewModel.selectedSectorId
                    ) {
                        advance()
                    } onSkip: {
                        advance()
                    }

                case .refine:
                    RefineView(
                        sectorName: viewModel.selectedSectorName,
                        subSectors: viewModel.selectedSectorSubSectors,
                        selectedSubSectorIds: $viewModel.selectedSubSectorIds
                    ) {
                        advance()
                    } onSkip: {
                        // Keep all sub-sectors and advance
                        advance()
                    } onBack: {
                        goBack()
                    }

                case .yourHorizons:
                    YourHorizonsView(
                        sectors: viewModel.remainingSectors,
                        crossSectorTags: viewModel.crossSectorTags,
                        selectedSectorIds: $viewModel.secondaryInterestIds,
                        selectedTagIds: $viewModel.selectedCrossSectorTagIds
                    ) {
                        advance()
                    } onSkip: {
                        advance()
                    } onBack: {
                        goBack()
                    }

                case .apiKey:
                    APIKeyView(
                        selectedProvider: $viewModel.selectedProvider,
                        apiKey: $viewModel.apiKey,
                        validationState: viewModel.apiKeyValidationState,
                        onValidate: {
                            Task { await viewModel.validateAPIKey() }
                        },
                        onContinue: {
                            advance()
                        },
                        onSkip: {
                            advance()
                        },
                        onBack: {
                            goBack()
                        }
                    )

                case .confirmation:
                    ConfirmationView(
                        primaryIndustryName: viewModel.selectedSectorName,
                        subSectorNames: viewModel.selectedSubSectorNames,
                        secondaryInterestNames: viewModel.secondaryInterestNames,
                        hasAPIKey: !viewModel.apiKey.isEmpty && viewModel.apiKeyValidationState == .valid
                    ) {
                        Task { await viewModel.completeOnboarding(appState: appState, modelContext: modelContext) }
                    } onBack: {
                        goBack()
                    }
                }
            }
            .transition(reduceMotion ? .opacity : .asymmetric(
                insertion: .move(edge: isMovingForward ? .trailing : .leading).combined(with: .opacity),
                removal: .move(edge: isMovingForward ? .leading : .trailing).combined(with: .opacity)
            ))

            // Progress indicator (shown for steps 1–4)
            if viewModel.currentStep.showsProgress {
                progressBar
                    .transition(.opacity)
            }
        }
        .animation(
            reduceMotion ? .none : .easeInOut(duration: HermesDesign.Motion.standard),
            value: viewModel.currentStep
        )
        .task {
            await viewModel.loadTaxonomy()
        }
    }

    // MARK: - Progress Bar

    private var progressBar: some View {
        HStack(spacing: HermesDesign.Spacing.xs) {
            ForEach(1...OnboardingStep.progressStepCount, id: \.self) { step in
                Capsule()
                    .fill(step <= viewModel.currentStep.progressIndex ? Color.hermesAccent : Color(.systemGray4))
                    .frame(height: 3)
                    .animation(.easeInOut(duration: HermesDesign.Motion.quick), value: viewModel.currentStep)
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        .padding(.top, HermesDesign.Spacing.sm)
        .accessibilityIdentifier(AccessibilityID.Onboarding.pageIndicator)
        .accessibilityLabel("Step \(viewModel.currentStep.progressIndex) of \(OnboardingStep.progressStepCount)")
    }

    // MARK: - Navigation

    private func advance() {
        guard var nextStep = OnboardingStep(rawValue: viewModel.currentStep.rawValue + 1) else {
            return
        }

        // Skip the Refine step if no primary sector is selected —
        // there are no sub-sectors to refine.
        if nextStep == .refine && viewModel.selectedSectorId == nil {
            nextStep = .yourHorizons
        }

        // Populate sub-sector selections when entering the refine step
        if nextStep == .refine {
            viewModel.populateSubSectorSelections()
        }

        isMovingForward = true
        viewModel.currentStep = nextStep
    }

    private func goBack() {
        guard var previousStep = OnboardingStep(rawValue: viewModel.currentStep.rawValue - 1),
              previousStep != .welcome else {
            // Don't go back past YourWorld (welcome is auto-advancing, not useful to revisit)
            return
        }

        // Skip back over Refine if no sector is selected (nothing to refine)
        if previousStep == .refine && viewModel.selectedSectorId == nil {
            previousStep = .yourWorld
        }

        isMovingForward = false
        viewModel.currentStep = previousStep
    }
}
