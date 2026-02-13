//
//  ShareViewController.swift
//  Hermes Sharing
//
//  Created by Thomas Rodelli on 09/02/2026.
//

import UIKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Share View Controller

/// Handles incoming share intents from other apps.
///
/// When a user shares a URL or text from Safari, News, or other apps,
/// this controller extracts the content and saves it to the shared
/// App Group `UserDefaults` for the main Hermes app to process.
///
/// ## Supported Content Types
///
/// - **URLs:** Web articles, blog posts, news links
/// - **Text:** Selected text passages, quotes
///
/// ## Data Flow
///
/// ```
/// External App → Share Sheet → ShareViewController
///     → Extract URL/text → Save to App Group defaults
///     → Main app picks up on next launch/foreground
/// ```
///
/// - SeeAlso: PRD REQ-APL-004
/// - SeeAlso: Foundation Vision §15.2 — Share Extension
class ShareViewController: UIViewController {

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        handleSharedContent()
    }

    // MARK: - Content Extraction

    private func handleSharedContent() {
        guard let extensionItems = extensionContext?.inputItems as? [NSExtensionItem] else {
            completeRequest()
            return
        }

        Task {
            var sharedURL: URL?
            var sharedText: String?

            for item in extensionItems {
                guard let attachments = item.attachments else { continue }

                for attachment in attachments {
                    // Try URL first
                    if attachment.hasItemConformingToTypeIdentifier(UTType.url.identifier) {
                        if let url = try? await attachment.loadItem(
                            forTypeIdentifier: UTType.url.identifier
                        ) as? URL {
                            sharedURL = url
                        }
                    }
                    // Then try plain text
                    else if attachment.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) {
                        if let text = try? await attachment.loadItem(
                            forTypeIdentifier: UTType.plainText.identifier
                        ) as? String {
                            sharedText = text
                        }
                    }
                }
            }

            await saveSharedContent(url: sharedURL, text: sharedText)
            completeRequest()
        }
    }

    // MARK: - Save to App Group

    private func saveSharedContent(url: URL?, text: String?) async {
        guard let defaults = UserDefaults(suiteName: "group.theway.ink.Hermes") else { return }

        // Read existing queue
        var queue = readShareQueue(from: defaults)

        let entry = SharedContentEntry(
            url: url?.absoluteString,
            text: text,
            sharedAt: .now
        )
        queue.append(entry)

        // Cap queue at 20 items to prevent unbounded growth
        if queue.count > 20 {
            queue = Array(queue.suffix(20))
        }

        // Write back
        if let encoded = try? JSONEncoder().encode(queue) {
            defaults.set(encoded, forKey: "share.queue")
        }
    }

    private func readShareQueue(from defaults: UserDefaults) -> [SharedContentEntry] {
        guard let data = defaults.data(forKey: "share.queue") else { return [] }
        return (try? JSONDecoder().decode([SharedContentEntry].self, from: data)) ?? []
    }

    // MARK: - Completion

    private func completeRequest() {
        extensionContext?.completeRequest(returningItems: nil)
    }
}

// MARK: - Shared Content Entry

/// Lightweight representation of shared content in the queue.
struct SharedContentEntry: Codable {
    let url: String?
    let text: String?
    let sharedAt: Date
}
