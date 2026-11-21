import Foundation

/// Text helpers for the meaning guard. The rules are in docs/GUARD.md, and the web app implements
/// the same ones in web/src/core/textMatch.ts. Keep the two in step.
public enum TextMatch {
    /// Lowercases, maps curly apostrophes to `'`, and collapses whitespace.
    public static func normalize(_ text: String) -> String {
        let lowered = text.lowercased()
            .replacingOccurrences(of: "\u{2019}", with: "'")
            .replacingOccurrences(of: "\u{2018}", with: "'")
        return lowered.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }

    /// Characters that are part of a word: a-z, 0-9 and the apostrophe.
    static func isWordChar(_ c: Character) -> Bool {
        if c == "'" { return true }
        return isAlnum(c)
    }

    static func isAlnum(_ c: Character) -> Bool {
        guard let ascii = c.asciiValue else { return false }
        return (ascii >= 97 && ascii <= 122) || (ascii >= 48 && ascii <= 57)
    }

    /// Word character at a position. An apostrophe only counts inside a word, as in "it's",
    /// so a quoted 'scan' still matches "scan".
    static func isWordChar(at index: Int, in chars: [Character]) -> Bool {
        let c = chars[index]
        guard c == "'" else { return isAlnum(c) }
        let leftIsAlnum = index > 0 && isAlnum(chars[index - 1])
        let rightIsAlnum = index + 1 < chars.count && isAlnum(chars[index + 1])
        return leftIsAlnum && rightIsAlnum
    }

    /// True if `alt` occurs in `text`. Both must already be normalised. An `alt` that starts with
    /// "n't" is a plain substring match, and anything else must sit on word boundaries.
    public static func has(_ text: String, _ alt: String) -> Bool {
        let needle = normalize(alt)
        guard !needle.isEmpty else { return false }
        if needle.hasPrefix("n't") { return text.contains(needle) }

        let hay = Array(text)
        let pat = Array(needle)
        guard pat.count <= hay.count else { return false }
        var start = 0
        while start + pat.count <= hay.count {
            if Array(hay[start..<(start + pat.count)]) == pat {
                let beforeOK = start == 0 || !isWordChar(at: start - 1, in: hay)
                let end = start + pat.count
                let afterOK = end == hay.count || !isWordChar(at: end, in: hay)
                if beforeOK && afterOK { return true }
            }
            start += 1
        }
        return false
    }

    /// Splits on anything that isn't a-z, 0-9 or `'`.
    public static func words(_ text: String) -> [String] {
        var out: [String] = []
        var current = ""
        for c in normalize(text) {
            if isWordChar(c) {
                current.append(c)
            } else if !current.isEmpty {
                out.append(current)
                current = ""
            }
        }
        if !current.isEmpty { out.append(current) }
        // Strip leading or trailing apostrophes left by quoting.
        return out.map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "'")) }
            .filter { !$0.isEmpty }
    }

    /// Content tokens: words that aren't stopwords and are at least 2 characters long.
    public static func contentTokens(_ text: String, stopwords: Set<String>) -> [String] {
        var seen = Set<String>()
        return words(text).filter { token in
            guard token.count >= 2, !stopwords.contains(token), !seen.contains(token) else {
                return false
            }
            seen.insert(token)
            return true
        }
    }

    /// Simple inflections of a token: plural, -ed and -ing, in both directions.
    public static func tokenForms(_ token: String) -> Set<String> {
        var forms: Set<String> = [token, token + "s", token + "es", token + "ed", token + "d", token + "ing"]
        if token.hasSuffix("e") { forms.insert(String(token.dropLast()) + "ing") }
        if token.hasSuffix("s"), token.count > 2 { forms.insert(String(token.dropLast())) }
        if token.hasSuffix("ing"), token.count >= 6 {
            let base = String(token.dropLast(3))
            forms.insert(base)
            forms.insert(base + "e")
        }
        if token.hasSuffix("ed"), token.count >= 5 {
            let base = String(token.dropLast(2))
            forms.insert(base)
            forms.insert(base + "e")
        }
        return forms
    }

    /// True if `token`, or a simple inflection of it (plural, -ed, -ing), is a whole word of `text`.
    public static func tokenMatches(_ token: String, in text: String) -> Bool {
        tokenForms(token).contains { has(text, $0) }
    }

    /// Typed text reads as a question if it ends with "?" or starts with a question word.
    public static func looksLikeQuestion(_ text: String, questionWords: Set<String>) -> Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return false }
        if t.hasSuffix("?") { return true }
        guard let first = words(t).first else { return false }
        return questionWords.contains(first)
    }

    /// Number of sentences: runs of . ! ? end a sentence, and a trailing fragment counts as one.
    public static func sentenceCount(_ text: String) -> Int {
        var count = 0
        var inTerminator = false
        var sawContentSinceTerminator = false
        for c in text {
            if c == "." || c == "!" || c == "?" {
                if !inTerminator && sawContentSinceTerminator { count += 1 }
                inTerminator = true
                sawContentSinceTerminator = false
            } else {
                inTerminator = false
                if !c.isWhitespace { sawContentSinceTerminator = true }
            }
        }
        if sawContentSinceTerminator { count += 1 }
        return count
    }

    public static func wordCount(_ text: String) -> Int {
        text.split(whereSeparator: { $0.isWhitespace }).count
    }
}
