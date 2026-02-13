//
//  MADeal.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//  Updated on 12/02/2026 — Added schema-level defaults for migration safety.
//

import Foundation
import SwiftData
import SwiftUI

// MARK: - Deal Status

/// The current status of an M&A deal.
enum DealStatus: String, Codable, CaseIterable, Sendable {
    case pending        // Announced, awaiting regulatory approval
    case approved       // Regulatorily approved, closing pending
    case completed      // Deal closed
    case blocked        // Blocked by regulators or withdrawn

    var displayName: String {
        switch self {
        case .pending: "Pending"
        case .approved: "Approved"
        case .completed: "Completed"
        case .blocked: "Blocked"
        }
    }

    var icon: String {
        switch self {
        case .pending: "clock.arrow.circlepath"
        case .approved: "checkmark.circle"
        case .completed: "checkmark.seal.fill"
        case .blocked: "xmark.octagon"
        }
    }

    var color: Color {
        switch self {
        case .pending: .orange
        case .approved: .blue
        case .completed: .green
        case .blocked: .red
        }
    }

    /// Whether this status represents an active (in-progress) deal.
    var isActive: Bool {
        self == .pending || self == .approved
    }
}

// MARK: - MA Deal

/// An M&A transaction tracked by Hermes.
///
/// Displays in the Markets view M&A Deals tab with status,
/// value, and AI-generated relevance analysis contextualised
/// to the user's industry persona.
///
/// - SeeAlso: UI/UX Design Document §12.3 — M&A Deals Tab
@Model
final class MADeal: @unchecked Sendable {

    // MARK: Identity

    @Attribute(.unique) var id: UUID = UUID()

    // MARK: Deal Parties

    /// The acquiring company/entity.
    var acquirerName: String = ""
    /// The target company/entity.
    var targetName: String = ""

    // MARK: Deal Details

    /// Deal value in billions (USD).
    var dealValueBillions: Double = 0
    /// Current deal status.
    var statusRaw: String = "pending"
    /// Date the deal was announced.
    var announcedDate: Date = Date.now
    /// Industry sector most relevant to this deal.
    var industrySector: String = ""

    // MARK: AI Enrichment

    /// Cached AI-generated analysis of the deal, contextualised
    /// to the user's persona. Nil until first viewed/enriched.
    var aiAnalysis: String?
    /// Relevance score (0–1) relative to the user's industry.
    var relevanceScore: Double = 0.5

    // MARK: Initialization

    init(
        acquirerName: String,
        targetName: String,
        dealValueBillions: Double,
        status: DealStatus = .pending,
        announcedDate: Date = .now,
        industrySector: String = "",
        aiAnalysis: String? = nil,
        relevanceScore: Double = 0.5
    ) {
        self.id = UUID()
        self.acquirerName = acquirerName
        self.targetName = targetName
        self.dealValueBillions = dealValueBillions
        self.statusRaw = status.rawValue
        self.announcedDate = announcedDate
        self.industrySector = industrySector
        self.aiAnalysis = aiAnalysis
        self.relevanceScore = relevanceScore
    }
}

// MARK: - Computed Properties

extension MADeal {

    /// Typed deal status.
    nonisolated var status: DealStatus {
        DealStatus(rawValue: statusRaw) ?? .pending
    }

    /// Formatted deal value (e.g., "$4.2B").
    var formattedValue: String {
        if dealValueBillions >= 1.0 {
            return "$\(String(format: "%.1f", dealValueBillions))B"
        } else {
            let millions = dealValueBillions * 1000
            return "$\(String(format: "%.0f", millions))M"
        }
    }

    /// Brief description for list display.
    var headline: String {
        "\(acquirerName) → \(targetName)"
    }

    /// How long ago the deal was announced.
    var ageDescription: String {
        let interval = Date.now.timeIntervalSince(announcedDate)
        let days = Int(interval / 86400)
        if days == 0 { return "Today" }
        if days == 1 { return "Yesterday" }
        if days < 30 { return "\(days) days ago" }
        let months = days / 30
        return months == 1 ? "1 month ago" : "\(months) months ago"
    }

    /// Relevance label for display.
    var relevanceLabel: String {
        if relevanceScore >= 0.7 { return "High" }
        if relevanceScore >= 0.4 { return "Medium" }
        return "Low"
    }

    /// Relevance color.
    var relevanceColor: Color {
        if relevanceScore >= 0.7 { return .green }
        if relevanceScore >= 0.4 { return .orange }
        return .secondary
    }
}
