#if DEBUG
import SwiftUI
import SayAheadCore

/// Screens the CI screenshot job opens directly with a launch argument, for example
/// `-SAScreen room-drafts`. Debug builds only: the release build has none of this.
enum ScreenshotScenario: String, CaseIterable {
    case home, settings, room
    case roomChosen = "room-chosen"
    case roomDrafts = "room-drafts"
    /// The board scrolled to the core tiles, and to the visit's topic cards.
    case roomBoard = "room-board"
    case roomTopics = "room-topics"
    case say, show, prepare, building, review, code, log, diagnostics

    static var current: ScreenshotScenario? {
        UserDefaults.standard.string(forKey: "SAScreen").flatMap(ScreenshotScenario.init(rawValue:))
    }
}

struct ScreenshotRoot: View {
    let scenario: ScreenshotScenario

    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var visits: VisitStore
    @EnvironmentObject private var log: VisitLog

    var body: some View {
        if let sample = visits.visit(id: VisitStore.sampleID), let resources = app.resources {
            screen(sample: sample, resources: resources)
        } else {
            Text("The sample visit didn’t load.")
        }
    }

    @ViewBuilder
    private func screen(sample: Visit, resources: SharedResources) -> some View {
        let chosen = ["not-yet", "3D scan", "noise"].map(resources.chosenItem(for:))
        let heard = "We can do the 3D scan now."
        switch scenario {
        case .home:
            HomeView()
        case .settings:
            SettingsView()
        case .room:
            NavigationStack { RoomView(visit: sample) }
        case .roomChosen:
            NavigationStack { RoomView(visit: sample, room: .preview(chosen: chosen, heard: heard)) }
        case .roomDrafts:
            NavigationStack {
                RoomView(visit: sample, room: .preview(chosen: chosen, heard: heard, outcome: outcome(chosen)))
            }
        case .roomBoard:
            NavigationStack {
                RoomView(visit: sample, room: .preview(chosen: chosen, heard: heard),
                         initialAnchor: UnitPoint(x: 0.5, y: 0.32))
            }
        case .roomTopics:
            NavigationStack {
                RoomView(visit: sample, room: .preview(chosen: chosen, heard: heard), initialAnchor: .bottom)
            }
        case .say:
            SaySheet(text: Self.drafts[0], source: "on-device") { _, _, _ in }
        case .show:
            ShowView(text: Self.drafts[0])
        case .prepare:
            PrepareView(pdf: samplePDF, onSave: { _ in })
        case .building:
            PrepareView(pdf: samplePDF, phase: .building(Date().addingTimeInterval(-6.4)), onSave: { _ in })
        case .review:
            PrepareView(pdf: samplePDF,
                        phase: .review(BoardBuilder.Built(board: resources.sampleBoard, millis: 8400,
                                                          model: Composer.cloudModelName, pages: 4)),
                        board: resources.sampleBoard, onSave: { _ in })
        case .code:
            CodeEntryView(code: "K7P3QX", onOpen: { _ in })
        case .log:
            VisitLogView(visitID: VisitStore.sampleID)
                .onAppear(perform: seedLog)
        case .diagnostics:
            NavigationStack { DiagnosticsView() }
        }
    }

    static let drafts = [
        "I’m not ready for the 3D scan yet. The noise worries me.",
        "Not yet, please. The scan noise bothers me.",
    ]

    private func outcome(_ chosen: [ChosenItem]) -> ComposeOutcome {
        ComposeOutcome(
            drafts: Self.drafts.map { DraftResult(text: $0, pass: true, failures: []) }
                + [DraftResult(text: "Okay, let’s do the scan. Will it be loud?", pass: false,
                               failures: ["keeps-tile: Not yet", "no-added-question"])],
            firstAttempt: nil,
            source: .onDevice,
            modelVersion: Composer.onDeviceModelVersion,
            millis: 1400,
            error: nil,
            guardrailRefusal: false,
            template: TemplateSentence.make(chosen: chosen, typed: "")
        )
    }

    private var samplePDF: PickedPDF {
        let url = Bundle.main.resourceURL?.appendingPathComponent("shared/sample/clinic-handout.pdf")
        let data = url.flatMap { try? Data(contentsOf: $0) } ?? Data()
        return PickedPDF(name: "clinic-handout.pdf", data: data)
    }

    private func seedLog() {
        guard log.entries(for: VisitStore.sampleID).isEmpty else { return }
        log.add("Please wait. I’m typing.", how: .immediate, visit: VisitStore.sampleID)
        log.add(Self.drafts[0], how: .draft, source: "on-device", visit: VisitStore.sampleID)
        log.add("How long do I need to stand still?", how: .draft, source: "on-device", edited: true,
                visit: VisitStore.sampleID)
        log.add("Not yet. Numbing.", how: .tiles, shown: true, visit: VisitStore.sampleID)
    }
}
#endif
