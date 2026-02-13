//
//  VoiceBriefingPlayerView.swift
//  Hermes
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import SwiftUI

// MARK: - Voice Briefing Player View

/// Floating compact player anchored at the bottom of the Home view.
///
/// Appears when the user initiates voice playback of the morning
/// briefing via the "Listen" button on `MorningBriefingBanner`.
///
/// Features:
/// - Animated waveform bars when playing
/// - Play/pause toggle
/// - Skip forward button
/// - Speed cycle button
/// - Close/stop button
/// - Progress bar
/// - Semi-transparent material background with accent border
///
/// - SeeAlso: `VoiceBriefingService` for playback logic
/// - SeeAlso: `MorningBriefingBanner` for the entry point
struct VoiceBriefingPlayerView: View {

    // MARK: - Properties

    @Bindable var service: VoiceBriefingService

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // Progress bar
            GeometryReader { geometry in
                let progressWidth = max(geometry.size.width * service.progress, 0)
                Rectangle()
                    .fill(Color.hermesAccent)
                    .frame(width: progressWidth, height: 2)
                    .animation(.linear(duration: 0.3), value: service.progress)
            }
            .frame(height: 2)

            // Controls
            HStack(spacing: HermesDesign.Spacing.md) {
                // Waveform indicator
                waveformBars

                // Section title
                VStack(alignment: .leading, spacing: 0) {
                    Text("Morning Briefing")
                        .font(.hermesCaptionSmall)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)

                    Text(service.currentSectionTitle)
                        .font(.hermesCaptionSmall)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                // Play / Pause
                Button {
                    if service.isPlaying {
                        service.pause()
                    } else if service.isPaused {
                        service.resume()
                    }
                } label: {
                    Image(systemName: service.isPlaying ? "pause.fill" : "play.fill")
                        .font(.title3)
                        .foregroundStyle(Color.hermesAccent)
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.plain)

                // Skip
                Button {
                    service.skip()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)

                // Speed
                Button {
                    service.cycleSpeed()
                } label: {
                    Text(service.currentSpeed.label)
                        .font(.hermesCaptionSmall)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.hermesAccent)
                        .padding(.horizontal, HermesDesign.Spacing.xs)
                        .padding(.vertical, HermesDesign.Spacing.xxs)
                        .background(Color.hermesAccent.opacity(0.12))
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                // Close
                Button {
                    hermesWithAnimation(HermesDesign.Motion.spring) {
                        service.stop()
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.callout)
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, HermesDesign.Spacing.cardPadding)
            .padding(.vertical, HermesDesign.Spacing.sm)
        }
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) {
            Color.hermesAccent.opacity(0.3)
                .frame(height: 0.5) // 1px hairline on Retina displays
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    // MARK: - Waveform Bars

    /// Animated waveform bars that visualize active playback.
    private var waveformBars: some View {
        HStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { index in
                WaveformBar(
                    isAnimating: service.isPlaying,
                    delay: Double(index) * 0.15
                )
            }
        }
        .frame(width: 16, height: 18)
    }
}

// MARK: - Waveform Bar

/// A single animated bar in the waveform visualization.
private struct WaveformBar: View {
    let isAnimating: Bool
    let delay: Double

    @State private var height: CGFloat = 4

    var body: some View {
        RoundedRectangle(cornerRadius: 1.5)
            .fill(Color.hermesAccent)
            .frame(width: 3, height: height)
            .onAppear {
                if isAnimating { startAnimation() }
            }
            .onChange(of: isAnimating) { _, animating in
                if animating {
                    startAnimation()
                } else {
                    hermesWithAnimation(.easeOut(duration: 0.2)) {
                        height = 4
                    }
                }
            }
    }

    private func startAnimation() {
        hermesWithAnimation(
            .easeInOut(duration: 0.4)
            .repeatForever(autoreverses: true)
            .delay(delay)
        ) {
            height = CGFloat.random(in: 8...18)
        }
    }
}

// MARK: - Previews

#Preview("Playing") {
    VStack {
        Spacer()
        VoiceBriefingPlayerView(service: VoiceBriefingService())
    }
}
