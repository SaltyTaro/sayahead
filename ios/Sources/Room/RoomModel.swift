import Foundation
import SayAheadCore

/// State of the in-room screen: what is in the message bar, and the latest drafts.
@MainActor
final class RoomModel: ObservableObject {
    @Published var chosen: [ChosenItem] = []
    /// Changing the typed words drops drafts made from the old message.
    @Published var typed = "" {
        didSet { if typed != oldValue { invalidate() } }
    }
    /// Something staff just said, picked from "You may hear". It is context for the model only.
    @Published var heard = "" {
        didSet { if heard != oldValue { invalidate() } }
    }
    @Published private(set) var outcome: ComposeOutcome?
    @Published private(set) var composing = false
    /// Bumped on every change so a stale result never lands on a newer message.
    private var generation = 0

    var hasMessage: Bool {
        !chosen.isEmpty || !typed.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var template: String { TemplateSentence.make(chosen: chosen, typed: typed) }

    func toggle(_ item: ChosenItem) {
        if let index = chosen.firstIndex(of: item) {
            chosen.remove(at: index)
        } else {
            chosen.append(item)
        }
        invalidate()
    }

    func remove(_ item: ChosenItem) {
        chosen.removeAll { $0 == item }
        invalidate()
    }

    func clear() {
        chosen = []
        typed = ""
        heard = ""
        invalidate()
    }

    /// The message changed: drafts for the old one are dropped, including one still on its way.
    private func invalidate() {
        outcome = nil
        generation += 1
        composing = false
    }

    func draft(using composer: Composer, visitTitle: String) async {
        guard hasMessage else { return }
        generation += 1
        let mine = generation
        composing = true
        let request = ComposeRequest(visitTitle: visitTitle, heard: heard, chosen: chosen, typed: typed)
        let result = await composer.compose(request, route: .preferOnDevice)
        guard mine == generation else { return }
        outcome = result
        composing = false
    }
}

#if DEBUG
extension RoomModel {
    /// A room part-way through a message, for the CI screenshot scenarios.
    static func preview(chosen: [ChosenItem], heard: String, outcome: ComposeOutcome? = nil) -> RoomModel {
        let model = RoomModel()
        model.chosen = chosen
        model.heard = heard
        model.outcome = outcome
        return model
    }
}
#endif
