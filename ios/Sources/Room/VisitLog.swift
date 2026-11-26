import Foundation

/// What the person said in each visit, kept only on this device (Documents/visit-logs.json).
/// The on-device-only recap reads it.
@MainActor
final class VisitLog: ObservableObject {
    struct Entry: Codable, Identifiable, Hashable {
        enum How: String, Codable {
            /// Stop / Wait: spoken at once, no model.
            case immediate
            /// The template sentence from the tiles, no model.
            case tiles
            /// Typed and spoken as typed, no model.
            case typed
            /// A draft from the model, possibly edited.
            case draft
        }

        var id = UUID()
        let date: Date
        let text: String
        let how: How
        /// "on-device" or "cloud" for drafts.
        let source: String?
        let edited: Bool
        /// Shown on screen in Show mode.
        var shown: Bool?

        var detail: String {
            var parts: [String] = []
            switch how {
            case .immediate: parts.append("Stop or Wait, no AI")
            case .tiles: parts.append("Tiles only, no AI")
            case .typed: parts.append("Typed, no AI")
            case .draft: parts.append(source == "on-device" ? "Drafted on this iPhone" : "Drafted in the cloud")
            }
            if edited { parts.append("edited") }
            if shown == true { parts.append("shown on screen") }
            return parts.joined(separator: " · ")
        }
    }

    @Published private(set) var byVisit: [String: [Entry]] = [:]

    private let url: URL? = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
        .appendingPathComponent("visit-logs.json")

    init() {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let url, let data = try? Data(contentsOf: url) {
            byVisit = (try? decoder.decode([String: [Entry]].self, from: data)) ?? [:]
        } else if let old = url?.deletingLastPathComponent().appendingPathComponent("visit-log.json"),
                  let data = try? Data(contentsOf: old) {
            // The M1 build kept one log for the sample visit.
            byVisit["sample"] = (try? decoder.decode([Entry].self, from: data)) ?? []
            save()
        }
    }

    func entries(for visit: String) -> [Entry] {
        byVisit[visit] ?? []
    }

    func add(_ text: String, how: Entry.How, source: String? = nil, edited: Bool = false,
             shown: Bool = false, visit: String) {
        byVisit[visit, default: []].append(Entry(date: Date(), text: text, how: how, source: source,
                                                 edited: edited, shown: shown ? true : nil))
        save()
    }

    func clear(visit: String) {
        byVisit[visit] = []
        save()
    }

    private func save() {
        guard let url else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? encoder.encode(byVisit).write(to: url, options: [.atomic, .completeFileProtection])
    }
}
