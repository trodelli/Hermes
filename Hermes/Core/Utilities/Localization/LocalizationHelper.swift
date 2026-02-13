//
//  LocalizationHelper.swift
//  Hermes
//
//  Created for Phase 20: Accessibility & Internationalization
//
//  Convenience structure for programmatic string access in non-SwiftUI
//  contexts. SwiftUI `Text("key")` views automatically use the String
//  Catalog, but alert messages, accessibility labels in code, and
//  dynamic formatting need explicit `String(localized:)` calls.
//
//  - SeeAlso: `Resources/Localizable.xcstrings` for the string catalog
//  - SeeAlso: Apple Developer — "Localizing and varying text with a
//    string catalog"

import Foundation

// MARK: - Localized Strings

/// Namespace for localized string access in non-SwiftUI contexts.
///
/// ```swift
/// // In code (not in SwiftUI Text):
/// let title = L10n.Home.topReads
/// let count = L10n.articleCount(5)
/// ```
///
/// In SwiftUI, prefer `Text("home.topReads")` — it automatically
/// resolves from the String Catalog.
enum L10n {

    // MARK: - Tab Titles

    enum Tab {
        static let home = String(localized: "tab.home")
        static let news = String(localized: "tab.news")
        static let markets = String(localized: "tab.markets")
        static let trends = String(localized: "tab.trends")
        static let reports = String(localized: "tab.reports")
    }

    // MARK: - Home

    enum Home {
        static let goodMorning = String(localized: "home.goodMorning")
        static let morningBriefing = String(localized: "home.morningBriefing")
        static let topReads = String(localized: "home.topReads")
        static let marketSnapshot = String(localized: "home.marketSnapshot")
        static let trendSpotlight = String(localized: "home.trendSpotlight")
        static let onThisDay = String(localized: "home.onThisDay")
        static let featuredIntelligence = String(localized: "home.featuredIntelligence")
        static let listenButton = String(localized: "home.listenButton")
        static let collections = String(localized: "home.collections")
    }

    // MARK: - News

    enum News {
        static let feedEmpty = String(localized: "news.feedEmpty")
        static let pullToRefresh = String(localized: "news.pullToRefresh")
    }

    // MARK: - Markets

    enum Markets {
        static let title = String(localized: "markets.title")
        static let marketData = String(localized: "markets.marketData")
        static let maDeals = String(localized: "markets.maDeals")
    }

    // MARK: - Trends

    enum Trends {
        static let title = String(localized: "trends.title")
    }

    // MARK: - Reports

    enum Reports {
        static let title = String(localized: "reports.title")
        static let generateButton = String(localized: "reports.generateButton")
        static let topicPlaceholder = String(localized: "reports.topicPlaceholder")
        static let recentReports = String(localized: "reports.recentReports")
        static let suggestedTopics = String(localized: "reports.suggestedTopics")
    }

    // MARK: - Settings

    enum Settings {
        static let title = String(localized: "settings.title")
        static let done = String(localized: "settings.done")
        static let appearance = String(localized: "settings.appearance")
        static let system = String(localized: "settings.system")
        static let light = String(localized: "settings.light")
        static let dark = String(localized: "settings.dark")
        static let reduceMotion = String(localized: "settings.reduceMotion")
        static let highContrast = String(localized: "settings.highContrast")
        static let contentPreferences = String(localized: "settings.contentPreferences")
        static let notifications = String(localized: "settings.notifications")
        static let apiConfiguration = String(localized: "settings.apiConfiguration")
        static let dataPrivacy = String(localized: "settings.dataPrivacy")
        static let about = String(localized: "settings.about")
        static let clearCache = String(localized: "settings.clearCache")
        static let resetPersonalization = String(localized: "settings.resetPersonalization")
        static let editProfile = String(localized: "settings.editProfile")
    }

    // MARK: - Onboarding

    enum Onboarding {
        static let welcomeTitle = String(localized: "onboarding.welcome.title")
        static let welcomeTagline = String(localized: "onboarding.welcome.tagline")
        static let beginSetup = String(localized: "onboarding.welcome.begin")
        static let continueButton = String(localized: "onboarding.continue")
        static let skip = String(localized: "onboarding.skip")
    }

    // MARK: - Common

    enum Common {
        static let save = String(localized: "common.save")
        static let cancel = String(localized: "common.cancel")
        static let delete = String(localized: "common.delete")
        static let retry = String(localized: "common.retry")
        static let share = String(localized: "common.share")
        static let loading = String(localized: "common.loading")
        static let error = String(localized: "common.error")
    }

    // MARK: - Accessibility

    enum Accessibility {
        static let aiEnhanced = String(localized: "accessibility.aiEnhanced")
        static let saved = String(localized: "accessibility.saved")
        static let expandCard = String(localized: "accessibility.expandCard")
        static let selected = String(localized: "accessibility.selected")
        static let notSelected = String(localized: "accessibility.notSelected")
        static let expanded = String(localized: "accessibility.expanded")
        static let collapsed = String(localized: "accessibility.collapsed")
    }

    // MARK: - Formatted Strings

    /// Returns a pluralized article count string: "1 article", "5 articles"
    static func articleCount(_ count: Int) -> String {
        String(localized: "articles.count", defaultValue: "\(count) articles")
    }

    /// Returns a reading time string: "3 min read"
    static func readingTime(minutes: Int) -> String {
        String(localized: "readingTime.minutes", defaultValue: "\(minutes) min read")
    }

    /// Returns a pending actions string: "1 action pending", "3 actions pending"
    static func offlineActionsPending(_ count: Int) -> String {
        String(localized: "offline.actionsPending", defaultValue: "\(count) actions pending")
    }
}

// MARK: - Locale-Aware Formatters

extension L10n {

    /// Locale-aware number formatter for financial data.
    static let currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.maximumFractionDigits = HermesDesign.Market.priceDecimalPlaces
        return formatter
    }()

    /// Locale-aware percentage formatter.
    static let percentFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .percent
        formatter.maximumFractionDigits = HermesDesign.Market.percentDecimalPlaces
        formatter.multiplier = 1  // Values already in percentage form
        return formatter
    }()

    /// Locale-aware relative date formatter.
    static let relativeDateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()
}
