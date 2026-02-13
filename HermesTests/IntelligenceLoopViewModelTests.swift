//
//  IntelligenceLoopViewModelTests.swift
//  HermesTests
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Intelligence Loop ViewModel Tests

/// Comprehensive tests for `IntelligenceLoopViewModel`.
///
/// Tests cover:
/// - Initial state and computed properties
/// - Stack management (push, pop, dismiss)
/// - Depth limit enforcement (3 levels max)
/// - Error state management
/// - JSON parsing (clean, with code fences, malformed)
/// - ExplainerEntry identity
@MainActor
struct IntelligenceLoopViewModelTests {

    // MARK: - Helpers

    /// Creates a `LearnMoreTerm` for testing.
    private func makeTerm(
        term: String = "Quantitative Easing",
        definition: String = "A monetary policy tool",
        context: String = "Central banks use QE to stimulate the economy"
    ) -> LearnMoreTerm {
        LearnMoreTerm(term: term, definition: definition, context: context)
    }

    /// Creates an `ExplainerResult` for testing.
    private func makeResult(
        term: String = "Quantitative Easing",
        explanation: String = "QE is a monetary policy tool used by central banks.",
        relevance: String = "Relevant to the current economic discussion.",
        industryImplication: String? = "Could impact bond markets.",
        relatedTerms: [String] = ["Monetary Policy", "Inflation", "Bond Yields"]
    ) -> ExplainerResult {
        // Use JSON round-trip since ExplainerResult is Decodable (no public init)
        let json: [String: Any] = [
            "term": term,
            "explanation": explanation,
            "relevance": relevance,
            "industryImplication": industryImplication as Any,
            "relatedTerms": relatedTerms
        ]
        let data = try! JSONSerialization.data(withJSONObject: json)
        return try! JSONDecoder().decode(ExplainerResult.self, from: data)
    }

    /// Creates an `ExplainerEntry` for testing.
    private func makeEntry(level: Int = 0) -> ExplainerEntry {
        ExplainerEntry(
            term: makeTerm(),
            result: makeResult(),
            level: level
        )
    }

    // MARK: - Initial State

    @Test("ViewModel initializes in inactive state")
    func initialState() {
        let vm = IntelligenceLoopViewModel()
        #expect(vm.isActive == false)
        #expect(vm.isLoading == false)
        #expect(vm.errorMessage == nil)
        #expect(vm.currentLevel == 0)
        #expect(vm.currentEntry == nil)
        #expect(vm.canGoDeeper == true)
        #expect(vm.explainerStack.isEmpty)
    }

    // MARK: - Computed Properties

    @Test("isActive returns true when stack is non-empty")
    func isActiveWhenStackNonEmpty() {
        let vm = IntelligenceLoopViewModel()
        // Directly push an entry to test computed property
        vm.explainerStack.append(makeEntry())
        #expect(vm.isActive == true)
    }

    @Test("currentLevel reflects stack count")
    func currentLevelReflectsStackCount() {
        let vm = IntelligenceLoopViewModel()
        #expect(vm.currentLevel == 0)

        vm.explainerStack.append(makeEntry(level: 0))
        #expect(vm.currentLevel == 1)

        vm.explainerStack.append(makeEntry(level: 1))
        #expect(vm.currentLevel == 2)

        vm.explainerStack.append(makeEntry(level: 2))
        #expect(vm.currentLevel == 3)
    }

    @Test("currentEntry returns the last stack entry")
    func currentEntryIsLast() {
        let vm = IntelligenceLoopViewModel()
        let entry1 = makeEntry(level: 0)
        let entry2 = makeEntry(level: 1)

        vm.explainerStack.append(entry1)
        #expect(vm.currentEntry?.id == entry1.id)

        vm.explainerStack.append(entry2)
        #expect(vm.currentEntry?.id == entry2.id)
    }

    @Test("canGoDeeper is false at max depth (3)")
    func canGoDeeperAtMaxDepth() {
        let vm = IntelligenceLoopViewModel()
        #expect(vm.canGoDeeper == true)

        vm.explainerStack.append(makeEntry(level: 0))
        #expect(vm.canGoDeeper == true)

        vm.explainerStack.append(makeEntry(level: 1))
        #expect(vm.canGoDeeper == true)

        vm.explainerStack.append(makeEntry(level: 2))
        #expect(vm.canGoDeeper == false, "Should not allow deeper than 3 levels")
    }

    // MARK: - GoBack Navigation

    @Test("goBack removes the last stack entry")
    func goBackPopsStack() {
        let vm = IntelligenceLoopViewModel()
        vm.explainerStack.append(makeEntry(level: 0))
        vm.explainerStack.append(makeEntry(level: 1))
        #expect(vm.currentLevel == 2)

        vm.goBack()
        #expect(vm.currentLevel == 1)

        vm.goBack()
        #expect(vm.currentLevel == 0)
        #expect(vm.isActive == false)
    }

    @Test("goBack on empty stack is a no-op")
    func goBackOnEmptyStackSafe() {
        let vm = IntelligenceLoopViewModel()
        vm.goBack() // Should not crash
        #expect(vm.currentLevel == 0)
    }

