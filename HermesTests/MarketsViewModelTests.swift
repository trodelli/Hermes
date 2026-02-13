//
//  MarketsViewModelTests.swift
//  HermesTests
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import Testing
import Foundation
@testable import Hermes

// MARK: - Markets ViewModel Tests

@MainActor
struct MarketsViewModelTests {

    // MARK: - Markets Tab

    @Test("MarketsTab has 2 cases")
    func marketTabCount() {
        #expect(MarketsTab.allCases.count == 2)
    }

    @Test("MarketsTab display names are correct")
    func marketTabNames() {
        #expect(MarketsTab.markets.displayName == "Markets")
        #expect(MarketsTab.maDeals.displayName == "M&A Deals")
    }

    @Test("MarketsTab icons are valid")
    func marketTabIcons() {
        #expect(!MarketsTab.markets.icon.isEmpty)
        #expect(!MarketsTab.maDeals.icon.isEmpty)
    }

    // MARK: - Initialization

    @Test("MarketsViewModel initializes in loading state")
    func initialState() {
        let vm = MarketsViewModel()
        #expect(vm.isLoading == true)
        #expect(vm.isRefreshing == false)
        #expect(vm.selectedTab == .markets)
        #expect(vm.watchList.isEmpty)
        #expect(vm.indexes.isEmpty)
        #expect(vm.industryStocks.isEmpty)
        #expect(vm.deals.isEmpty)
    }
}
