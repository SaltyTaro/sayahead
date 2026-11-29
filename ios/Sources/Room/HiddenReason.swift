import Foundation
import SayAheadCore

/// Plain words for why the meaning guard hid a draft. The Composer stores failures as
/// "rule" or "rule: tile"; these match the web app's wording.
enum HiddenReason {
    static func plain(_ failure: String) -> String {
        let parts = failure.split(separator: ":", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
        let tile = parts.count > 1 ? parts[1] : nil
        switch MeaningGuard.Rule(rawValue: parts.first ?? "") {
        case .keepsTile: return "left out “\(tile ?? "a tile")”"
        case .keepsTyped: return "changed your typed words"
        case .asksQuestion: return "didn’t ask your question"
        case .noAddedRefusal: return "added a refusal you didn’t choose"
        case .noAddedFeeling: return "added “\(tile ?? "a feeling")”, which you didn’t choose"
        case .noAddedQuestion: return "added a question you didn’t ask"
        case .length: return "was too long"
        case nil: return failure
        }
    }

    /// "It left out “Not yet”, and added a question you didn’t ask."
    static func sentence(_ failures: [String]) -> String {
        var seen = Set<String>()
        let reasons = failures.map(plain).filter { seen.insert($0).inserted }
        return "It " + reasons.joined(separator: ", and ") + "."
    }
}
