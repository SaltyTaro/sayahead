import Foundation

/// Validates and tidies a board from the cloud model: renumbers topic ids t1..tn, trims and
/// dedupes every list to the schema's limits, drops personal data, and keeps page numbers in range.
/// Mirrors normalizeBoard in web/src/ai/board.ts; both run shared/eval/board-cases.json.
public enum BoardNormalizer {
    public struct Invalid: Error, CustomStringConvertible, Equatable {
        public let description: String

        public init(description: String) {
            self.description = description
        }
    }

    static let limits = (title: 60, label: 40, gloss: 140, word: 40, question: 90, phrase: 100)

    /// IDs, phone numbers, dates of birth and email addresses never go on a board.
    static let personal = try! NSRegularExpression(
        pattern: #"\d{6,}|\b\d{3}[-\s.]\d{3}[-\s.]\d{3,4}\b|\b\d{1,2}[/.-]\d{1,2}[/.-]\d{2,4}\b|@"#)

    public static func normalize(json: Data, pageCount: Int? = nil) throws -> VisitBoard {
        let raw: RawBoard
        do {
            raw = try JSONDecoder().decode(RawBoard.self, from: json)
        } catch {
            throw Invalid(description: "The board is empty.")
        }
        return try normalize(raw, pageCount: pageCount)
    }

    public static func normalize(_ raw: RawBoard, pageCount: Int? = nil) throws -> VisitBoard {
        var idMap: [String: String] = [:]
        var topics: [VisitBoard.Topic] = []
        for entry in raw.topics {
            guard let t = entry, topics.count < 8 else { continue }
            let label = clean(t.label, max: limits.label)
            if label.isEmpty || topics.contains(where: { $0.label.lowercased() == label.lowercased() }) { continue }
            let id = "t\(topics.count + 1)"
            if let rawId = t.id { idMap[rawId] = id }
            let pages = Array(Set(t.pages.compactMap { $0 }))
                .filter { $0 >= 1 && (pageCount == nil || $0 <= pageCount!) }
                .sorted()
                .prefix(4)
            let words = uniqueStrings(t.words, max: limits.word, limit: 5)
                .filter { $0.lowercased() != label.lowercased() }
            topics.append(VisitBoard.Topic(
                id: id, label: label, gloss: clean(t.gloss, max: limits.gloss), pages: Array(pages),
                words: words,
                questions: uniqueStrings(t.questions, max: limits.question, limit: 3, transform: asQuestion)))
        }
        guard !topics.isEmpty else {
            throw Invalid(description: "The cloud model found nothing to put on the board.")
        }

        var heard: [VisitBoard.Heard] = []
        for entry in raw.youMayHear {
            guard let h = entry, heard.count < 6 else { continue }
            let phrase = clean(h.phrase, max: limits.phrase)
            guard !phrase.isEmpty, let rawTopic = h.topicId, let topicId = idMap[rawTopic],
                  !heard.contains(where: { $0.phrase == phrase }) else { continue }
            heard.append(VisitBoard.Heard(phrase: phrase, topicId: topicId))
        }

        let title = clean(raw.title, max: limits.title)
        return VisitBoard(title: title.isEmpty ? "Clinic visit" : title, topics: topics, youMayHear: heard)
    }

    static func clean(_ value: String?, max: Int) -> String {
        guard let value else { return "" }
        let text = value.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
        guard !text.isEmpty else { return "" }
        let range = NSRange(text.startIndex..., in: text)
        if personal.firstMatch(in: text, range: range) != nil { return "" }
        guard text.count > max else { return text }
        var cut = String(text.prefix(max - 1))
        while cut.last?.isWhitespace == true { cut.removeLast() }
        return cut + "\u{2026}"
    }

    static func uniqueStrings(_ values: [String?], max: Int, limit: Int,
                              transform: (String) -> String = { $0 }) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        for value in values {
            let text = transform(clean(value, max: max))
            let key = text.lowercased()
            if text.isEmpty || seen.contains(key) { continue }
            seen.insert(key)
            out.append(text)
            if out.count == limit { break }
        }
        return out
    }

    static func asQuestion(_ s: String) -> String {
        if s.isEmpty || s.hasSuffix("?") { return s }
        var base = s
        while let last = base.last, last == "." || last == "!" { base.removeLast() }
        return base + "?"
    }
}

/// What the model returned, decoded leniently: wrong types become nil instead of failing the board.
public struct RawBoard: Decodable {
    public var title: String?
    public var topics: [RawTopic?]
    public var youMayHear: [RawHeard?]

    enum CodingKeys: String, CodingKey { case title, topics, youMayHear }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        title = try? c.decode(String.self, forKey: .title)
        topics = (try? c.decode([Lenient<RawTopic>].self, forKey: .topics))?.map(\.value) ?? []
        youMayHear = (try? c.decode([Lenient<RawHeard>].self, forKey: .youMayHear))?.map(\.value) ?? []
    }
}

public struct RawTopic: Decodable {
    public var id: String?
    public var label: String?
    public var gloss: String?
    public var pages: [Int?]
    public var words: [String?]
    public var questions: [String?]

    enum CodingKeys: String, CodingKey { case id, label, gloss, pages, words, questions }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try? c.decode(String.self, forKey: .id)
        label = try? c.decode(String.self, forKey: .label)
        gloss = try? c.decode(String.self, forKey: .gloss)
        pages = (try? c.decode([LenientInt].self, forKey: .pages))?.map(\.value) ?? []
        words = (try? c.decode([Lenient<String>].self, forKey: .words))?.map(\.value) ?? []
        questions = (try? c.decode([Lenient<String>].self, forKey: .questions))?.map(\.value) ?? []
    }
}

public struct RawHeard: Decodable {
    public var phrase: String?
    public var topicId: String?

    enum CodingKeys: String, CodingKey { case phrase, topicId }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        phrase = try? c.decode(String.self, forKey: .phrase)
        topicId = try? c.decode(String.self, forKey: .topicId)
    }
}

/// Decodes a value if it has the right type, else nil.
struct Lenient<T: Decodable>: Decodable {
    let value: T?
    init(from decoder: Decoder) throws { value = try? T(from: decoder) }
}

/// A whole number written as an integer, an integral double, or a numeric string, like JS Number().
struct LenientInt: Decodable {
    let value: Int?
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let i = try? c.decode(Int.self) {
            value = i
        } else if let d = try? c.decode(Double.self) {
            value = d == d.rounded() ? Int(exactly: d) : nil
        } else if let s = try? c.decode(String.self),
                  let d = Double(s.trimmingCharacters(in: .whitespaces)), d == d.rounded() {
            value = Int(exactly: d)
        } else {
            value = nil
        }
    }
}
