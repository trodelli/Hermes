//
//  ReportsView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 - Added keyboard dismissal on scroll and
//  tap-outside, preventing user from getting stuck with keyboard up.
//

import SwiftUI
import SwiftData

// MARK: - Reports View

/// The main Reports tab — topic entry, suggestions, and report history.
///
/// Provides the entry point for generating executive intelligence
/// reports. Users can type a custom topic, tap a suggestion chip,
/// or revisit previously generated reports.
///
/// Navigation flow:
/// 1. Topic entry → Scope preview (sheet)
/// 2. Scope preview → Generation (streaming view)
/// 3. Generation complete → Result view
/// 4. History tap → Result view (existing report)
///
/// - SeeAlso: `ReportsViewModel` for business logic
/// - SeeAlso: Technical Architecture Document §9.3
struct ReportsView: View {
    @State private var viewModel = ReportsViewModel()
    @State private var showFullHistory = false
    @FocusState private var isTopicFieldFocused: Bool
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.sectionSpacing) {

                    // MARK: Topic Input
                    topicInputSection

                    // MARK: Suggested Topics
                    suggestedTopicsSection

                    // MARK: Recent Reports
                    recentReportsSection
                }
                .padding(.horizontal, HermesDesign.Spacing.contentMargin)
                .padding(.vertical, HermesDesign.Spacing.md)
            }
            .scrollDismissesKeyboard(.interactively)
            .onTapGesture { isTopicFieldFocused = false }
            .navigationTitle("Reports")
            .toolbarBackground(.visible, for: .tabBar)
            .task { viewModel.loadReports(modelContext: modelContext, appState: appState) }
            // MARK: Intelligence Loop — Learn More → Report Deep Link
            .onChange(of: appState.pendingReportTopic) { _, newTopic in
                if let topic = newTopic, !topic.isEmpty {
                    viewModel.topicText = topic
                    appState.pendingReportTopic = nil
                }
            }
            .onAppear {
                // Handle race: tab switch may mount view after topic is set
                if let topic = appState.pendingReportTopic, !topic.isEmpty {
                    viewModel.topicText = topic
                    appState.pendingReportTopic = nil
                }
            }

            // MARK: Scope Preview Sheet
            .sheet(isPresented: $viewModel.showScopePreview) {
                ReportScopePreview(
                    topic: viewModel.topicText,
                    onGenerate: { viewModel.startGeneration() },
                    onModify: { viewModel.showScopePreview = false }
                )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }

            // MARK: Navigation — Generation
            .navigationDestination(isPresented: $viewModel.showGeneration) {
                ReportGenerationView(
                    topic: viewModel.topicText,
                    streamedContent: viewModel.streamedContent,
                    isGenerating: viewModel.isGenerating,
                    outputTokens: viewModel.outputTokens,
                    generationError: viewModel.generationError,
                    onCancel: { viewModel.cancelGeneration() }
                )
            }

            // MARK: Navigation — Result
            .navigationDestination(isPresented: $viewModel.showResult) {
                if let report = viewModel.completedReport {
                    ReportResultView(
                        report: report,
                        onDelete: { viewModel.deleteReport($0) },
                        onToggleSaved: { viewModel.toggleSaved($0) }
                    )
                }
            }

            // MARK: Navigation — Full History
            .navigationDestination(isPresented: $showFullHistory) {
                ReportHistoryView(
                    reports: viewModel.reports,
                    onSelect: { viewModel.selectReport($0) },
                    onDelete: { viewModel.deleteReport($0) }
                )
                .navigationTitle("Report History")
            }
        }
    }

    // MARK: - Topic Input Section

    private var topicInputSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            HStack(spacing: HermesDesign.Spacing.sm) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)

                TextField("What would you like to explore?", text: $viewModel.topicText)
                    .font(.hermesBody)
                    .textInputAutocapitalization(.sentences)
                    .focused($isTopicFieldFocused)
                    .submitLabel(.go)
                    .onSubmit { viewModel.prepareGeneration() }
                    .accessibilityIdentifier(AccessibilityID.Reports.topicInput)

                if !viewModel.topicText.isEmpty {
                    Button {
                        viewModel.topicText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .padding(HermesDesign.Spacing.md)
            .background(.regularMaterial)
            .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard))

            // Generate button — visible when topic is entered
            if !viewModel.topicText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button {
                    viewModel.prepareGeneration()
                } label: {
                    Label("Generate Report", systemImage: "sparkles")
                        .font(.hermesBody.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, HermesDesign.Spacing.md)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.hermesAccent)
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(HermesDesign.Motion.spring, value: viewModel.topicText.isEmpty)
                .hermesAccessibleButton(
                    AccessibilityID.Reports.generateButton,
                    label: "Generate Report",
                    hint: "Creates an executive intelligence report on the entered topic"
                )
            }
        }
    }

    // MARK: - Suggested Topics Section

    private var suggestedTopicsSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            Text("Suggested Topics")
                .font(.hermesSubheadline)

            // Flow layout using wrapping HStacks
            FlowLayout(spacing: HermesDesign.Spacing.sm) {
                ForEach(viewModel.suggestedTopics, id: \.self) { topic in
                    TopicSuggestionChip(topic: topic) {
                        viewModel.selectSuggestion(topic)
                    }
                }
            }
        }
    }

    // MARK: - Recent Reports Section

    private var recentReportsSection: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.lg) {
            HStack {
                Text("Recent Reports")
                    .font(.hermesSubheadline)

                Spacer()

                if viewModel.reports.count > 3 {
                    Button("See All") {
                        showFullHistory = true
                    }
                    .font(.hermesCaption)
                    .foregroundStyle(Color.hermesAccent)
                }
            }

            ReportHistoryView(
                reports: Array(viewModel.reports.prefix(5)),
                onSelect: { viewModel.selectReport($0) },
                onDelete: { viewModel.deleteReport($0) }
            )
            .accessibilityIdentifier(AccessibilityID.Reports.historyList)
        }
    }
}

// MARK: - Previews

#Preview {
    ReportsView()
        .modelContainer(PersistenceController.preview().container!)
        .environment(AppState())
}
