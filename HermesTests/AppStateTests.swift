//
//  AppStateTests.swift
//  HermesTests
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - App State Tests

@MainActor
struct AppStateTests {

    // MARK: - Tab Enum

    @Test("Tab enum has 5 cases")
    func tabCaseCount() {
        #expect(Tab.allCases.count == 5)
    }

    @Test("Tab rawValues match display names")
    func tabRawValues() {
        #expect(Tab.home.rawValue == "Home")
        #expect(Tab.news.rawValue == "News")
        #expect(Tab.reports.rawValue == "Reports")
        #expect(Tab.markets.rawValue == "Markets")
        #expect(Tab.trends.rawValue == "Trends")
    }

    @Test("Tab icons are valid SF Symbol names")
    func tabIcons() {
        #expect(Tab.home.icon == "house")
        #expect(Tab.news.icon == "newspaper")
        #expect(Tab.reports.icon == "doc.text")
        #expect(Tab.markets.icon == "chart.line.uptrend.xyaxis")
        #expect(Tab.trends.icon == "sparkles")
    }

    @Test("Tab selected icons use fill variants where available")
    func tabSelectedIcons() {
        #expect(Tab.home.selectedIcon == "house.fill")
        #expect(Tab.news.selectedIcon == "newspaper.fill")
        #expect(Tab.reports.selectedIcon == "doc.text.fill")
    }

    // MARK: - Depth Level

    @Test("DepthLevel has exactly 3 cases")
    func depthLevelCount() {
        #expect(DepthLevel.allCases.count == 3)
    }

    @Test("DepthLevel tokenMultiplier values are correct")
    func tokenMultiplierValues() {
        #expect(DepthLevel.brief.tokenMultiplier == 0.5)
        #expect(DepthLevel.standard.tokenMultiplier == 1.0)
        #expect(DepthLevel.deep.tokenMultiplier == 2.0)
    }

    @Test("DepthLevel ordering: brief < standard < deep")
    func tokenMultiplierOrdering() {
        #expect(DepthLevel.brief.tokenMultiplier < DepthLevel.standard.tokenMultiplier)
        #expect(DepthLevel.standard.tokenMultiplier < DepthLevel.deep.tokenMultiplier)
    }

    // MARK: - AppState Defaults

    @Test("AppState initializes with default values")
    func appStateDefaults() {
        // Clear any persisted state from previous test runs
        UserDefaults.standard.removeObject(forKey: "hermes.depth.level")
        UserDefaults.standard.removeObject(forKey: "hermes.onboarding.complete")
        
        let state = AppState()
        #expect(state.activeTab == .home)
        #expect(state.currentDepthLevel == .standard)
        #expect(state.isOffline == false)
    }

    @Test("AppState tab can be changed")
    func appStateTabChange() {
        let state = AppState()
        state.activeTab = .news
        #expect(state.activeTab == .news)

        state.activeTab = .trends
        #expect(state.activeTab == .trends)
    }

    @Test("AppState depth level can be changed")
    func appStateDepthChange() {
        let state = AppState()
        state.currentDepthLevel = .deep
        #expect(state.currentDepthLevel == .deep)

        state.currentDepthLevel = .brief
        #expect(state.currentDepthLevel == .brief)
    }
}
