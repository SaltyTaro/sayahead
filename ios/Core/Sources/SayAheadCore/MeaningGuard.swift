import Foundation

/// Deterministic check that a model draft still says what the person chose, and nothing they
/// didn't choose. The spec is docs/GUARD.md.
public struct MeaningGuard: Sendable {
    public enum Rule: String, Codable, Sendable, CaseIterable {
        case keepsTile = "keeps-tile"
        case keepsTyped = "keeps-typed"
        case asksQuestion = "asks-question"
        case noAddedRefusal = "no-added-refusal"
        case noAddedFeeling = "no-added-feeling"
        case noAddedQuestion = "no-added-question"
        case length
    }

    public struct Failure: Hashable, Sendable {
        public let rule: Rule
        /// The tile involved, shown to the person under "Why not?".
        public let tile: String?
    }

    public struct Result: Sendable {
        public let failures: [Failure]
        public var pass: Bool { failures.isEmpty }
        public var failedRules: Set<Rule> { Set(failures.map(\.rule)) }
    }

    public let config: GuardConfig
    public let tiles: CoreTileSet
    private let stopwords: Set<String>
    private let questionWords: Set<String>

    public init(config: GuardConfig, tiles: CoreTileSet) {
        self.config = config
        self.tiles = tiles
        stopwords = Set(config.stopwords)
        questionWords = Set(config.questionWords)
    }

    public func check(chosen: [ChosenItem], typed: String, draft: String) -> Result {
        let text = TextMatch.normalize(draft)
        let typedNorm = TextMatch.normalize(typed)
        var failures: [Failure] = []

        // 1. keeps-tile
        for item in chosen {
            switch item {
            case .core(let tile):
                let ok = tile.mustInclude.allSatisfy { group in
                    group.contains { TextMatch.has(text, $0) }
                }
                if !ok { failures.append(Failure(rule: .keepsTile, tile: tile.label)) }
            case .term(let term):
                let tokens = TextMatch.contentTokens(term, stopwords: stopwords)
                let ok = tokens.isEmpty || tokens.contains { TextMatch.tokenMatches($0, in: text) }
                if !ok { failures.append(Failure(rule: .keepsTile, tile: term)) }
            case .question(let question):
                if !covers(text, phrase: question) {
                    failures.append(Failure(rule: .keepsTile, tile: question))
                }
            }
        }

        // 2. keeps-typed
        if !covers(text, phrase: typed) {
            failures.append(Failure(rule: .keepsTyped, tile: nil))
        }

        // 3. asks-question
        let wantsQuestion = chosen.contains { item in
            switch item {
            case .core(let tile): return tile.kind == .question
            case .question: return true
            case .term: return false
            }
        } || TextMatch.looksLikeQuestion(typed, questionWords: questionWords)
        if wantsQuestion && !draft.contains("?") {
            failures.append(Failure(rule: .asksQuestion, tile: nil))
        }

        // 3b. no-added-question: nobody chose a question, so the draft must not ask one.
        if !wantsQuestion && draft.contains("?") {
            failures.append(Failure(rule: .noAddedQuestion, tile: nil))
        }

        // 4. no-added-refusal
        let refusalChosen = chosen.contains { item in
            switch item {
            case .core(let tile):
                return tile.polarity == .negative
                    || hasNegation(TextMatch.normalize(tile.label + " | " + tile.say))
            case .term(let text), .question(let text):
                return hasNegation(TextMatch.normalize(text))
            }
        } || hasNegation(typedNorm)
        if !refusalChosen && hasNegation(text) {
            failures.append(Failure(rule: .noAddedRefusal, tile: nil))
        }

        // 5. no-added-feeling
        let chosenIds = Set(chosen.compactMap { item -> String? in
            if case .core(let tile) = item { return tile.id }
            return nil
        })
        let allowed = TextMatch.normalize(
            (chosen.flatMap(sourceTexts) + [typed]).joined(separator: " | ")
        )
        for feeling in tiles.feelings where !chosenIds.contains(feeling.id) {
            let added = (feeling.flagIfUnchosen ?? []).contains { word in
                TextMatch.has(text, word) && !TextMatch.has(allowed, word)
            }
            if added { failures.append(Failure(rule: .noAddedFeeling, tile: feeling.label)) }
        }

        // 6. length
        if TextMatch.wordCount(draft) > config.maxWords
            || TextMatch.sentenceCount(draft) > config.maxSentences {
            failures.append(Failure(rule: .length, tile: nil))
        }

        return Result(failures: failures)
    }

    /// Everything a chosen item already "says": label, say and mustInclude words for core tiles,
    /// and the text itself for board items.
    private func sourceTexts(_ item: ChosenItem) -> [String] {
        switch item {
        case .core(let tile): return [tile.label, tile.say] + tile.mustInclude.flatMap { $0 }
        case .term(let text), .question(let text): return [text]
        }
    }

    private func hasNegation(_ normalized: String) -> Bool {
        config.negations.contains { TextMatch.has(normalized, $0) }
    }

    /// True if at least `phraseCoverage` of the phrase's content tokens appear in the text.
    /// A phrase with no content tokens is always covered.
    private func covers(_ text: String, phrase: String) -> Bool {
        let tokens = TextMatch.contentTokens(phrase, stopwords: stopwords)
        guard !tokens.isEmpty else { return true }
        let needed = Int((Double(tokens.count) * config.phraseCoverage).rounded(.up))
        let found = tokens.filter { TextMatch.tokenMatches($0, in: text) }.count
        return found >= needed
    }
}
