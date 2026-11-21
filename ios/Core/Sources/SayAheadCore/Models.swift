import Foundation

// MARK: - Core tiles (shared/core-tiles.json)

public struct CoreTile: Codable, Hashable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case immediate, response, feeling, question
    }

    public enum Polarity: String, Codable, Sendable {
        case positive, negative
    }

    public let id: String
    public let label: String
    public let say: String
    public let kind: Kind
    public let polarity: Polarity?
    public let mustInclude: [[String]]
    public let flagIfUnchosen: [String]?

    public init(id: String, label: String, say: String, kind: Kind, polarity: Polarity? = nil,
                mustInclude: [[String]], flagIfUnchosen: [String]? = nil) {
        self.id = id
        self.label = label
        self.say = say
        self.kind = kind
        self.polarity = polarity
        self.mustInclude = mustInclude
        self.flagIfUnchosen = flagIfUnchosen
    }
}

public struct CoreTileSet: Codable, Sendable {
    public let version: Int
    public let immediate: [CoreTile]
    public let responses: [CoreTile]
    public let feelings: [CoreTile]
    public let questions: [CoreTile]

    public var all: [CoreTile] { immediate + responses + feelings + questions }

    public func tile(id: String) -> CoreTile? { all.first { $0.id == id } }

    public static func decode(_ data: Data) throws -> CoreTileSet {
        try JSONDecoder().decode(CoreTileSet.self, from: data)
    }
}

// MARK: - Visit board (shared/board.schema.json)

public struct VisitBoard: Codable, Hashable, Sendable {
    public struct Topic: Codable, Hashable, Identifiable, Sendable {
        public var id: String
        public var label: String
        public var gloss: String
        public var pages: [Int]
        public var words: [String]
        public var questions: [String]

        public init(id: String, label: String, gloss: String, pages: [Int], words: [String],
                    questions: [String]) {
            self.id = id
            self.label = label
            self.gloss = gloss
            self.pages = pages
            self.words = words
            self.questions = questions
        }
    }

    public struct Heard: Codable, Hashable, Sendable {
        public var phrase: String
        public var topicId: String

        public init(phrase: String, topicId: String) {
            self.phrase = phrase
            self.topicId = topicId
        }
    }

    public var title: String
    public var topics: [Topic]
    public var youMayHear: [Heard]

    public init(title: String, topics: [Topic], youMayHear: [Heard]) {
        self.title = title
        self.topics = topics
        self.youMayHear = youMayHear
    }

    public static func decode(_ data: Data) throws -> VisitBoard {
        try JSONDecoder().decode(VisitBoard.self, from: data)
    }
}

// MARK: - What the person chose

/// One item in the message bar, in the order the person tapped it.
public enum ChosenItem: Hashable, Sendable {
    /// A model-free tile from core-tiles.json.
    case core(CoreTile)
    /// A topic label or topic word from the visit board.
    case term(String)
    /// A topic question from the visit board.
    case question(String)

    /// The text shown on the tile and given to the model.
    public var display: String {
        switch self {
        case .core(let tile): return tile.label
        case .term(let text), .question(let text): return text
        }
    }
}

// MARK: - Guard settings (shared/guard-config.json)

public struct GuardConfig: Codable, Sendable {
    public let version: Int
    public let maxWords: Int
    public let maxSentences: Int
    public let phraseCoverage: Double
    public let negations: [String]
    public let stopwords: [String]
    public let questionWords: [String]

    public static func decode(_ data: Data) throws -> GuardConfig {
        try JSONDecoder().decode(GuardConfig.self, from: data)
    }
}
