//
//  UserPersona.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 12/02/2026 — Added schema-level defaults for migration safety.
//

import Foundation
import SwiftData

// MARK: - User Persona

/// The core personalization model. Stores the executive's industry identity,
/// interest horizon, and explicit preferences.
///
/// Created during onboarding and refined over time through Settings
/// adjustments and behavioral learning (Phase 11+).
///
/// All data resides on-device via SwiftData. The persona context
/// shared with Claude API calls is anonymized—industry and interests,
/// never identity.
@Model
final class UserPersona {

    // MARK: Identity

    var id: UUID = UUID()
    var createdAt: Date = Date.now
    var lastModifiedAt: Date = Date.now
    var onboardingCompleted: Bool = false

    /// User's chosen display name (editable in Profile settings).
    /// Optional to support lightweight migration from schemas that predate this property.
    var displayName: String?

    /// Avatar image stored as compressed JPEG data.
    var avatarImageData: Data?

    /// Writing style preset identifier stored as a raw string for
    /// SwiftData persistence. Use the `writingStyle` computed property
    /// for typed access.
    /// Optional to support lightweight migration from schemas that predate this property.
    var writingStylePreset: String?

    /// Typed accessor for the writing style preset.
    ///
    /// Decodes the raw string into a `WritingStylePreset` enum value.
    /// Falls back to `.strategist` if the stored value is unrecognized.
    var writingStyle: WritingStylePreset {
        get { WritingStylePreset(rawValue: writingStylePreset ?? "") ?? .strategist }
        set { writingStylePreset = newValue.rawValue }
    }

    /// Safe accessor for display name — returns empty string when nil.
    var resolvedDisplayName: String {
        get { displayName ?? "" }
        set { displayName = newValue }
    }

    // MARK: Layer 1 — Onboarding Seed

    /// The executive's primary industry, stored as JSON-encoded `IndustrySelection`.
    var primaryIndustryData: Data?

    /// Additional industries the executive monitors,
    /// stored as JSON-encoded `[IndustrySelection]`.
    var secondaryInterestsData: Data?

    /// Selected cross-sector tag IDs.
    var crossSectorTagIds: [String] = []

    // MARK: Layer 2 — Explicit Preferences

    /// Preferred content depth: brief, standard, or deep.
    var preferredDepthRaw: String = "standard"

    /// Notification tier: minimal, standard, active, or custom.
    var notificationTierRaw: String = "standard"

    /// Morning briefing delivery time.
    var morningBriefingTime: Date = Date.now

    /// Midday update delivery time.
    var middayUpdateTime: Date = Date.now

    /// Evening horizon delivery time.
    var eveningHorizonTime: Date = Date.now

    /// Whether voice briefing is enabled.
    var voiceBriefingEnabled: Bool = false

    /// Voice briefing playback speed (0.5–2.0).
    var voiceBriefingSpeed: Double = 1.0

    /// Industry context description for Claude prompt injection.
    var industryContextDescription: String = ""

    // MARK: Initialization

    init(
        primaryIndustry: IndustrySelection,
        secondaryInterests: [IndustrySelection] = [],
        crossSectorTags: [String] = [],
        preferredDepth: DepthLevel = .standard,
        notificationTier: NotificationTier = .standard
    ) {
        self.id = UUID()
        self.createdAt = .now
        self.lastModifiedAt = .now
        self.onboardingCompleted = true

        self.displayName = ""
        self.avatarImageData = nil
        self.writingStylePreset = WritingStylePreset.strategist.rawValue

        self.primaryIndustryData = try? JSONEncoder().encode(primaryIndustry)
        self.secondaryInterestsData = try? JSONEncoder().encode(secondaryInterests)
        self.crossSectorTagIds = crossSectorTags

        self.preferredDepthRaw = preferredDepth.rawValue
        self.notificationTierRaw = notificationTier.rawValue

        // Default notification times
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        self.morningBriefingTime = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: today) ?? today
        self.middayUpdateTime = calendar.date(bySettingHour: 12, minute: 30, second: 0, of: today) ?? today
        self.eveningHorizonTime = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: today) ?? today

        self.voiceBriefingEnabled = false
        self.voiceBriefingSpeed = 1.0
        self.industryContextDescription = ""
    }
}

// MARK: - Computed Properties

extension UserPersona {

    /// Decoded primary industry selection.
    var primaryIndustry: IndustrySelection? {
        get {
            guard let data = primaryIndustryData else { return nil }
            return try? JSONDecoder().decode(IndustrySelection.self, from: data)
        }
        set {
            primaryIndustryData = try? JSONEncoder().encode(newValue)
            lastModifiedAt = .now
        }
    }

    /// Decoded secondary interest selections.
    var secondaryInterests: [IndustrySelection] {
        get {
            guard let data = secondaryInterestsData else { return [] }
            return (try? JSONDecoder().decode([IndustrySelection].self, from: data)) ?? []
        }
        set {
            secondaryInterestsData = try? JSONEncoder().encode(newValue)
            lastModifiedAt = .now
        }
    }

    /// Typed content depth preference.
    nonisolated var preferredDepth: DepthLevel {
        get { DepthLevel(rawValue: preferredDepthRaw) ?? .standard }
        set {
            preferredDepthRaw = newValue.rawValue
            lastModifiedAt = .now
        }
    }

    /// Typed notification tier.
    nonisolated var notificationTier: NotificationTier {
        get { NotificationTier(rawValue: notificationTierRaw) ?? .standard }
        set {
            notificationTierRaw = newValue.rawValue
            lastModifiedAt = .now
        }
    }
}
