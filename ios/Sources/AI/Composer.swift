import Foundation
import FoundationModels
import FirebaseAILogic
import SayAheadCore

/// Structured output for the compose call. Works on-device (Apple guided generation) and in the
/// cloud (Firebase converts the schema for Gemini).
@Generable
struct ComposeDrafts {
    @Guide(description: "Exactly three drafts of what the person wants to say: plain, shorter, then more polite.",
           .count(3))
    var drafts: [String]
}

/// Where a compose request may run. These map to the Firebase hybrid inference modes.
enum InferenceRoute: String, CaseIterable, Identifiable, Codable {
    case preferOnDevice = "Hybrid (prefer on-device)"
    case onlyOnDevice = "On-device only"
    case onlyInCloud = "Cloud only"
    var id: String { rawValue }
}

/// Guided generation returns a typed struct. Lines asks for plain text with one draft per line.
/// Apple applies permissive guardrails only to plain-text output, so the probe compares both.
enum OutputStrategy: String, CaseIterable, Codable {
    case guided, lines
}

enum GuardrailSetting: String, CaseIterable, Codable {
    case standard, permissive
}

struct ComposeRequest {
    var visitTitle: String
    var chosen: [ChosenItem]
    var typed: String
}

struct DraftResult: Codable, Identifiable, Hashable {
    var id: String { text }
    let text: String
    let pass: Bool
    let failures: [String]
}

struct ComposeOutcome: Codable {
    enum Source: String, Codable {
        case onDevice = "on-device"
        case cloud
        case error
    }

    let drafts: [DraftResult]
    let source: Source
    let modelVersion: String
    let millis: Int
    let error: String?
    /// True when the error looks like an Apple guardrail refusal.
    let guardrailRefusal: Bool

    var passingDrafts: [DraftResult] { drafts.filter(\.pass) }
}

enum ComposeError: Error, CustomStringConvertible {
    case firebaseNotConfigured
    var description: String { "This build has no GoogleService-Info.plist, so Firebase isn't configured." }
}

struct Composer {
    static let cloudModelName = "gemini-3.5-flash-lite"
    /// What Firebase reports in `rawResponse.modelVersion` when Apple's on-device model answered.
    static let onDeviceModelVersion = "apple-foundation-models-system-language-model"
    static let linesSuffix = "Reply with exactly 3 lines, one draft per line. No numbering, no quotes, nothing else."

    let resources: SharedResources
    let meaningGuard: MeaningGuard

    func compose(_ request: ComposeRequest, route: InferenceRoute,
                 strategy: OutputStrategy = .guided,
                 guardrails: GuardrailSetting = .standard) async -> ComposeOutcome {
        let clock = ContinuousClock()
        let start = clock.now
        do {
            guard FirebaseSetup.isConfigured else { throw ComposeError.firebaseNotConfigured }
            let ai = FirebaseAI.firebaseAI(backend: .googleAI())
            var instructions = resources.composeInstructions
            if strategy == .lines { instructions += "\n" + Self.linesSuffix }
            // A fresh session per request: a hybrid session with history sticks to whichever
            // model answered first, so reusing one would hide fallbacks.
            let session = ai.generativeModelSession(model: makeModel(ai, route: route, guardrails: guardrails),
                                                    instructions: instructions)
            let prompt = PromptBuilder.compose(template: resources.composePrompt,
                                               visitTitle: request.visitTitle,
                                               chosen: request.chosen, typed: request.typed)
            let texts: [String]
            let version: String
            switch strategy {
            case .guided:
                let response = try await session.respond(to: prompt, generating: ComposeDrafts.self)
                texts = response.content.drafts
                version = response.rawResponse.modelVersion
            case .lines:
                let response = try await session.respond(to: prompt)
                texts = Self.parseLines(response.content)
                version = response.rawResponse.modelVersion
            }
            let drafts = texts.map { text -> DraftResult in
                let result = meaningGuard.check(chosen: request.chosen, typed: request.typed, draft: text)
                return DraftResult(text: text, pass: result.pass,
                                   failures: result.failures.map { f in
                                       f.tile.map { "\(f.rule.rawValue): \($0)" } ?? f.rule.rawValue
                                   })
            }
            return ComposeOutcome(drafts: drafts,
                                  source: version == Self.onDeviceModelVersion ? .onDevice : .cloud,
                                  modelVersion: version, millis: Self.millis(start.duration(to: clock.now)),
                                  error: nil, guardrailRefusal: false)
        } catch {
            let description = String(describing: error)
            return ComposeOutcome(drafts: [], source: .error, modelVersion: "",
                                  millis: Self.millis(start.duration(to: clock.now)),
                                  error: description,
                                  guardrailRefusal: description.localizedCaseInsensitiveContains("guardrail"))
        }
    }

    private func makeModel(_ ai: FirebaseAI, route: InferenceRoute,
                           guardrails: GuardrailSetting) -> any FirebaseAI.LanguageModel {
        let system: FirebaseAI.SystemLanguageModel = .systemModel(
            guardrails: guardrails == .permissive ? .permissiveContentTransformations : .default)
        switch route {
        case .onlyOnDevice:
            return system
        case .onlyInCloud:
            return ai.geminiModel(name: Self.cloudModelName)
        case .preferOnDevice:
            return HybridModel(primary: system, secondary: ai.geminiModel(name: Self.cloudModelName))
        }
    }

    /// Splits a plain-text reply into drafts, dropping numbering, bullets and wrapping quotes.
    static func parseLines(_ text: String) -> [String] {
        let quotes = CharacterSet(charactersIn: "\"\u{201C}\u{201D}'")
        return text.split(whereSeparator: \.isNewline).compactMap { raw -> String? in
            var line = raw.trimmingCharacters(in: .whitespaces)
            if let range = line.range(of: #"^(\d+[.):]|[-*\u{2022}])\s*"#, options: .regularExpression) {
                line.removeSubrange(range)
            }
            line = line.trimmingCharacters(in: quotes).trimmingCharacters(in: .whitespaces)
            return line.isEmpty ? nil : line
        }.prefix(3).map { $0 }
    }

    static func millis(_ duration: Duration) -> Int {
        let parts = duration.components
        return Int(parts.seconds * 1000 + parts.attoseconds / 1_000_000_000_000_000)
    }
}
