import Foundation
import XCTest
@testable import SayAheadCore

/// Runs the shared vectors in shared/eval/board-cases.json. The web app runs the same file.
final class BoardTests: XCTestCase {
    func caseFile() throws -> [[String: Any]] {
        let url = GuardTests.shared.appendingPathComponent("eval/board-cases.json")
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        return try XCTUnwrap(root["cases"] as? [[String: Any]])
    }

    func testSharedVectors() throws {
        let cases = try caseFile()
        XCTAssertFalse(cases.isEmpty)
        for c in cases {
            let id = c["id"] as? String ?? "?"
            let input = try JSONSerialization.data(withJSONObject: try XCTUnwrap(c["input"]))
            let pageCount = c["pageCount"] as? Int
            if c["expectError"] as? Bool == true {
                XCTAssertThrowsError(try BoardNormalizer.normalize(json: input, pageCount: pageCount), id)
            } else {
                let expectData = try JSONSerialization.data(withJSONObject: try XCTUnwrap(c["expect"]))
                let expected = try JSONDecoder().decode(VisitBoard.self, from: expectData)
                let actual = try BoardNormalizer.normalize(json: input, pageCount: pageCount)
                XCTAssertEqual(actual, expected, id)
            }
        }
    }

    func testSampleBoardIsUnchanged() throws {
        let data = try Data(contentsOf: GuardTests.shared.appendingPathComponent("sample/sample-board.json"))
        let sample = try VisitBoard.decode(data)
        XCTAssertEqual(try BoardNormalizer.normalize(json: data, pageCount: 4), sample)
    }

    func testRejectsNonObjects() {
        XCTAssertThrowsError(try BoardNormalizer.normalize(json: Data("null".utf8)))
        XCTAssertThrowsError(try BoardNormalizer.normalize(json: Data("[1,2]".utf8)))
    }

    func testShareCodes() {
        XCTAssertEqual(ShareCode.normalize(" k7p-3qx "), "K7P3QX")
        XCTAssertTrue(ShareCode.isValid("K7P3QX"))
        XCTAssertFalse(ShareCode.isValid("K7P3Q"))
        XCTAssertFalse(ShareCode.isValid("K0P3QX"))
        XCTAssertEqual(ShareCode.format("K7P3QX"), "K7P 3QX")
        for c in "0O1IL2Z5S8B" { XCTAssertFalse(ShareCode.alphabet.contains(c)) }
    }
}
