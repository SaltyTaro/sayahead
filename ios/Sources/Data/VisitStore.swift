import Foundation
import SayAheadCore

/// One clinic visit and its board.
struct Visit: Codable, Identifiable, Hashable {
    enum Origin: String, Codable {
        case sample, pdf, code
    }

    var id: String
    var board: VisitBoard
    var origin: Origin
    var createdAt: Date
    var pdfName: String?
    var pdfPages: Int?
    var buildMillis: Int?
    var buildModel: String?

    var title: String { board.title }

    var summary: String {
        let topics = board.topics.count == 1 ? "1 topic" : "\(board.topics.count) topics"
        switch origin {
        case .sample: return "Sample visit · \(topics)"
        case .pdf: return "From \(pdfName ?? "a PDF") · \(topics)"
        case .code: return "Opened from a code · \(topics)"
        }
    }
}

/// Visits and their handout PDFs, on this iPhone only (Documents/visits.json, Documents/handouts).
@MainActor
final class VisitStore: ObservableObject {
    static let sampleID = "sample"

    @Published private(set) var visits: [Visit] = []

    private let sampleBoard: VisitBoard?
    private let fileURL: URL?
    private let handoutsDir: URL?

    init(sampleBoard: VisitBoard?) {
        self.sampleBoard = sampleBoard
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        fileURL = docs?.appendingPathComponent("visits.json")
        handoutsDir = docs?.appendingPathComponent("handouts", isDirectory: true)
        load()
    }

    func visit(id: String) -> Visit? {
        visits.first { $0.id == id }
    }

    func save(_ visit: Visit) {
        if let index = visits.firstIndex(where: { $0.id == visit.id }) {
            visits[index] = visit
        } else {
            visits.append(visit)
        }
        persist()
    }

    /// Deleting the sample puts the original back.
    func delete(id: String) {
        visits.removeAll { $0.id == id }
        if id == Self.sampleID {
            if let sample = makeSample() { visits.insert(sample, at: 0) }
        } else if let dir = handoutsDir {
            try? FileManager.default.removeItem(at: dir.appendingPathComponent("\(id).pdf"))
        }
        persist()
    }

    func saveHandout(_ data: Data, for id: String) {
        guard let dir = handoutsDir else { return }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try? data.write(to: dir.appendingPathComponent("\(id).pdf"), options: [.atomic, .completeFileProtection])
    }

    /// The handout PDF for a visit: bundled for the sample, saved on this iPhone for imports.
    func handoutURL(for id: String) -> URL? {
        let url: URL?
        if id == Self.sampleID {
            url = Bundle.main.resourceURL?.appendingPathComponent("shared/sample/clinic-handout.pdf")
        } else {
            url = handoutsDir?.appendingPathComponent("\(id).pdf")
        }
        guard let url, FileManager.default.fileExists(atPath: url.path) else { return nil }
        return url
    }

    private func makeSample() -> Visit? {
        guard let board = sampleBoard else { return nil }
        return Visit(id: Self.sampleID, board: board, origin: .sample, createdAt: Date(),
                     pdfName: "clinic-handout.pdf", pdfPages: 4)
    }

    private func load() {
        var loaded: [Visit] = []
        if let url = fileURL, let data = try? Data(contentsOf: url) {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            loaded = (try? decoder.decode([Visit].self, from: data)) ?? []
        }
        if !loaded.contains(where: { $0.id == Self.sampleID }), let sample = makeSample() {
            loaded.insert(sample, at: 0)
        }
        visits = loaded
    }

    private func persist() {
        guard let url = fileURL else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? encoder.encode(visits).write(to: url, options: [.atomic, .completeFileProtection])
    }
}
