//
//  ReportsViewModelTests.swift
//  HermesTests
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Reports ViewModel Tests

/// Tests for ReportsViewModel logic that doesn't require SwiftData.
/// PDF export and Report model tests need a full integration test context.
@MainActor
struct ReportsViewModelTests {

    // MARK: - Initialization

    @Test("ReportsViewModel initializes with suggested topics")
    func suggestedTopicsPopulated() {
        let vm = ReportsViewModel()
        #expect(!vm.suggestedTopics.isEmpty)
        #expect(vm.suggestedTopics.count >= 5, "Should have at least 5 suggested topics")
    }

    @Test("ReportsViewModel initializes in idle state")
    func initialState() {
        let vm = ReportsViewModel()
        #expect(vm.topicText.isEmpty)
        #expect(vm.isGenerating == false)
        #expect(vm.streamedContent.isEmpty)
        #expect(vm.generationError == nil)
        #expect(vm.showGeneration == false)
        #expect(vm.showResult == false)
    }

    // MARK: - Cancel Generation

    @Test("cancelGeneration resets all generation state")
    func cancelResetsState() {
        let vm = ReportsViewModel()
        // Simulate generation in progress
        vm.isGenerating = true
        vm.streamedContent = "Some partial content"
        vm.showGeneration = true

        vm.cancelGeneration()

        #expect(vm.isGenerating == false)
        #expect(vm.streamedContent.isEmpty)
        #expect(vm.showGeneration == false)
    }

    // MARK: - Start Generation Guards

    @Test("startGeneration does nothing with empty topic")
    func emptyTopicNoGeneration() {
        let vm = ReportsViewModel()
        vm.topicText = "   "
        vm.startGeneration()

        #expect(vm.isGenerating == false)
    }

    // MARK: - Suggested Topics

    @Test("Suggested topics are non-empty descriptive strings")
    func suggestedTopicsValid() {
        let vm = ReportsViewModel()
        for topic in vm.suggestedTopics {
            #expect(!topic.isEmpty, "Each suggested topic should be non-empty")
            #expect(topic.count > 5, "Topics should be descriptive, not just abbreviations")
        }
    }

    @Test("Suggested topics are unique")
    func suggestedTopicsUnique() {
        let vm = ReportsViewModel()
        let unique = Set(vm.suggestedTopics)
        #expect(unique.count == vm.suggestedTopics.count, "All topics should be unique")
    }
}
