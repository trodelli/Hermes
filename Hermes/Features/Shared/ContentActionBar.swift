//
//  ContentActionBar.swift
//  Hermes
//
//  Created by Thomas Rodelli on 10/02/2026.
//

import SwiftUI
import SwiftData

// MARK: - Presentation Style

/// Controls the visual density of the action bar.
///
/// `.compact` renders icon-only buttons for use inside collapsed cards.
/// `.full` renders icon + label for use in expanded content views.
enum ContentActionBarStyle: Sendable {
    case compact
    case full
}

// MARK: - Content Action Bar

/// Universal action bar deployed across all content views.
///
/// Provides four consistent actions on any `ContentItem`:
/// **Save** (to collections), **Share** (system share sheet),
/// **Open** (Safari), and **Listen** (voice — Phase 5).
///
/// The bar adapts its visual density via `ContentActionBarStyle`:
/// - `.compact` — Icon-only buttons, suited for card footers
/// - `.full` — Icon + label buttons, suited for expanded views
///
/// - SeeAlso: `SaveToCollectionSheet` for the Save action
/// - SeeAlso: `VoiceBriefingService` for the Listen action (Phase 5)
struct ContentActionBar: View {

    // MARK: - Properties

    let item: ContentItem
    var style: ContentActionBarStyle = .full

    @State private var showSaveSheet = false
    @Environment(VoiceBriefingService.self) private var voiceService

    // MARK: - Computed

    /// Whether the content has an external URL that can be opened.
    private var hasExternalURL: Bool {
        // sourceURL is always present on ContentItem, but AI-generated
        // reports or synthetic content may use placeholder URLs.
        let url = item.sourceURL
        return url.scheme == "http" || url.scheme == "https"
    }

    /// Whether this specific item is currently being spoken.
    private var isPlayingThisItem: Bool {
        voiceService.currentContentTitle == item.title
            && (voiceService.isPlaying || voiceService.isPaused)
    }

    // MARK: - Body

    var body: some View {
        HStack(spacing: HermesDesign.Spacing.sm) {
            // Save
            actionButton(
                icon: item.isSaved ? "bookmark.fill" : "bookmark",
                label: "Save",
                isActive: item.isSaved
            ) {
                HermesDesign.Haptic.light()
                showSaveSheet = true
            }

            // Share
            ShareLink(
                item: item.sourceURL,
                subject: Text(item.title),
                message: Text(item.title)
            ) {
                actionLabel(icon: "square.and.arrow.up", label: "Share")
            }
            .simultaneousGesture(TapGesture().onEnded {
                HermesDesign.Haptic.light()
            })

            // Open — hidden when no external URL
            if hasExternalURL {
                Link(destination: item.sourceURL) {
                    actionLabel(icon: "safari", label: "Open")
                }
                .simultaneousGesture(TapGesture().onEnded {
                    HermesDesign.Haptic.light()
                })
            }

            // Listen — podcast content opens the source directly;
            // all other content uses VoiceBriefingService for TTS.
            if item.contentType == .podcast {
                // Podcasts: open the actual podcast URL for native listening
                Link(destination: item.sourceURL) {
                    actionLabel(icon: "headphones", label: "Listen")
                }
                .simultaneousGesture(TapGesture().onEnded {
                    HermesDesign.Haptic.light()
                })
            } else {
                actionButton(
                    icon: isPlayingThisItem && voiceService.isPlaying
                        ? "pause.circle" : "speaker.wave.2",
                    label: isPlayingThisItem ? "Pause" : "Listen",
                    isActive: isPlayingThisItem
                ) {
                    if isPlayingThisItem {
                        // Toggle play/pause for current item
                        if voiceService.isPlaying {
                            voiceService.pause()
                        } else {
                            voiceService.resume()
                        }
                    } else {
                        // Start speaking this item's content
                        let text = item.enrichment?.summary ?? item.rawExcerpt
                        voiceService.speakText(text, title: item.title)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .sheet(isPresented: $showSaveSheet) {
            SaveToCollectionSheet(item: item)
        }
    }

    // MARK: - Action Button

    /// Standard action button with haptic feedback.
    private func actionButton(
        icon: String,
        label: String,
        isActive: Bool = false,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            actionLabel(
                icon: icon,
                label: label,
                isActive: isActive,
                isDisabled: isDisabled
            )
        }
        .disabled(isDisabled)
    }

    /// Renders the icon (and optional label) for an action.
    private func actionLabel(
        icon: String,
        label: String,
        isActive: Bool = false,
        isDisabled: Bool = false
    ) -> some View {
        Group {
            switch style {
            case .compact:
                Image(systemName: icon)
                    .font(.hermesBody)
                    .frame(minWidth: 36, minHeight: 36)

            case .full:
                HStack(spacing: HermesDesign.Spacing.xs) {
                    Image(systemName: icon)
                        .font(.hermesCaption)
                    Text(label)
                        .font(.hermesCaption)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, HermesDesign.Spacing.sm)
            }
        }
        .foregroundStyle(
            isDisabled
                ? AnyShapeStyle(.tertiary)
                : isActive
                    ? AnyShapeStyle(Color.hermesAccent)
                    : AnyShapeStyle(.secondary)
        )
        .contentShape(Rectangle())
    }
}

// MARK: - Previews

#Preview("Full Style") {
    VStack(spacing: HermesDesign.Spacing.lg) {
        ContentActionBar(
            item: MockDataProvider.contentItems().first!,
            style: .full
        )

        ContentActionBar(
            item: MockDataProvider.contentItems().first!,
            style: .compact
        )
    }
    .padding()
    .modelContainer(PersistenceController.preview().container!)
    .environment(AppState())
    .environment(VoiceBriefingService())
}
