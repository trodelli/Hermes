//
//  NotificationSettingsView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI
import SwiftData

// MARK: - Notification Settings View

/// Dedicated settings screen for configuring the Hermes notification system.
///
/// Provides controls for:
/// - **Notification tier selection** — Minimal, Standard, Active, Custom
/// - **Time configuration** — individual time pickers for each touchpoint
/// - **Breaking news toggles** — category-level control (Active tier only)
/// - **Authorization status** — shows current permission state with guidance
///
/// Changes are saved directly to `UserPersona` and trigger an immediate
/// reschedule of pending notifications via `NotificationService`.
///
/// ## Layout
///
/// ```
/// ┌─────────────────────────────────────────┐
/// │ ← Notifications                          │
/// ├─────────────────────────────────────────┤
/// │ PERMISSION STATUS                        │
/// │ ┌─────────────────────────────────────┐ │
/// │ │ ✅ Notifications are enabled        │ │
/// │ └─────────────────────────────────────┘ │
/// │                                         │
/// │ NOTIFICATION TIER                        │
/// │ ┌─────────────────────────────────────┐ │
/// │ │ [Minimal] [Standard] [Active] [Custom]│
/// │ └─────────────────────────────────────┘ │
/// │ Description of selected tier            │
/// │                                         │
/// │ SCHEDULE                                 │
/// │ ┌─────────────────────────────────────┐ │
/// │ │ ☀️ Morning Brief      7:00 AM       │ │
/// │ │ 📊 Midday Update     12:30 PM       │ │
/// │ │ 🌅 Evening Horizon    6:00 PM       │ │
/// │ └─────────────────────────────────────┘ │
/// │                                         │
/// │ WHAT EACH TOUCHPOINT DELIVERS            │
/// │ ┌─────────────────────────────────────┐ │
/// │ │ Morning Brief → Overnight digest... │ │
/// │ │ Midday Update → Mid-session...      │ │
/// │ │ Evening Horizon → Market close...   │ │
/// │ └─────────────────────────────────────┘ │
/// └─────────────────────────────────────────┘
/// ```
///
/// - SeeAlso: Foundation Vision §16 — Notification Architecture
/// - SeeAlso: `NotificationService` for scheduling logic
struct NotificationSettingsView: View {

    // MARK: - Environment

    @Environment(NotificationService.self) private var notificationService
    @Environment(\.modelContext) private var modelContext

    // MARK: - State

    @State private var selectedTier: NotificationTier = .standard
    @State private var notificationsVM = NotificationsViewModel()
    @State private var morningTime: Date = defaultTime(hour: 7, minute: 0)
    @State private var middayTime: Date = defaultTime(hour: 12, minute: 30)
    @State private var eveningTime: Date = defaultTime(hour: 18, minute: 0)

    /// The fetched user persona, loaded on appear.
    @State private var persona: UserPersona?

    // MARK: - Body

    var body: some View {
        Form {
            authorizationSection
            tierSection
            scheduleSection
            touchpointInfoSection
            advancedSection
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadPersona()
            await notificationService.refreshAuthorizationStatus()
        }
    }

    // MARK: - Authorization Section

