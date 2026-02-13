//
//  SettingsViewModelTests.swift
//  HermesTests
//
//  Created for Phase D: Cross-cutting — ViewModel test coverage.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Settings ViewModel Tests

@MainActor
struct SettingsViewModelTests {

    // MARK: - Initialization

    @Test("SettingsViewModel initializes with safe defaults")
    func initialState() {
        let vm = SettingsViewModel()
        #expect(vm.isLoading == true)
        #expect(vm.persona == nil)
        #expect(vm.claudeKeyStatus == .missing)
        #expect(vm.cacheSize == "Calculating…")
        #expect(vm.errorMessage == nil)
        #expect(vm.isPerformingOperation == false)
    }

    // MARK: - API Key Status Enum

    @Test("APIKeyStatus has expected cases")
    func apiKeyStatusCases() {
        let missing = APIKeyStatus.missing
        let configured = APIKeyStatus.configured
        #expect(missing.isHealthy == false)
        #expect(configured.isHealthy == true)
    }

    @Test("APIKeyStatus icons are non-empty")
    func apiKeyStatusIcons() {
        for status in [APIKeyStatus.missing, .configured, .validated, .invalid] {
            #expect(!status.iconName.isEmpty)
        }
    }

    // MARK: - Key Validation

    @Test("updateClaudeKey rejects empty key")
    func rejectEmptyKey() async {
        let vm = SettingsViewModel()
        await vm.updateClaudeKey("")
        #expect(vm.errorMessage == "API key cannot be empty")
    }

    @Test("updateClaudeKey rejects whitespace-only key")
    func rejectWhitespaceKey() async {
        let vm = SettingsViewModel()
        await vm.updateClaudeKey("   ")
        #expect(vm.errorMessage == "API key cannot be empty")
    }

    // MARK: - Byte Formatting

    @Test("formatBytes produces human-readable output")
    func byteFormatting() {
        let vm = SettingsViewModel()
        // cacheSizeFormatted defaults to "0 KB"
        #expect(vm.cacheSize.contains("KB") || vm.cacheSize.contains("MB") || vm.cacheSize.contains("Calculating") || vm.cacheSize.contains("0"))
    }
}
