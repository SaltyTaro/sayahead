import Foundation

/// What the person said during the visit, kept only on this device (Documents/visit-log.json).
/// The on-device-only recap reads it later.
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
    }

    @Published private(set) var entries: [Entry] = []
    private let url: URL? = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first?
        .appendingPathComponent("visit-log.json")

    init() {
        if let url, let data = try? Data(contentsOf: url) {
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            entries = (try? decoder.decode([Entry].self, from: data)) ?? []
        }
    }

    func add(_ text: String, how: Entry.How, source: String? = nil, edited: Bool = false) {
        entries.append(Entry(date: Date(), text: text, how: how, source: source, edited: edited))
        save()
    }

    func clear() {
        entries = []
        save()
    }

    private func save() {
        guard let url else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted]
        try? encoder.encode(entries).write(to: url, options: [.atomic, .completeFileProtection])
    }
}
