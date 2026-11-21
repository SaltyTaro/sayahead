import Foundation

/// The model-free sentence built from the tiles alone (docs/GUARD.md, "The template sentence").
/// It is what "Speak tiles" says, and the fallback when no draft passes the guard.
public enum TemplateSentence {
    public static func make(chosen: [ChosenItem], typed: String) -> String {
        var parts: [String] = []
        var pendingStem: String?

        /// `piece` is the item as its own sentence. `raw` is the item as it reads after a stem
        /// such as "Can I", so a board term isn't capitalised mid-sentence.
        func emit(_ piece: String, raw: String) {
            if let stem = pendingStem {
                parts.append("\(stem) \(stripTerminal(raw))?")
                pendingStem = nil
            } else {
                parts.append(piece)
            }
        }

        for item in chosen {
            switch item {
            case .core(let tile):
                if endsWithTerminal(tile.say) {
                    emit(tile.say, raw: tile.say)
                } else if pendingStem == nil {
                    pendingStem = tile.say
                } else {
                    emit(tile.say, raw: tile.say)
                }
            case .term(let term):
                emit(sentenceCase(term) + ".", raw: term)
            case .question(let question):
                emit(question, raw: question)
            }
        }

        let trimmed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            var line = sentenceCase(trimmed)
            if !endsWithTerminal(line) { line += "." }
            emit(line, raw: trimmed)
        }
        if let stem = pendingStem { parts.append("\(stem)?") }
        return parts.joined(separator: " ")
    }

    static func endsWithTerminal(_ text: String) -> Bool {
        guard let last = text.trimmingCharacters(in: .whitespaces).last else { return false }
        return last == "." || last == "!" || last == "?"
    }

    static func stripTerminal(_ text: String) -> String {
        var t = text.trimmingCharacters(in: .whitespaces)
        while let last = t.last, last == "." || last == "!" || last == "?" { t.removeLast() }
        return t
    }

    /// Capitalises the first letter and leaves the rest alone, so "3D scan" stays "3D scan".
    static func sentenceCase(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.uppercased() + text.dropFirst()
    }
}