    private var authorizationSection: some View {
        Section {
            switch notificationService.authorizationState {
            case .authorized:
                Label("Notifications are enabled", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .accessibilityLabel("Notifications are enabled")

            case .denied:
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                    Label("Notifications are disabled", systemImage: "xmark.circle.fill")
                        .foregroundStyle(.red)

                    Text("Enable notifications in System Settings to receive your daily intelligence briefings.")
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)

                    Button("Open Settings") {
                        openSystemSettings()
                    }
                    .font(.hermesBody)
                    .tint(.hermesAccent)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Notifications are disabled. Enable in System Settings.")
                .accessibilityHint("Tap Open Settings to change notification permissions")

            case .notDetermined:
                VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
                    Label("Notifications not configured", systemImage: "bell.badge.fill")
                        .foregroundStyle(.orange)

                    Text("Allow notifications to receive Morning Briefs, Midday Updates, and Evening Horizons.")
                        .font(.hermesCaption)
                        .foregroundStyle(.secondary)

                    Button("Enable Notifications") {
                        Task {
                            await notificationService.requestAuthorization()
                        }
                    }
                    .font(.hermesBody)
                    .tint(.hermesAccent)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Notifications not yet configured")
                .accessibilityHint("Tap Enable Notifications to allow Hermes to send briefings")

            case .unknown:
                Label("Status unknown", systemImage: "questionmark.circle")
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Permission")
        }
    }

    // MARK: - Tier Section

    private var tierSection: some View {
        Section {
            Picker("Notification Tier", selection: $selectedTier) {
                ForEach(NotificationTier.allCases, id: \.self) { tier in
                    Text(tier.displayName).tag(tier)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("Notification frequency tier")
            .onChange(of: selectedTier) { _, newTier in
                Task {
                    await updateTier(newTier)
                }
            }

            // Tier description
            Text(tierDescription(for: selectedTier))
                .font(.hermesCaption)
                .foregroundStyle(.secondary)
                .padding(.top, HermesDesign.Spacing.xs)
                .accessibilityLabel("Tier description: \(tierDescription(for: selectedTier))")

        } header: {
            Text("Frequency")
        } footer: {
            if selectedTier == .active {
                Text("Breaking news alerts are delivered for major market movements, significant M&A, and regulatory actions affecting your industries.")
            }
        }
    }

    // MARK: - Schedule Section

    @ViewBuilder
    private var scheduleSection: some View {
        if selectedTier != .minimal || selectedTier == .custom {
            Section {
                // Morning Brief — always shown (all tiers except none)
                DatePicker(
                    "☀️ Morning Brief",
                    selection: $morningTime,
                    displayedComponents: .hourAndMinute
                )
                .accessibilityLabel("Morning Brief delivery time")
                .onChange(of: morningTime) { _, newTime in
                    Task { await updateTime(\.morningBriefingTime, to: newTime) }
                }

                // Midday and Evening — shown for Standard, Active, Custom
                if selectedTier != .minimal {
                    DatePicker(
                        "📊 Midday Update",
                        selection: $middayTime,
                        displayedComponents: .hourAndMinute
                    )
                    .accessibilityLabel("Midday Update delivery time")
                    .onChange(of: middayTime) { _, newTime in
                        Task { await updateTime(\.middayUpdateTime, to: newTime) }
                    }

                    DatePicker(
                        "🌅 Evening Horizon",
                        selection: $eveningTime,
                        displayedComponents: .hourAndMinute
                    )
                    .accessibilityLabel("Evening Horizon delivery time")
                    .onChange(of: eveningTime) { _, newTime in
                        Task { await updateTime(\.eveningHorizonTime, to: newTime) }
                    }
                }
            } header: {
                Text("Schedule")
            } footer: {
                Text("Notifications are delivered daily at these times. Adjust to match your schedule.")
            }
        }
    }

    // MARK: - Touchpoint Info Section

    private var touchpointInfoSection: some View {
        Section {
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.md) {
                touchpointDescription(
                    icon: "☀️",
                    title: "Morning Brief",
                    description: "Your daily intelligence digest — overnight developments, market openings, and the day's most significant content."
                )

                if selectedTier != .minimal {
                    Divider()

                    touchpointDescription(
                        icon: "📊",
                        title: "Midday Update",
                        description: "Notable developments since morning. A mid-session checkpoint — shorter, focused."
                    )

                    Divider()

                    touchpointDescription(
                        icon: "🌅",
                        title: "Evening Horizon",
                        description: "End-of-day market summary, forward-looking items, and developing stories to watch."
                    )
                }
            }
        } header: {
            Text("What Each Delivers")
        }
    }

    // MARK: - Advanced Section

    private var advancedSection: some View {
        Section {
            // Breaking news toggle
            Toggle(isOn: Bindable(notificationsVM).breakingNewsEnabled) {
                Label("Breaking News Alerts", systemImage: "bolt.fill")
            }
            .accessibilityLabel("Breaking News Alerts")
            .accessibilityHint("Toggle to receive breaking news notifications")

            // Smart timing toggle
            Toggle(isOn: Bindable(notificationsVM).smartTimingEnabled) {
                Label("Smart Timing", systemImage: "brain.head.profile")
            }
            .accessibilityLabel("Smart Timing")
            .accessibilityHint("Notifications are delivered when you're most active")

            // Quiet hours toggle
            Toggle(isOn: Bindable(notificationsVM).quietHoursEnabled) {
                Label("Quiet Hours", systemImage: "moon.fill")
            }
            .accessibilityLabel("Quiet Hours")
            .accessibilityHint("Silence notifications during specified hours")

            // Quiet hours time pickers
            if notificationsVM.quietHoursEnabled {
                DatePicker(
                    "Start",
                    selection: Bindable(notificationsVM).quietHoursStart,
                    displayedComponents: .hourAndMinute
                )
                .accessibilityLabel("Quiet hours start time")

                DatePicker(
                    "End",
                    selection: Bindable(notificationsVM).quietHoursEnd,
                    displayedComponents: .hourAndMinute
                )
                .accessibilityLabel("Quiet hours end time")
            }

            // Frequency picker
            Picker("Frequency", selection: Bindable(notificationsVM).frequency) {
                ForEach(NotificationFrequency.allCases, id: \.self) { level in
                    Text(level.displayName).tag(level)
                }
            }
            .accessibilityLabel("Notification frequency")

        } header: {
            Text("Advanced")
        } footer: {
            Text("Smart Timing delivers notifications during your peak activity hours. Quiet Hours silences all notifications during the set period.")
        }
    }

    // MARK: - Private Helpers

    private func touchpointDescription(icon: String, title: String, description: String) -> some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.xs) {
            Text("\(icon) \(title)")
                .font(.hermesBody.bold())
            Text(description)
                .font(.hermesCaption)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title): \(description)")
    }

