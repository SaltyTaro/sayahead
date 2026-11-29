import SwiftUI
import UIKit
import AVFoundation
import FoundationModels
import FirebaseAILogic
import SayAheadCore

/// Developer screen: model availability, App Check token, the guardrail probe and a compose
/// playground for trying any route by hand.
struct DiagnosticsView: View {
    @EnvironmentObject private var app: AppModel
    @StateObject private var probe = ProbeRunner()

    @State private var tilesText = "not-yet, 3D scan, noise"
    @State private var typedText = ""
    @State private var route: InferenceRoute = .preferOnDevice
    @State private var playground: ComposeOutcome?
    @State private var playgroundBusy = false
    @State private var boardBusy = false
    @State private var boardResult: String?

    /// Pushed from Settings, so it lives inside Settings' navigation stack.
    var body: some View {
        Form {
            statusSection
            if let resources = app.resources, let composer = app.composer {
                boardSection(resources: resources)
                probeSection(resources: resources, composer: composer)
                playgroundSection(resources: resources, composer: composer)
            } else {
                Section("Problem") { Text(app.loadError ?? "Resources not loaded") }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.ground)
        .navigationTitle("Diagnostics")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Status

    private var statusSection: some View {
        Section("Status") {
            LabeledContent("Apple model", value: String(describing: FoundationModels.SystemLanguageModel.default.availability))
            // If Apple says available but Firebase says deviceNotEligible, Firebase was compiled
            // without FoundationModels and every hybrid call silently goes to the cloud.
            LabeledContent("Firebase on-device", value: String(describing: FirebaseAI.SystemLanguageModel.default.availability))
            LabeledContent("Firebase configured", value: FirebaseSetup.isConfigured ? "yes" : "no")
            LabeledContent("Voice", value: Speaker.shared.currentVoiceName)
            LabeledContent("English voices", value: "\(Speaker.shared.voices.count) (\(Speaker.shared.voices.filter { $0.quality != .default }.count) Premium or Enhanced)")
            LabeledContent("App Check token", value: FirebaseSetup.usesInjectedDebugToken
                           ? "registered (from the build)" : "this install (register it by hand)")
            if let token = FirebaseSetup.debugToken() {
                LabeledContent("App Check debug token", value: String(token.prefix(8)) + "…")
                Button("Copy App Check debug token") { UIPasteboard.general.string = token }
            }
        }
    }

    // MARK: Cloud board

    private func boardSection(resources: SharedResources) -> some View {
        Section {
            Button(boardBusy ? "Building…" : "Build a board from the sample PDF (cloud only)") {
                guard let url = Bundle.main.resourceURL?.appendingPathComponent("shared/sample/clinic-handout.pdf"),
                      let data = try? Data(contentsOf: url) else {
                    boardResult = "The sample PDF isn’t in the app bundle."
                    return
                }
                boardBusy = true
                Task {
                    do {
                        let built = try await BoardBuilder(instructions: resources.boardInstructions).build(pdf: data)
                        boardResult = "\(built.millis) ms · \(built.board.topics.count) topics: "
                            + built.board.topics.map(\.label).joined(separator: ", ")
                    } catch {
                        boardResult = "Failed: \(error)"
                    }
                    boardBusy = false
                }
            }
            .disabled(boardBusy)
            if let boardResult {
                Text(boardResult).font(.footnote)
            }
        } header: {
            Text("Cloud board")
        }
    }

    // MARK: Probe

    private func probeSection(resources: SharedResources, composer: Composer) -> some View {
        Section {
            Button(probe.running ? "Running \(probe.done)/\(probe.total)…" : "Run guardrail probe (on-device only)") {
                Task { await probe.run(resources: resources, composer: composer) }
            }
            .disabled(probe.running)
            if probe.running {
                ProgressView(value: Double(probe.done), total: Double(max(probe.total, 1)))
            }
            ForEach(probe.summaries.filter { $0.cases > 0 }) { s in
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.variant.id).font(.headline)
                    Text("answered \(s.answered)/\(s.cases) · refused \(s.refusals) · other errors \(s.otherErrors)")
                    Text("faithful first try \(s.faithfulFirstTry)/\(s.cases) · after repair \(s.casesWithPassingDraft)/\(s.cases)")
                    Text("repairs \(s.repairs) · median \(s.medianMillis) ms")
                }
                .font(.footnote)
            }
            if let saved = probe.savedTo {
                Text("Saved to Documents/\(saved)").font(.footnote).foregroundStyle(.secondary)
                Button("Copy full report (JSON)") { UIPasteboard.general.string = probe.reportJSON() }
            }
            if !probe.results.isEmpty {
                NavigationLink("Case by case") { ProbeDetailView(results: probe.results) }
            }
        } header: {
            Text("Guardrail probe")
        } footer: {
            Text("\(resources.probe.cases.count) clinic phrases × \(ProbeRunner.variants.count) variants, on-device only. Run it in airplane mode.")
        }
    }

    // MARK: Playground

    private func playgroundSection(resources: SharedResources, composer: Composer) -> some View {
        Section {
            TextField("Tiles: core ids or board words, comma separated", text: $tilesText)
                .textInputAutocapitalization(.never)
            TextField("Typed text (optional)", text: $typedText)
            Picker("Route", selection: $route) {
                ForEach(InferenceRoute.allCases) { Text($0.rawValue).tag($0) }
            }
            Button(playgroundBusy ? "Composing…" : "Compose") {
                let chosen = tilesText.split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
                    .map(resources.chosenItem(for:))
                let request = ComposeRequest(visitTitle: resources.sampleBoard.title, chosen: chosen, typed: typedText)
                playgroundBusy = true
                Task {
                    playground = await composer.compose(request, route: route)
                    playgroundBusy = false
                }
            }
            .disabled(playgroundBusy)
            if let outcome = playground {
                OutcomeView(outcome: outcome)
            }
        } header: {
            Text("Compose playground")
        }
    }
}

struct OutcomeView: View {
    let outcome: ComposeOutcome

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(outcome.source.rawValue) · \(outcome.millis) ms").font(.caption).foregroundStyle(.secondary)
            if let error = outcome.error {
                Text(error).font(.footnote).foregroundStyle(.red)
            }
            ForEach(outcome.drafts) { draft in
                HStack(alignment: .top) {
                    Image(systemName: draft.pass ? "checkmark.circle.fill" : "xmark.circle")
                        .foregroundStyle(draft.pass ? .green : .orange)
                    VStack(alignment: .leading) {
                        Text(draft.text)
                        if !draft.failures.isEmpty {
                            Text(draft.failures.joined(separator: ", ")).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }
}

struct ProbeDetailView: View {
    let results: [ProbeRunner.CaseResult]

    var body: some View {
        List(results) { row in
            VStack(alignment: .leading, spacing: 4) {
                Text("\(row.caseId) · \(row.variant.id)").font(.headline)
                Text(row.prompt).font(.caption).foregroundStyle(.secondary)
                OutcomeView(outcome: row.outcome)
            }
        }
        .navigationTitle("Probe cases")
    }
}
