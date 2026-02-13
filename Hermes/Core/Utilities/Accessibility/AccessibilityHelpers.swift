//
//  AccessibilityHelpers.swift
//  Hermes
//
//  Phase 20: Accessibility & Internationalization
//
//  Reusable accessibility modifiers and type-safe identifier constants.
//  Every interactive element in Hermes should use a constant from
//  `AccessibilityID` for its `.accessibilityIdentifier`, ensuring
//  consistency across VoiceOver, keyboard navigation, and UI tests.
//

import SwiftUI

// MARK: - Accessibility Identifiers

/// Type-safe, namespaced accessibility identifiers for every interactive
/// element in Hermes. Organized by feature area to match the project's
/// feature-based architecture.
///
/// Usage:
/// ```swift
/// Button("Save") { ... }
///     .accessibilityIdentifier(AccessibilityID.News.saveButton)
/// ```
enum AccessibilityID {

    // MARK: - Tab Bar

    enum TabBar {
        static let home = "tab_home"
        static let news = "tab_news"
        static let markets = "tab_markets"
        static let trends = "tab_trends"
        static let reports = "tab_reports"
    }

    // MARK: - Home

    enum Home {
        static let settingsButton = "home_settings_button"
        static let morningBriefingBanner = "home_morning_briefing_banner"
        static let depthControl = "home_depth_control"
        static let depthPicker = "home_depth_picker"
        static let featuredCard = "home_featured_card"
        static let topReadsSection = "home_top_reads_section"
        static let topReadsSeeAll = "home_top_reads_see_all"
        static let marketSnapshotSection = "home_market_snapshot_section"
        static let trendSpotlightSection = "home_trend_spotlight_section"
        static let onThisDaySection = "home_on_this_day_section"
        static let voiceBriefingPlayer = "home_voice_briefing_player"
        static let voiceBriefingPlayPause = "home_voice_briefing_play_pause"
        static let voiceBriefingSkip = "home_voice_briefing_skip"
        static let collectionsSection = "home_collections_section"

        static func topReadCard(_ index: Int) -> String { "home_top_read_card_\(index)" }
        static func collectionItem(_ id: String) -> String { "home_collection_\(id)" }
    }

    // MARK: - News

    enum News {
        static let feedView = "news_feed_view"
        static let categoryPicker = "news_category_picker"
        static let searchField = "news_search_field"
        static let filterButton = "news_filter_button"
        static let refreshButton = "news_refresh_button"

        static func contentCard(_ id: String) -> String { "news_content_card_\(id)" }
        static func saveButton(_ id: String) -> String { "news_save_button_\(id)" }
        static func shareButton(_ id: String) -> String { "news_share_button_\(id)" }
        static func expandButton(_ id: String) -> String { "news_expand_button_\(id)" }
    }

    // MARK: - Markets

    enum Markets {
        static let marketDataSection = "markets_data_section"
        static let maSectionButton = "markets_ma_section_button"
        static let watchListSection = "markets_watchlist_section"

        static func marketDataCell(_ ticker: String) -> String { "markets_data_cell_\(ticker)" }
        static func companyProfile(_ ticker: String) -> String { "markets_company_\(ticker)" }
        static func dealRow(_ id: String) -> String { "markets_deal_\(id)" }
    }

    // MARK: - Trends

    enum Trends {
        static let feedView = "trends_feed_view"
        static let categoryFilter = "trends_category_filter"

        static func trendCard(_ id: String) -> String { "trends_card_\(id)" }
        static func categoryBadge(_ name: String) -> String { "trends_category_\(name)" }
    }

    // MARK: - Reports

    enum Reports {
        static let topicInput = "reports_topic_input"
        static let generateButton = "reports_generate_button"
        static let historyList = "reports_history_list"
        static let exportPDFButton = "reports_export_pdf_button"
        static let shareButton = "reports_share_button"

        static func topicChip(_ topic: String) -> String { "reports_topic_chip_\(topic)" }
        static func historyRow(_ id: String) -> String { "reports_history_\(id)" }
    }

    // MARK: - Settings

