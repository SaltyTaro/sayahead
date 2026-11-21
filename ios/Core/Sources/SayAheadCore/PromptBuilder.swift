import Foundation

/// Renders the shared prompt templates (shared/prompts/*.txt). `{{name}}` placeholders are
/// replaced with values, and anything unknown is left as is so a typo shows up in testing.
public enum PromptBuilder {
    public static func render(_ template: String, _ values: [String: String]) -> String {
        var out = template
        for (key, value) in values {
            out = out.replacingOccurrences(of: "{{\(key)}}", with: value)
        }
        return out
    }

    /// The compose request: visit title, tapped tiles in order (bracketed), and typed text.
    public static func compose(template: String, visitTitle: String, chosen: [ChosenItem],
                               typed: String) -> String {
        let tiles = chosen.isEmpty ? "(nothing)" : chosen.map { "[\($0.display)]" }.joined(separator: " ")
        let typedText = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        return render(template, [
            "visitTitle": visitTitle.isEmpty ? "(not set)" : visitTitle,
            "tiles": tiles,
            "typed": typedText.isEmpty ? "(nothing)" : typedText,
        ])
    }
}
