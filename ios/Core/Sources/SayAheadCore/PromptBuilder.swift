import Foundation

/// Renders the shared prompt templates (shared/prompts/*.txt). Mirrors web/src/core/prompt.ts.
/// `{{name}}` placeholders are replaced with values, and an unknown one is left as is so a typo
/// shows up in testing.
public enum PromptBuilder {
    public static func render(_ template: String, _ values: [String: String]) -> String {
        var out = template
        for (key, value) in values {
            out = out.replacingOccurrences(of: "{{\(key)}}", with: value)
        }
        return out
    }

    /// What kind of item this is, in words the model is shown in the prompt examples.
    public static func hint(for item: ChosenItem) -> String {
        switch item {
        case .core(let tile):
            if tile.polarity == .negative { return "refusal" }
            switch tile.kind {
            case .immediate, .response: return "answer"
            case .feeling: return "feeling or need"
            case .question: return "question"
            }
        case .term: return "thing at this visit"
        case .question: return "question"
        }
    }

    /// The numbered item list: `1. Not yet (refusal)`.
    public static func itemList(_ chosen: [ChosenItem]) -> String {
        guard !chosen.isEmpty else { return "(nothing)" }
        return chosen.enumerated()
            .map { "\($0.offset + 1). \($0.element.display) (\(hint(for: $0.element)))" }
            .joined(separator: "\n")
    }

    /// The compose request (compose.prompt.txt).
    public static func compose(template: String, visitTitle: String, heard: String = "",
                               chosen: [ChosenItem], typed: String) -> String {
        let typedText = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        let heardText = heard.trimmingCharacters(in: .whitespacesAndNewlines)
        return render(template, [
            "visitTitle": visitTitle.isEmpty ? "(not set)" : visitTitle,
            "heard": heardText.isEmpty ? "(nothing)" : "\"\(heardText)\"",
            "items": itemList(chosen),
            "typed": typedText.isEmpty ? "(nothing)" : typedText,
        ])
    }

    /// The repair request (compose.repair.txt): the original request plus what went wrong.
    public static func repair(template: String, request: String, problems: [String]) -> String {
        render(template, [
            "request": request.trimmingCharacters(in: .whitespacesAndNewlines),
            "problems": problems.joined(separator: "; "),
        ])
    }

    /// Plain-language problems from guard failures, deduplicated and in a stable order.
    public static func problems(from failures: [MeaningGuard.Failure]) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for failure in failures {
            let text: String
            switch failure.rule {
            case .keepsTile: text = "they left out \"\(failure.tile ?? "an item")\""
            case .keepsTyped: text = "they changed the typed words"
            case .asksQuestion: text = "it must be a question"
            case .noAddedRefusal: text = "they added a refusal nobody chose"
            case .noAddedFeeling: text = "they added the feeling \"\(failure.tile ?? "")\""
            case .noAddedQuestion: text = "they asked a question nobody chose"
            case .length: text = "they were too long"
            }
            if seen.insert(text).inserted { out.append(text) }
        }
        return out
    }
}
