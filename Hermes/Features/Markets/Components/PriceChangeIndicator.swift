//
//  PriceChangeIndicator.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Price Change Indicator

/// Compact directional indicator showing price change and percentage.
///
/// Displays a green ▲ for positive changes and red ▼ for negative,
/// with monospaced digits for clean alignment in tabular layouts.
///
/// Modes:
/// - **compact** — percentage only ("+1.23%")
/// - **full** — change and percentage ("+2.35 (+1.23%)")
///
/// - SeeAlso: UI/UX Design Document §12.1 — Market Data Cells
struct PriceChangeIndicator: View {

    // MARK: - Properties

    let change: Double
    let changePercent: Double
    var style: Style = .compact

    enum Style {
        case compact   // percentage only
        case full      // change + percentage
    }

    // MARK: - Body

    var body: some View {
        HStack(spacing: HermesDesign.Spacing.xxs) {
            Image(systemName: isPositive ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                .font(.system(size: 8))
                .foregroundStyle(indicatorColor)

            switch style {
            case .compact:
                Text(formattedPercent)
                    .font(.hermesDataSmall)
                    .foregroundStyle(indicatorColor)
                    .monospacedDigit()

            case .full:
                Text(formattedChange)
                    .font(.hermesDataSmall)
                    .foregroundStyle(indicatorColor)
                    .monospacedDigit()

                Text("(\(formattedPercent))")
                    .font(.hermesCaptionSmall)
                    .foregroundStyle(indicatorColor)
                    .monospacedDigit()
            }
        }
    }

    // MARK: - Private

    private var isPositive: Bool { change >= 0 }

    private var indicatorColor: Color {
        isPositive ? Color("HermesMarketGreen") : Color("HermesMarketRed")
    }

    private var formattedChange: String {
        let sign = change >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.2f", change))"
    }

    private var formattedPercent: String {
        let sign = changePercent >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.2f", changePercent))%"
    }
}

// MARK: - Previews

#Preview {
    VStack(spacing: 16) {
        PriceChangeIndicator(change: 2.35, changePercent: 1.23, style: .compact)
        PriceChangeIndicator(change: -1.12, changePercent: -0.54, style: .compact)
        PriceChangeIndicator(change: 20.15, changePercent: 2.31, style: .full)
        PriceChangeIndicator(change: -5.80, changePercent: -1.15, style: .full)
    }
    .padding()
}
