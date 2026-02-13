//
//  WritingStylePreset.swift
//  Hermes
//
//  Phase 5, Task 5.1: Writing Style Presets System
//
//  Defines persona-driven writing style presets that modify how
//  AI-generated content is composed. Each preset injects a directive
//  into every AI prompt via `PromptManager`, adapting vocabulary,
//  emphasis, and tone to the user's executive profile.
//
//  - SeeAlso: `PromptManager.buildPersonaContext()` for injection
//  - SeeAlso: `ProfileEditView` for the selection UI
//  - SeeAlso: `UserPersona.writingStylePreset` for persistence

import Foundation

// MARK: - Writing Style Preset

/// Executive-profile-driven writing style that adapts AI voice.
///
/// Each preset tailors the AI's output to match the communication
/// patterns, priorities, and vocabulary of a specific executive role.
///
/// The preset's `promptDirective` is injected into every AI call's
/// system message, ensuring all generated content — summaries,
/// briefings, reports — speaks in the user's preferred voice.
///
/// ```swift
/// let preset = WritingStylePreset.strategist
/// print(preset.displayName)     // "The Strategist"
/// print(preset.targetPersona)   // "CEO / Board Level"
/// // promptDirective → multi-line instruction for the AI
/// ```
enum WritingStylePreset: String, CaseIterable, Codable, Sendable {

    case strategist
    case analyst
    case innovator
    case operator_
    case visionary
    case diplomat

    // MARK: - Display Name

    /// The human-readable title shown in the UI.
    var displayName: String {
        switch self {
        case .strategist: "The Strategist"
        case .analyst:    "The Analyst"
        case .innovator:  "The Innovator"
        case .operator_:  "The Operator"
        case .visionary:  "The Visionary"
        case .diplomat:   "The Diplomat"
        }
    }

    // MARK: - Description

    /// Brief description of this writing style's approach.
    var description: String {
        switch self {
        case .strategist:
            "Big-picture focus with strategic implications, competitive positioning, and concise executive authority."
        case .analyst:
            "Data-driven analysis with quantitative emphasis, ROI framing, and risk/opportunity language."
        case .innovator:
            "Technical depth translated to business impact, with architecture implications and implementation feasibility."
        case .operator_:
            "Process-oriented with efficiency metrics, scaling implications, and resource requirements."
        case .visionary:
            "Market positioning with brand implications, consumer behavior insights, and compelling narrative framing."
        case .diplomat:
            "Policy-aware with regulatory landscape analysis, stakeholder impact assessment, and measured diplomatic tone."
        }
    }

    // MARK: - Target Persona

    /// The executive role this style is designed for.
    var targetPersona: String {
        switch self {
        case .strategist: "CEO / Board Level"
        case .analyst:    "CFO / Finance"
        case .innovator:  "CTO / R&D"
        case .operator_:  "COO / Operations"
        case .visionary:  "CMO / Creative Director"
        case .diplomat:   "Government / Public Sector"
        }
    }

    // MARK: - SF Symbol Icon

    /// Icon name for display in the preset picker.
    var icon: String {
        switch self {
        case .strategist: "crown"
        case .analyst:    "chart.pie"
        case .innovator:  "lightbulb"
        case .operator_:  "gearshape.2"
        case .visionary:  "eye"
        case .diplomat:   "building.columns"
        }
    }

    // MARK: - Prompt Directive

    /// The instruction text injected into AI prompts to adapt
    /// the writing voice. This is appended to the system message
    /// in every AI call.
    var promptDirective: String {
        switch self {
        case .strategist:
            """
            Writing Style: The Strategist
            Adapt your analysis for a CEO/Board-level reader. Focus on strategic \
            implications, competitive positioning, and concise executive summaries. \
            Use authoritative, decisive language. Prioritize big-picture insights \
            over technical details. Frame everything in terms of strategic advantage, \
            market position, and long-term value creation. Be direct and confident — \
            every sentence should earn its place.
            """

        case .analyst:
            """
            Writing Style: The Analyst
            Adapt your analysis for a CFO/Finance-level reader. Lead with data, \
            numbers, and quantitative evidence. Frame insights through ROI, margin \
            impact, and financial risk/opportunity. Use precise, measured language. \
            Include relevant metrics and benchmarks where available. Highlight cost \
            implications and revenue potential. Structure analysis with clear \
            cause-and-effect reasoning.
            """

        case .innovator:
            """
            Writing Style: The Innovator
            Adapt your analysis for a CTO/R&D-level reader. Provide technical depth \
            while translating to business impact. Discuss architecture implications, \
            implementation feasibility, and engineering tradeoffs. Address scalability, \
            technical debt, and integration complexity. Use precise technical vocabulary \
            but always connect back to product and business outcomes.
            """

        case .operator_:
            """
            Writing Style: The Operator
            Adapt your analysis for a COO/Operations-level reader. Focus on process \
            impact, operational efficiency, and scaling implications. Quantify resource \
            requirements and timeline estimates. Address supply chain, workforce, and \
            infrastructure considerations. Use clear, actionable language that maps \
            directly to operational decisions and execution planning.
            """

        case .visionary:
            """
            Writing Style: The Visionary
            Adapt your analysis for a CMO/Creative Director-level reader. Frame \
            insights through market positioning, brand implications, and consumer \
            behavior. Use compelling narrative structure. Highlight emerging cultural \
            trends, audience sentiment shifts, and storytelling opportunities. Balance \
            creative vision with commercial viability. Paint a picture of where the \
            market is heading.
            """

        case .diplomat:
            """
            Writing Style: The Diplomat
            Adapt your analysis for a Government/Public Sector reader. Focus on policy \
            implications, regulatory landscape, and stakeholder impact. Use measured, \
            diplomatic tone that considers multiple perspectives. Address compliance \
            requirements, public interest, and institutional dynamics. Frame insights \
            through governance, risk mitigation, and long-term societal impact.
            """
        }
    }
}
