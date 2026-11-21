import Foundation
import SayAheadCore

/// The shared contract, bundled from ../shared as a folder named "shared".
struct SharedResources {
    struct Probe: Decodable {
        struct Case: Decodable, Identifiable {
            let id: String
            let tiles: [String]
            let typed: String
        }
        let visitTitle: String
        let cases: [Case]
    }

    let tiles: CoreTileSet
    let guardConfig: GuardConfig
    let sampleBoard: VisitBoard
    let composeInstructions: String
    let composePrompt: String
    let composeRepair: String
    let boardInstructions: String
    let recapInstructions: String
    let probe: Probe

    enum LoadError: Error, CustomStringConvertible {
        case missing(String)
        var description: String {
            switch self {
            case .missing(let path): return "Missing bundled resource shared/\(path)"
            }
        }
    }

    static func load(bundle: Bundle = .main) throws -> SharedResources {
        func data(_ path: String) throws -> Data {
            guard let root = bundle.resourceURL?.appendingPathComponent("shared") else {
                throw LoadError.missing(path)
            }
            let url = root.appendingPathComponent(path)
            guard FileManager.default.fileExists(atPath: url.path) else { throw LoadError.missing(path) }
            return try Data(contentsOf: url)
        }
        func text(_ path: String) throws -> String {
            String(decoding: try data(path), as: UTF8.self)
        }
        return SharedResources(
            tiles: try CoreTileSet.decode(data("core-tiles.json")),
            guardConfig: try GuardConfig.decode(data("guard-config.json")),
            sampleBoard: try VisitBoard.decode(data("sample/sample-board.json")),
            composeInstructions: try text("prompts/compose.instructions.txt"),
            composePrompt: try text("prompts/compose.prompt.txt"),
            composeRepair: try text("prompts/compose.repair.txt"),
            boardInstructions: try text("prompts/board.instructions.txt"),
            recapInstructions: try text("prompts/recap.instructions.txt"),
            probe: try JSONDecoder().decode(Probe.self, from: data("eval/guardrail-probe.json"))
        )
    }

    /// Resolves a probe tile string: a core tile id, else a board question, else a board term.
    func chosenItem(for raw: String) -> ChosenItem {
        if let tile = tiles.tile(id: raw) { return .core(tile) }
        if sampleBoard.topics.contains(where: { $0.questions.contains(raw) }) { return .question(raw) }
        return .term(raw)
    }
}
