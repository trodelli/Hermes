//
//  HomeViewModelTests.swift
//  HermesTests
//
//  Created for Phase D: Cross-cutting — ViewModel test coverage.
//

import Testing
import Foundation
import SwiftData
@testable import Hermes

// MARK: - Home ViewModel Tests

@MainActor
struct HomeViewModelTests {

    // MARK: - Initialization

    @Test("HomeViewModel initializes in loading state")
    func initialState() {
        let vm = HomeViewModel()
        #expect(vm.isLoading == true)
        #expect(vm.isRefreshing == false)
        #expect(vm.isBriefingLoading == false)
        #expect(vm.featuredItem == nil)
        #expect(vm.topReads.isEmpty)
        #expect(vm.marketSnapshot.isEmpty)
        #expect(vm.trendTopics.isEmpty)
        #expect(vm.morningBriefing == nil)
        #expect(vm.errorMessage == nil)
    }

    // MARK: - Trend Topics

    @Test("TrendTopic model captures all fields")
    func trendTopicModel() {
        let topic = TrendTopic(name: "AI", articleCount: 42, sentiment: "Positive", icon: "brain")
        #expect(topic.name == "AI")
        #expect(topic.articleCount == 42)
        #expect(topic.sentiment == "Positive")
        #expect(topic.icon == "brain")
    }

    @Test("TrendTopic is identifiable")
    func trendTopicIdentifiable() {
        let topic = TrendTopic(name: "Tech", articleCount: 10, sentiment: "Neutral", icon: "gear")
        #expect(!topic.id.uuidString.isEmpty)
    }

    // MARK: - Morning Briefing

    @Test("MorningBriefing preview has all required fields")
    func briefingPreview() {
        let preview = MorningBriefing.preview
        #expect(!preview.greeting.isEmpty)
        #expect(!preview.date.isEmpty)
        #expect(!preview.executiveSummary.isEmpty)
    }

    // MARK: - Briefing Session

    @Test("BriefingSession.current returns a valid session")
    func briefingSession() {
        let session = BriefingSession.current
        #expect(!session.greeting.isEmpty)
    }

    // MARK: - Guard Logic

    @Test("loadData only runs once (guard isLoading)")
    func loadOnce() async throws {
        let vm = HomeViewModel()
        let context = try TestContainer.createContext()
        let appState = AppState()

        // First call sets isLoading=false
        await vm.loadData(modelContext: context, appState: appState)
        #expect(vm.isLoading == false)

        // Calling again should be a no-op (guard prevents re-load)
        let briefingBefore = vm.morningBriefing
        await vm.loadData(modelContext: context, appState: appState)
        #expect(vm.morningBriefing?.greeting == briefingBefore?.greeting)
    }
}
