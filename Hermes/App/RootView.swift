//
//  RootView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//

import SwiftUI

// MARK: - Root View

/// The root view of the Hermes application.
///
/// Switches between the onboarding flow and the main tab interface
/// based on the user's onboarding completion state.
struct RootView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if appState.isOnboardingComplete {
                VStack(spacing: 0) {
                    OfflineModeIndicatorView()
                    MainTabView()
                }
            } else {
                OnboardingContainerView()
            }
        }
        .animation(
            reduceMotion ? .none : .easeInOut(duration: HermesDesign.Motion.standard),
            value: appState.isOnboardingComplete
        )
    }
}

// MARK: - Main Tab View

/// The primary navigation container with five tabs.
struct MainTabView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        @Bindable var appState = appState

        TabView(selection: $appState.activeTab) {
            ForEach(Tab.allCases, id: \.self) { tab in
                tabContent(for: tab)
                    .tabItem {
                        Label(tab.rawValue, systemImage: appState.activeTab == tab ? tab.selectedIcon : tab.icon)
                    }
                    .tag(tab)
                    .accessibilityIdentifier(tabAccessibilityID(for: tab))
            }
        }
        .onChange(of: appState.activeTab) {
            HermesDesign.Haptic.selection()
        }
        .tint(Color("HermesAmber"))
        .safeAreaInset(edge: .bottom) {
            // Show the global mini player for any audio playback EXCEPT
            // when the dedicated briefing player is visible on the Home tab.
            // This prevents two audio players from stacking on top of each other.
            let isBriefingOnHomeTab = appState.activeTab == .home
                && appState.voiceService.currentContentTitle == "Morning Briefing"
            if (appState.voiceService.isPlaying || appState.voiceService.isPaused)
                && !isBriefingOnHomeTab {
                MiniAudioPlayerBar()
                    .environment(appState.voiceService)
            }
        }
        .environment(appState.voiceService)
        // Keyboard shortcuts for tab switching (⌘1–5)
        .keyboardShortcut("1", modifiers: .command)
        .onKeyPress(.init("1"), phases: .down) { _ in
            appState.activeTab = .home; return .handled
        }
        .onKeyPress(.init("2"), phases: .down) { _ in
            appState.activeTab = .news; return .handled
        }
        .onKeyPress(.init("3"), phases: .down) { _ in
            appState.activeTab = .reports; return .handled
        }
        .onKeyPress(.init("4"), phases: .down) { _ in
            appState.activeTab = .markets; return .handled
        }
        .onKeyPress(.init("5"), phases: .down) { _ in
            appState.activeTab = .trends; return .handled
        }
    }

    @ViewBuilder
    private func tabContent(for tab: Tab) -> some View {
        switch tab {
        case .home:
            HomeView()
        case .news:
            NewsView()
        case .reports:
            ReportsView()
        case .markets:
            MarketsView()
        case .trends:
            TrendsView()
        }
    }

    private func tabAccessibilityID(for tab: Tab) -> String {
        switch tab {
        case .home: AccessibilityID.TabBar.home
        case .news: AccessibilityID.TabBar.news
        case .markets: AccessibilityID.TabBar.markets
        case .trends: AccessibilityID.TabBar.trends
        case .reports: AccessibilityID.TabBar.reports
        }
    }
}

// MARK: - Previews

#Preview("Main Interface") {
    RootView()
        .environment(AppState())
}
