//
//  MarketDataCell.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Market Data Cell

/// Row displaying a single market data entry: symbol, name, price, and change.
///
/// Uses monospaced digit formatting for clean tabular alignment across
/// multiple cells. Tapping navigates to `CompanyProfileView` for stocks.
///
/// - SeeAlso: UI/UX Design Document §12.1 — Market Data Cells
/// - SeeAlso: `MarketData` for the data model
struct MarketDataCell: View {

    // MARK: - Properties

    let data: MarketData

    // MARK: - Body

    var body: some View {
        HStack(spacing: HermesDesign.Spacing.md) {
            // Symbol + Name
            VStack(alignment: .leading, spacing: HermesDesign.Spacing.xxs) {
                Text(data.symbol)
                    .font(.hermesBodySmall)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)

                Text(data.name)
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            // Price + Change
            VStack(alignment: .trailing, spacing: HermesDesign.Spacing.xxs) {
                Text(data.formattedPrice)
                    .font(.hermesData)
                    .foregroundStyle(.primary)
                    .monospacedDigit()

                PriceChangeIndicator(
                    change: data.change,
                    changePercent: data.changePercent
                )
            }
        }
        .padding(.vertical, HermesDesign.Spacing.sm)
        .padding(.horizontal, HermesDesign.Spacing.cardPadding)
        .contentShape(Rectangle())
    }
}

// MARK: - Previews

#Preview {
    VStack(spacing: 0) {
        ForEach(MockDataProvider.marketData(), id: \.symbol) { data in
            MarketDataCell(data: data)
            Divider()
                .padding(.leading, HermesDesign.Spacing.cardPadding)
        }
    }
    .background(Color(.secondarySystemGroupedBackground))
    .clipShape(RoundedRectangle(cornerRadius: HermesDesign.Radius.standard, style: .continuous))
    .padding()
}
