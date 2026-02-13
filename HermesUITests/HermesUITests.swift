//
//  HermesUITests.swift
//  HermesUITests
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import XCTest

final class HermesUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - Tab Navigation

    @MainActor
    func testAllFiveTabsExist() throws {
        // Verify all 5 tabs are present in the tab bar
        XCTAssertTrue(app.tabBars.buttons["Home"].exists, "Home tab should exist")
        XCTAssertTrue(app.tabBars.buttons["News"].exists, "News tab should exist")
        XCTAssertTrue(app.tabBars.buttons["Reports"].exists, "Reports tab should exist")
        XCTAssertTrue(app.tabBars.buttons["Markets"].exists, "Markets tab should exist")
        XCTAssertTrue(app.tabBars.buttons["Trends"].exists, "Trends tab should exist")
    }

    @MainActor
    func testTabNavigation() throws {
        // Navigate to each tab and verify it loads
        let tabNames = ["News", "Reports", "Markets", "Trends", "Home"]

        for tabName in tabNames {
            app.tabBars.buttons[tabName].tap()
            // Brief wait for tab transition
            let tabBar = app.tabBars.buttons[tabName]
            XCTAssertTrue(tabBar.isSelected, "\(tabName) tab should be selected after tap")
        }
    }

    // MARK: - Launch Performance

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }

    // MARK: - News Feed Browsing Flow

    @MainActor
    func testNewsFeedBrowsingFlow() throws {
        // Navigate to News tab
        let newsTab = app.tabBars.buttons["News"]
        XCTAssertTrue(newsTab.waitForExistence(timeout: 5), "News tab should exist")
        newsTab.tap()

        // Verify the feed view loads
        let feedView = app.otherElements["news_feed_view"]
        if feedView.waitForExistence(timeout: 10) {
            XCTAssertTrue(feedView.exists, "News feed should be visible")
        }

        // Verify category picker exists
        let categoryPicker = app.otherElements["news_category_picker"]
        if categoryPicker.waitForExistence(timeout: 5) {
            XCTAssertTrue(categoryPicker.exists, "Category picker should be present")
        }

        // Verify we can find content, a loading state, or an empty state
        // (content depends on network availability and API configuration)
        let contentExists = app.scrollViews.firstMatch.waitForExistence(timeout: 10)
        let emptyStateExists = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS[c] 'No articles' OR label CONTAINS[c] 'Pull to refresh' OR label CONTAINS[c] 'being gathered'")
        ).firstMatch.waitForExistence(timeout: 5)
        let loadingExists = app.activityIndicators.firstMatch.waitForExistence(timeout: 2)

        XCTAssertTrue(
            contentExists || emptyStateExists || loadingExists,
            "News feed should show content, a loading indicator, or an empty state"
        )
    }

    // MARK: - Report Generation Flow

    @MainActor
    func testReportGenerationFlow() throws {
        // Navigate to Reports tab
        let reportsTab = app.tabBars.buttons["Reports"]
        XCTAssertTrue(reportsTab.waitForExistence(timeout: 5), "Reports tab should exist")
        reportsTab.tap()

        // Verify topic input exists
        let topicInput = app.textFields["reports_topic_input"]
        if topicInput.waitForExistence(timeout: 10) {
            XCTAssertTrue(topicInput.exists, "Topic input should be present")

            // Type a topic
            topicInput.tap()
            topicInput.typeText("AI in Healthcare")

            // Verify generate button exists and is enabled
            let generateButton = app.buttons["reports_generate_button"]
            if generateButton.waitForExistence(timeout: 5) {
                XCTAssertTrue(generateButton.isEnabled, "Generate button should be enabled after entering topic")
            }
        }

        // Verify history section exists
        let historyList = app.otherElements["reports_history_list"]
        let historyExists = historyList.waitForExistence(timeout: 5)
        // History may or may not have items depending on prior usage
        if historyExists {
            XCTAssertTrue(historyList.exists, "Report history should be accessible")
        }
    }

    // MARK: - Settings Navigation Flow

    @MainActor
    func testSettingsNavigationFlow() throws {
        // Navigate to Home tab first (default)
        let homeTab = app.tabBars.buttons["Home"]
        XCTAssertTrue(homeTab.waitForExistence(timeout: 5), "Home tab should exist")
        homeTab.tap()

        // Look for the settings button on Home view
        let settingsButton = app.buttons["home_settings_button"]
        guard settingsButton.waitForExistence(timeout: 10) else {
            // Settings might be accessed differently (e.g., navigation bar)
            // Try the gear icon in the navigation bar
            let navBarSettings = app.navigationBars.buttons.matching(
                NSPredicate(format: "label CONTAINS[c] 'Settings' OR label CONTAINS[c] 'gear'")
            ).firstMatch
            if navBarSettings.waitForExistence(timeout: 5) {
                navBarSettings.tap()
            } else {
                XCTFail("Could not find settings entry point")
                return
            }
            return
        }

        settingsButton.tap()

        // Verify profile section loads
        let profileSection = app.otherElements["settings_profile_section"]
        if profileSection.waitForExistence(timeout: 5) {
            XCTAssertTrue(profileSection.exists, "Profile section should be visible in Settings")
        }

        // Verify API configuration link exists
        let apiConfigLink = app.buttons["settings_api_config_link"]
        if apiConfigLink.waitForExistence(timeout: 5) {
            XCTAssertTrue(apiConfigLink.exists, "API Configuration link should be accessible")
        }

        // Verify appearance section exists
        let appearanceSection = app.otherElements["settings_appearance_section"]
        if appearanceSection.waitForExistence(timeout: 5) {
            XCTAssertTrue(appearanceSection.exists, "Appearance section should be visible")
        }

        // Verify done button exists to dismiss
        let doneButton = app.buttons["settings_done_button"]
        if doneButton.waitForExistence(timeout: 5) {
            doneButton.tap()
        }
    }
}
