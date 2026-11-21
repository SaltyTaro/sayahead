import Foundation
import XCTest
@testable import SayAheadCore

/// Runs the shared vectors in shared/eval/guard-cases.json. The web app runs the same file.
final class GuardTests: XCTestCase {
    struct Cases: Decodable {
        struct Case: Decodable {
            let id: String
            let chosen: [[String: String]]
            let typed: String
            let draft: String
            let expectFail: [String]
            let template: String?
        }
        let cases: [Case]
    }

    static let shared: URL = {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { url.deleteLastPathComponent() }
        return url.appendingPathComponent("shared")
    }()

    func load<T: Decodable>(_ path: String, as type: T.Type) throws -> T {
        let data = try Data(contentsOf: Self.shared.appendingPathComponent(path))
        return try JSONDecoder().decode(T.self, from: data)
    }

    func makeGuard() throws -> (MeaningGuard, CoreTileSet) {
        let tiles = try load("core-tiles.json", as: CoreTileSet.self)
        let config = try load("guard-config.json", as: GuardConfig.self)
        return (MeaningGuard(config: config, tiles: tiles), tiles)
    }

    func chosen(_ raw: [[String: String]], tiles: CoreTileSet) throws -> [ChosenItem] {
        try raw.map { entry in
            if let id = entry["core"] {
                let tile = try XCTUnwrap(tiles.tile(id: id), "unknown core tile \(id)")
                return .core(tile)
            }
            if let term = entry["term"] { return .term(term) }
            if let question = entry["question"] { return .question(question) }
            throw NSError(domain: "GuardTests", code: 1)
        }
    }

    func testSharedVectors() throws {
        let (meaningGuard, tiles) = try makeGuard()
        let file = try load("eval/guard-cases.json", as: Cases.self)
        XCTAssertGreaterThan(file.cases.count, 10)
        for c in file.cases {
            let items = try chosen(c.chosen, tiles: tiles)
            let result = meaningGuard.check(chosen: items, typed: c.typed, draft: c.draft)
            let got = Set(result.failedRules.map(\.rawValue))
            XCTAssertEqual(got, Set(c.expectFail), "\(c.id): \(c.draft) -> \(result.failures)")
            if let expected = c.template {
                XCTAssertEqual(TemplateSentence.make(chosen: items, typed: c.typed), expected, c.id)
            }
        }
    }

    func testTilesFileIsWellFormed() throws {
        let tiles = try load("core-tiles.json", as: CoreTileSet.self)
        let ids = tiles.all.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count, "duplicate tile ids")
        for tile in tiles.all {
            XCTAssertFalse(tile.mustInclude.isEmpty, "\(tile.id) has no mustInclude")
            // Every tile's own template text must pass its own guard check.
            XCTAssertTrue(tile.mustInclude.allSatisfy { group in
                group.contains { TextMatch.has(TextMatch.normalize(tile.say), $0) }
                    || tile.kind == .question || tile.kind == .feeling
            }, "\(tile.id): say doesn't satisfy its own mustInclude")
        }
        XCTAssertTrue(tiles.feelings.allSatisfy { $0.flagIfUnchosen != nil })
    }

    func testSampleBoardDecodes() throws {
        let board = try load("sample/sample-board.json", as: VisitBoard.self)
        XCTAssertGreaterThanOrEqual(board.topics.count, 3)
        let ids = Set(board.topics.map(\.id))
        XCTAssertTrue(board.youMayHear.allSatisfy { ids.contains($0.topicId) })
    }

    func testTextMatchBoundaries() {
        let t = TextMatch.normalize("It\u{2019}s NOT ready, 'scan' now")
        XCTAssertTrue(TextMatch.has(t, "not ready"))
        XCTAssertTrue(TextMatch.has(t, "scan"))
        XCTAssertFalse(TextMatch.has(t, "no"))
        XCTAssertTrue(TextMatch.has(TextMatch.normalize("I don't know"), "n't"))
        XCTAssertFalse(TextMatch.has(TextMatch.normalize("I can't"), "can"))
        XCTAssertEqual(TextMatch.sentenceCount("One. Two! Three?"), 3)
        XCTAssertEqual(TextMatch.sentenceCount("One... two"), 2)
    }

    func testPromptRendering() {
        let tile = CoreTile(id: "not-yet", label: "Not yet", say: "Not yet.", kind: .response,
                            polarity: .negative, mustInclude: [["not yet"]])
        let prompt = PromptBuilder.compose(
            template: "Visit: {{visitTitle}}\nThey tapped, in order: {{tiles}}\nThey also typed: {{typed}}\n",
            visitTitle: "Dental", chosen: [.core(tile), .term("3D scan")], typed: " ")
        XCTAssertEqual(prompt, "Visit: Dental\nThey tapped, in order: [Not yet] [3D scan]\nThey also typed: (nothing)\n")
    }
}
