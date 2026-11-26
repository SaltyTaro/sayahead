import Foundation
import FoundationModels
import FirebaseAILogic

/// What the person said in a visit, sorted into a short recap.
@Generable
struct RecapDraft {
    @Guide(description: "The questions the person asked, rewritten as short notes.")
    var asked: [String]
    @Guide(description: "Anything the person said no, not yet, stop or wait to.")
    var declined: [String]
    @Guide(description: "Things to check or do after the visit, only if something the person said implies one.")
    var followUps: [String]
}

/// The visit log -> a recap, ONLY on this iPhone. The log of what someone said in a clinic is the
/// most sensitive data in the app, so if Apple's model isn't available the app shows the plain
/// log instead of using the cloud.
struct RecapMaker {
    let instructions: String

    static var available: Bool {
        FirebaseAI.SystemLanguageModel.default.isAvailable
    }

    func make(entries: [VisitLog.Entry]) async throws -> (recap: RecapDraft, millis: Int) {
        guard FirebaseSetup.isConfigured else { throw ComposeError.firebaseNotConfigured }
        let ai = FirebaseAI.firebaseAI(backend: .googleAI())
        let model: FirebaseAI.SystemLanguageModel = .systemModel()
        let session = ai.generativeModelSession(model: model, instructions: instructions)
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        let lines = entries.map { "- \(formatter.string(from: $0.date)) \($0.text)" }.joined(separator: "\n")
        let clock = ContinuousClock()
        let start = clock.now
        let response = try await session.respond(to: "What they said:\n\(lines)", generating: RecapDraft.self)
        return (response.content, Composer.millis(start.duration(to: clock.now)))
    }
}