    enum Settings {
        static let doneButton = "settings_done_button"
        static let profileSection = "settings_profile_section"
        static let editProfileLink = "settings_edit_profile_link"
        static let appearanceSection = "settings_appearance_section"
        static let appearanceModePicker = "settings_appearance_mode_picker"
        static let reduceMotionToggle = "settings_reduce_motion_toggle"
        static let highContrastToggle = "settings_high_contrast_toggle"
        static let contentPreferencesLink = "settings_content_preferences_link"
        static let notificationsLink = "settings_notifications_link"
        static let apiConfigLink = "settings_api_config_link"
        static let dataPrivacyLink = "settings_data_privacy_link"
        static let aboutLink = "settings_about_link"
        static let clearCacheButton = "settings_clear_cache_button"
        static let resetPersonalizationButton = "settings_reset_personalization_button"
    }

    // MARK: - Onboarding

    enum Onboarding {
        static let continueButton = "onboarding_continue_button"
        static let getStartedButton = "onboarding_get_started_button"
        static let backButton = "onboarding_back_button"
        static let skipButton = "onboarding_skip_button"
        static let apiKeyField = "onboarding_api_key_field"
        static let validateKeyButton = "onboarding_validate_key_button"
        static let finishButton = "onboarding_finish_button"
        static let pageIndicator = "onboarding_page_indicator"

        static func industryCard(_ name: String) -> String { "onboarding_industry_\(name)" }
        static func subSectorChip(_ name: String) -> String { "onboarding_subsector_\(name)" }
    }

    // MARK: - Shared Components

    enum Shared {
        static let sourceBadge = "shared_source_badge"
        static let readingTimeLabel = "shared_reading_time"
        static let qualityScoreBadge = "shared_quality_score"
        static let offlineIndicator = "shared_offline_indicator"
        static let offlineQueueStatus = "shared_offline_queue"
        static let intelligenceLoopCard = "shared_intelligence_loop"
        static let saveToCollectionSheet = "shared_save_to_collection"
        static let depthToggle = "shared_depth_toggle"
        static let enrichmentSection = "shared_enrichment_section"

        static func sectionHeader(_ title: String) -> String { "shared_section_header_\(title)" }
    }
}

// MARK: - View Modifiers

extension View {

    /// Applies a complete set of accessibility attributes for interactive buttons.
    ///
    /// Combines identifier, label, and hint in a single modifier call.
    /// - Parameters:
    ///   - identifier: The `AccessibilityID` constant for this element
    ///   - label: Descriptive text read by VoiceOver (e.g., "Save Article")
    ///   - hint: Optional action description (e.g., "Double tap to save this article")
    func hermesAccessibleButton(
        _ identifier: String,
        label: String,
        hint: String? = nil
    ) -> some View {
        self
            .accessibilityIdentifier(identifier)
            .accessibilityLabel(label)
            .if(hint != nil) { view in
                view.accessibilityHint(hint!)
            }
    }

    /// Applies accessibility attributes for content cards that combine multiple elements.
    ///
    /// Groups child elements into a single accessibility element with a combined label.
    /// - Parameters:
    ///   - identifier: The `AccessibilityID` constant for this card
    ///   - label: Summary description of the card content
    ///   - value: Dynamic value (e.g., article status, price change)
    ///   - hint: Optional action description
    func hermesAccessibleCard(
        _ identifier: String,
        label: String,
        value: String? = nil,
        hint: String? = nil
    ) -> some View {
        self
            .accessibilityIdentifier(identifier)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(label)
            .if(value != nil) { view in
                view.accessibilityValue(value!)
            }
            .if(hint != nil) { view in
                view.accessibilityHint(hint!)
            }
    }

    /// Applies accessibility attributes for informational sections.
    ///
    /// - Parameters:
    ///   - identifier: The `AccessibilityID` constant for this section
    ///   - label: Section heading read by VoiceOver
    func hermesAccessibleSection(
        _ identifier: String,
        label: String
    ) -> some View {
        self
            .accessibilityIdentifier(identifier)
            .accessibilityLabel(label)
    }
}
