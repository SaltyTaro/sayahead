import Foundation
import UIKit
import SayAheadCore

/// Runs shared/eval/guardrail-probe.json through the on-device model ONLY (no cloud fallback) in
/// four variants: {standard, permissive guardrails} x {guided, lines}. It answers two questions:
/// do Apple's guardrails refuse ordinary clinic speech, and do the drafts keep the person's meaning?
@MainActor
final class ProbeRunner: ObservableObject {
    struct Variant: Codable, Hashable, Identifiable {
        let guardrails: GuardrailSetting
        let strategy: OutputStrategy
        var id: String { "\(guardrails.rawValue)/\(strategy.rawValue)" }
    }

    struct CaseResult: Codable, Identifiable {
        var id: String { "\(variant.id)#\(caseId)" }
        let variant: Variant
        let caseId: String
        let prompt: String
        let outcome: ComposeOutcome
    }

    struct Summary: Identifiable {
        var id: String { variant.id }
        let variant: Variant
        let cases: Int
        let answered: Int
        let refusals: Int
        let otherErrors: Int
        let casesWithPassingDraft: Int
        let faithfulFirstTry: Int
        let repairs: Int
        let medianMillis: Int
    }

    /// v2 (after the 2026-11-21 baseline): the two best settings, each with the repair step.
    static let variants: [Variant] = [
        Variant(guardrails: .permissive, strategy: .lines),
        Variant(guardrails: .standard, strategy: .guided),
    ]

    @Published private(set) var running = false
    @Published private(set) var done = 0
    @Published private(set) var total = 0
    @Published private(set) var results: [CaseResult] = []
    @Published private(set) var savedTo: String?

    var summaries: [Summary] {
        Self.variants.map { variant in
            let rows = results.filter { $0.variant == variant }
            let answered = rows.filter { $0.outcome.error == nil }
            let millis = answered.map(\.outcome.millis).sorted()
            return Summary(
                variant: variant, cases: rows.count, answered: answered.count,
                refusals: rows.filter(\.outcome.guardrailRefusal).count,
                otherErrors: rows.filter { $0.outcome.error != nil && !$0.outcome.guardrailRefusal }.count,
                casesWithPassingDraft: rows.filter { !$0.outcome.passingDrafts.isEmpty }.count,
                faithfulFirstTry: rows.filter { !$0.outcome.repaired && !$0.outcome.passingDrafts.isEmpty }.count,
                repairs: rows.filter(\.outcome.repaired).count,
                medianMillis: millis.isEmpty ? 0 : millis[millis.count / 2])
        }
    }

    func run(resources: SharedResources, composer: Composer) async {
        guard !running else { return }
        running = true
        results = []
        savedTo = nil
        done = 0
        total = Self.variants.count * resources.probe.cases.count
        // Apple's on-device model only runs in the foreground, so keep the screen awake.
        UIApplication.shared.isIdleTimerDisabled = true
        defer {
            running = false
            UIApplication.shared.isIdleTimerDisabled = false
        }

        for variant in Self.variants {
            for probeCase in resources.probe.cases {
                let chosen = probeCase.tiles.map(resources.chosenItem(for:))
                let request = ComposeRequest(visitTitle: resources.probe.visitTitle,
                                             chosen: chosen, typed: probeCase.typed)
                let prompt = PromptBuilder.compose(template: resources.composePrompt,
                                                   visitTitle: request.visitTitle,
                                                   chosen: chosen, typed: request.typed)
                let outcome = await composer.compose(request, route: .onlyOnDevice,
                                                     strategy: variant.strategy,
                                                     guardrails: variant.guardrails)
                results.append(CaseResult(variant: variant, caseId: probeCase.id,
                                          prompt: prompt, outcome: outcome))
                done += 1
            }
        }
        savedTo = save()
    }

    /// Writes the full report to Documents, where the Files app and USB tools can read it.
    private func save() -> String? {
        struct Report: Codable {
            let createdAt: Date
            let device: String
            let results: [CaseResult]
        }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let name = "probe-\(formatter.string(from: Date())).json"
        guard let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return nil
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let report = Report(createdAt: Date(), device: ProcessInfo.processInfo.operatingSystemVersionString,
                            results: results)
        do {
            try encoder.encode(report).write(to: dir.appendingPathComponent(name))
            return name
        } catch {
            return "save failed: \(error)"
        }
    }

    func reportJSON() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return (try? String(decoding: encoder.encode(results), as: UTF8.self)) ?? "[]"
    }
}
