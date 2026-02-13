//
//  MiniAudioPlayerBar.swift
//  Hermes
//
//  Phase 5, Task 5.2: Universal Audio/Listen Capability
//
//  A persistent compact player bar that appears above the tab bar
//  whenever audio is playing. Shows content title, play/pause toggle,
//  stop button, speed control, and a progress indicator.
//
//  - SeeAlso: `VoiceBriefingService` for playback logic
//  - SeeAlso: `RootView` for overlay placement
//  - SeeAlso: `ContentActionBar` for the "Listen" trigger

import SwiftUI

// MARK: - Mini Audio Player Bar

/// Compact, persistent audio player shown above the tab bar during playback.
///
/// Displays:
/// - Animated waveform bars when playing
/// - Content title (truncated)
/// - Play/pause toggle
/// - Speed cycle button
/// - Stop/close button
/// - Progress bar along the top edge
///
/// Uses `.ultraThinMaterial` background to float above content.
struct MiniAudioPlayerBar: View {

    // MARK: - Properties

    @Environment(VoiceBriefingService.self) private var service

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            // Progress bar
            GeometryReader { geometry in
                let progressWidth = max(geometry.size.width * service.progress, 0)
                Rectangle()
                    .fill(Color.hermesAccent)
                    .frame(
                        width: progressWidth,
                        height: 2
                    )
                    .animation(.linear(duration: 0.3), value: service.progress)
            }
            .frame(height: 2)

            // Controls
            HStack(spacing: HermesDesign.Spacing.md) {
                // Waveform indicator
                miniWaveform

                // Title
                VStack(alignment: .leading, spacing: 0) {
                    Text(service.currentContentTitle)
                        .font(.hermesCaptionSmall)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    if !service.currentSectionTitle.isEmpty {
                        Text(service.currentSectionTitle)
                            .font(.hermesCaptionSmall)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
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

                // Close / Stop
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

    // MARK: - Waveform

    /// Mini waveform bars that animate during playback.
    private var miniWaveform: some View {
        HStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { index in
                MiniWaveformBar(
                    isAnimating: service.isPlaying,
                    delay: Double(index) * 0.15
                )
            }
        }
        .frame(width: 16, height: 18)
    }
}

// MARK: - Mini Waveform Bar

/// A single animated bar in the mini player waveform.
private struct MiniWaveformBar: View {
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

#Preview("Mini Player") {
    VStack {
        Spacer()
        MiniAudioPlayerBar()
    }
    .environment(VoiceBriefingService())
}
