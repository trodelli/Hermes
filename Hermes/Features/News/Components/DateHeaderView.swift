//
//  DateHeaderView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Date Header View

/// Sticky date separator for the News feed.
///
/// Displays human-readable date labels:
/// - "Today"
/// - "Yesterday"
/// - "Monday, February 3" (for older dates)
///
/// Designed to work with `LazyVStack(pinnedViews: [.sectionHeaders])`
/// for native sticky header behavior during scroll.
///
/// - SeeAlso: UI/UX Design Document §10.3 — Date Headers
struct DateHeaderView: View {

    // MARK: - Properties

    let date: Date

    // MARK: - Body

    var body: some View {
        HStack {
            Text(formattedDate)
                .font(.hermesCaption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            Spacer()
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
        .padding(.vertical, HermesDesign.Spacing.sm)
        .background(.ultraThinMaterial)
    }

    // MARK: - Date Formatting

    private var formattedDate: String {
        if Calendar.current.isDateInToday(date) {
            return "Today"
        } else if Calendar.current.isDateInYesterday(date) {
            return "Yesterday"
        } else {
            return Self.dateFormatter.string(from: date)
        }
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter
    }()
}

// MARK: - Previews

#Preview {
    VStack(spacing: 0) {
        DateHeaderView(date: .now)
        DateHeaderView(date: Calendar.current.date(byAdding: .day, value: -1, to: .now)!)
        DateHeaderView(date: Calendar.current.date(byAdding: .day, value: -3, to: .now)!)
    }
}