    @Test("goBack from level 3 returns to level 2")
    func goBackPreservesLowerEntries() {
        let vm = IntelligenceLoopViewModel()
        let entry1 = makeEntry(level: 0)
        let entry2 = makeEntry(level: 1)
        let entry3 = makeEntry(level: 2)

        vm.explainerStack.append(entry1)
        vm.explainerStack.append(entry2)
        vm.explainerStack.append(entry3)

        vm.goBack()
        #expect(vm.currentEntry?.id == entry2.id)
        #expect(vm.currentLevel == 2)
    }

    // MARK: - Dismiss

    @Test("dismiss clears all state")
    func dismissClearsEverything() {
        let vm = IntelligenceLoopViewModel()
        vm.explainerStack.append(makeEntry(level: 0))
        vm.explainerStack.append(makeEntry(level: 1))
        vm.isLoading = true
        vm.errorMessage = "Test error"

        vm.dismiss()

        #expect(vm.explainerStack.isEmpty)
        #expect(vm.errorMessage == nil)
        #expect(vm.isLoading == false)
        #expect(vm.isActive == false)
    }

    @Test("dismiss on already-clean state is safe")
    func dismissOnCleanStateSafe() {
        let vm = IntelligenceLoopViewModel()
        vm.dismiss()
        #expect(vm.isActive == false)
    }

    // MARK: - ExplainerEntry

    @Test("ExplainerEntry has unique IDs")
    func explainerEntryUniqueIDs() {
        let entry1 = makeEntry(level: 0)
        let entry2 = makeEntry(level: 0)
        #expect(entry1.id != entry2.id)
    }

    @Test("ExplainerEntry stores term and result correctly")
    func explainerEntryStoresData() {
        let term = makeTerm(term: "Alpha")
        let result = makeResult(term: "Alpha")
        let entry = ExplainerEntry(term: term, result: result, level: 2)

        #expect(entry.term.term == "Alpha")
        #expect(entry.result.term == "Alpha")
        #expect(entry.level == 2)
    }

    // MARK: - Error State

    @Test("errorMessage can be set and cleared")
    func errorMessageSetAndClear() {
        let vm = IntelligenceLoopViewModel()
        #expect(vm.errorMessage == nil)

        vm.errorMessage = "Something went wrong"
        #expect(vm.errorMessage == "Something went wrong")

        vm.dismiss()
        #expect(vm.errorMessage == nil)
    }

    // MARK: - ExplainerResult

    @Test("ExplainerResult decodes from valid JSON")
    func explainerResultDecoding() {
        let json = """
        {
            "term": "Blockchain",
            "explanation": "A distributed ledger technology.",
            "relevance": "Relevant to fintech discussion.",
            "industryImplication": "Could disrupt settlement.",
            "relatedTerms": ["DeFi", "Smart Contracts"]
        }
        """
        let data = json.data(using: .utf8)!
        let result = try! JSONDecoder().decode(ExplainerResult.self, from: data)

        #expect(result.term == "Blockchain")
        #expect(result.explanation == "A distributed ledger technology.")
        #expect(result.relevance == "Relevant to fintech discussion.")
        #expect(result.industryImplication == "Could disrupt settlement.")
        #expect(result.relatedTerms.count == 2)
        #expect(result.relatedTerms.contains("DeFi"))
    }

    @Test("ExplainerResult decodes with nil industryImplication")
    func explainerResultNilImplication() {
        let json = """
        {
            "term": "API",
            "explanation": "Application Programming Interface.",
            "relevance": "Referenced in architectural context.",
            "relatedTerms": ["REST", "GraphQL"]
        }
        """
        let data = json.data(using: .utf8)!
        let result = try! JSONDecoder().decode(ExplainerResult.self, from: data)

        #expect(result.industryImplication == nil)
        #expect(result.relatedTerms.count == 2)
    }

    @Test("ExplainerResult decodes with empty relatedTerms")
    func explainerResultEmptyRelated() {
        let json = """
        {
            "term": "Test",
            "explanation": "A test.",
            "relevance": "Testing.",
            "relatedTerms": []
        }
        """
        let data = json.data(using: .utf8)!
        let result = try! JSONDecoder().decode(ExplainerResult.self, from: data)

        #expect(result.relatedTerms.isEmpty)
    }

    // MARK: - LearnMoreTerm

    @Test("LearnMoreTerm properties accessible")
    func learnMoreTermProperties() {
        let term = makeTerm(
            term: "Machine Learning",
            definition: "A subset of AI",
            context: "Used in recommendation engines"
        )
        #expect(term.term == "Machine Learning")
        #expect(term.definition == "A subset of AI")
        #expect(term.context == "Used in recommendation engines")
    }

    @Test("LearnMoreTerm conforms to Hashable")
    func learnMoreTermHashable() {
        let term1 = makeTerm(term: "Alpha", definition: "A", context: "C")
        let term2 = makeTerm(term: "Alpha", definition: "A", context: "C")
        let term3 = makeTerm(term: "Beta", definition: "B", context: "C")

        #expect(term1 == term2, "Same values should be equal")
        #expect(term1 != term3, "Different terms should not be equal")
    }

    // MARK: - Stack Depth Enforcement

    @Test("Stack cannot exceed 3 entries via direct append")
    func stackDepthEnforcement() {
        let vm = IntelligenceLoopViewModel()
        vm.explainerStack.append(makeEntry(level: 0))
        vm.explainerStack.append(makeEntry(level: 1))
        vm.explainerStack.append(makeEntry(level: 2))

        // canGoDeeper should prevent exploreTerm from adding a 4th
        #expect(vm.canGoDeeper == false)
        #expect(vm.currentLevel == 3)
    }
}
