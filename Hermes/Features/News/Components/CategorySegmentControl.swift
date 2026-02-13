//
//  CategorySegmentControl.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - News Category

/// The three content categories in the News view.
///
/// Each category maps to one or more `ContentType` values for filtering.
/// Icons are SF Symbols matching the UI/UX Design Document §10.2.
enum NewsCategory: String, CaseIterable, Sendable {
    case news
    case opEds
    case scholarly

    var displayName: String {
        switch self {
        case .news: "News"
        case .opEds: "Op-Eds"
        case .scholarly: "Scholarly"
        }
    }

    var icon: String {
        switch self {
        case .news: "newspaper"
        case .opEds: "text.quote"
        case .scholarly: "books.vertical"
        }
    }

    /// The `ContentType` values this category encompasses.
    var contentTypes: Set<ContentType> {
        switch self {
        case .news: [.news, .tech, .earnings, .regulatory, .maActivity, .podcast]
        case .opEds: [.analysis, .commentary]
        case .scholarly: [.research]
        }
    }
}

// MARK: - Category Segment Control

/// Custom segmented control with a sliding underline indicator.
///
/// Replaces the default system `Picker` with a polished, animated
/// tab bar that slides the active underline across categories.
///
/// - SeeAlso: UI/UX Design Document §10.1 — News View Layout
struct CategorySegmentControl: View {

    // MARK: - Properties

    @Binding var selectedCategory: NewsCategory
    @Namespace private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // MARK: - Body

    var body: some View {
        HStack(spacing: 0) {
            ForEach(NewsCategory.allCases, id: \.self) { category in
                categoryTab(category)
            }
        }
        .padding(.horizontal, HermesDesign.Spacing.contentMargin)
    }

    // MARK: - Category Tab

    private func categoryTab(_ category: NewsCategory) -> some View {
        let isSelected = selectedCategory == category

        return Button {
            HermesDesign.Haptic.selection()
            hermesWithAnimation(reduceMotion ? .none : HermesDesign.Motion.quickSpring) {
                selectedCategory = category
            }
        } label: {
            VStack(spacing: HermesDesign.Spacing.xs) {
                HStack(spacing: HermesDesign.Spacing.xs) {
                    Image(systemName: category.icon)
                        .font(.caption)

                    Text(category.displayName)
                        .font(.hermesCaption)
                        .fontWeight(isSelected ? .semibold : .regular)
                }
                .foregroundStyle(isSelected ? Color.hermesAccent : .secondary)
                .padding(.vertical, HermesDesign.Spacing.sm)

                // Sliding underline
                ZStack {
                    Rectangle()
                        .fill(Color.clear)
                        .frame(height: 2)

                    if isSelected {
                        Rectangle()
                            .fill(Color.hermesAccent)
                            .frame(height: 2)
                            .matchedGeometryEffect(id: "underline", in: namespace)
                    }
                }
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

// MARK: - Previews

#Preview {
    @Previewable @State var category: NewsCategory = .news
    CategorySegmentControl(selectedCategory: $category)
        .padding(.vertical)
}
