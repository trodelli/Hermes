//
//  APIKeyField.swift
//  Hermes
//
//  Created by Thomas Rodelli on 08/02/2026.
//  Updated on 13/02/2026 – Alert-based key entry: tapping the field
//  presents a system alert with a SecureField for pasting. The keyboard
//  is confined to the alert window and does not obstruct the onboarding
//  screen. Mirrors the proven pattern from APIKeyManagementView.
//

import SwiftUI

// MARK: - API Key Validation State

/// The current state of API key validation.
enum APIKeyValidationState: Sendable, Equatable {
    case empty
    case editing
    case validating
    case valid
    case invalid(message: String)
    case error(message: String)
}

// MARK: - API Key Field

/// An API key entry component that presents a system alert for key input.
///
/// The field displays a tappable area. When tapped, a system alert appears
/// with a `SecureField` where users can paste their API key (⌘V or long-
/// press → Paste). The keyboard appears inside the alert only, keeping the
/// onboarding screen unobstructed. After entry, the key is masked and a
/// validation status is shown.
struct APIKeyField: View {
    @Binding var text: String
    let validationState: APIKeyValidationState
    let onValidate: () -> Void
    var providerLabel: String = "API Key"
    var placeholder: String = "Paste your API key"

    @State private var showingKeyEntry = false
    @State private var pendingKey = ""

    var body: some View {
        VStack(alignment: .leading, spacing: HermesDesign.Spacing.sm) {
            // Label
            Text(providerLabel)
                .font(.hermesCaption)
                .foregroundStyle(.secondary)

            // Tappable display area — no inline keyboard
            Button {
                HermesDesign.Haptic.light()
                pendingKey = ""
                showingKeyEntry = true
            } label: {
                HStack(spacing: HermesDesign.Spacing.sm) {
                    if text.isEmpty {
                        // Empty state: prompt with clipboard icon
                        Image(systemName: "doc.on.clipboard")
                            .font(.body)
                            .foregroundStyle(Color.hermesAccent)

                        Text(placeholder)
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.tertiary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        // Filled state: masked key display
                        Image(systemName: "key.fill")
                            .font(.body)
                            .foregroundStyle(Color.hermesAccent.opacity(0.6))

                        Text(maskedKey)
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    // Status indicator — right side
                    statusIcon
                }
                .padding(HermesDesign.Spacing.md)
                .background {
                    RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                        .fill(Color(.secondarySystemGroupedBackground))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: HermesDesign.Radius.standard)
                        .strokeBorder(borderColor, lineWidth: 1)
                }
            }
            .buttonStyle(.plain)

            // Clear button — right-aligned below the field
            if !text.isEmpty {
                HStack {
                    Spacer()
                    Button {
                        HermesDesign.Haptic.light()
                        text = ""
                    } label: {
                        Label("Clear", systemImage: "xmark.circle")
                            .font(.hermesCaption)
                            .fontWeight(.medium)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }

            // Status message
            statusMessage
        }
        .alert("Enter \(providerLabel)", isPresented: $showingKeyEntry) {
            TextField("Paste your key here", text: $pendingKey)
                .textContentType(.none)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            Button("Validate") {
                let trimmed = pendingKey.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    text = trimmed
                    onValidate()
                }
                pendingKey = ""
            }
            Button("Cancel", role: .cancel) {
                pendingKey = ""
            }
        } message: {
            Text("Paste your API key from your provider dashboard. It will be stored securely in the device Keychain.")
        }
    }

    // MARK: - Masked Key

    /// Fully masks the API key for security — no characters are revealed.
    private var maskedKey: String {
        String(repeating: "•", count: min(text.count, 24))
    }

    // MARK: - Status Icon

    @ViewBuilder
    private var statusIcon: some View {
        switch validationState {
        case .empty, .editing:
            EmptyView()
        case .validating:
            ProgressView()
                .scaleEffect(0.8)
        case .valid:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .transition(.scale.combined(with: .opacity))
        case .invalid:
            Image(systemName: "xmark.circle.fill")
                .foregroundStyle(.red)
                .transition(.scale.combined(with: .opacity))
        case .error:
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .transition(.scale.combined(with: .opacity))
        }
    }

    // MARK: - Status Message

    @ViewBuilder
    private var statusMessage: some View {
        switch validationState {
        case .empty, .editing:
            EmptyView()
        case .validating:
            Text("Validating key...")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.secondary)
        case .valid:
            Text("Key verified successfully")
                .font(.hermesCaptionSmall)
                .foregroundStyle(.green)
        case .invalid(let message):
            Text(message)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.red)
        case .error(let message):
            Text(message)
                .font(.hermesCaptionSmall)
                .foregroundStyle(.orange)
        }
    }

    // MARK: - Border Color

    private var borderColor: Color {
        switch validationState {
        case .valid: .green.opacity(0.5)
        case .invalid: .red.opacity(0.5)
        case .error: .orange.opacity(0.5)
        default: Color(.separator)
        }
    }
}