    private func tierDescription(for tier: NotificationTier) -> String {
        switch tier {
        case .minimal:
            "One notification per day — your morning briefing only. For executives who check Hermes proactively."
        case .standard:
            "Three curated touchpoints: Morning Brief, Midday Update, and Evening Horizon. The recommended balance."
        case .active:
            "Three touchpoints plus breaking news alerts for major market movements, M&A deals, and regulatory actions."
        case .custom:
            "Full control over which notifications are active, with individual time configuration."
        }
    }

    // MARK: - Data Operations

    private func loadPersona() async {
        let descriptor = FetchDescriptor<UserPersona>()
        if let fetched = try? modelContext.fetch(descriptor).first {
            self.persona = fetched
            self.selectedTier = fetched.notificationTier
            self.morningTime = fetched.morningBriefingTime
            self.middayTime = fetched.middayUpdateTime
            self.eveningTime = fetched.eveningHorizonTime
        }
    }

    private func updateTier(_ tier: NotificationTier) async {
        guard let persona else { return }
        persona.notificationTierRaw = tier.rawValue
        try? modelContext.save()
        await notificationService.reschedule(for: persona)
        HermesDesign.Haptic.selection()
    }

    private func updateTime(
        _ keyPath: ReferenceWritableKeyPath<UserPersona, Date>,
        to newTime: Date
    ) async {
        guard let persona else { return }
        persona[keyPath: keyPath] = newTime
        try? modelContext.save()
        await notificationService.reschedule(for: persona)
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    // MARK: - Static Helpers

    /// Creates a Date with just the specified hour and minute for time picker defaults.
    private static func defaultTime(hour: Int, minute: Int) -> Date {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: today) ?? today
    }
}

// MARK: - Previews

#Preview {
    NavigationStack {
        NotificationSettingsView()
    }
    .environment(NotificationService())
    .modelContainer(PersistenceController.preview().container!)
}
