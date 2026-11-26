import SwiftUI
import SayAheadCore

/// Builds a board from the picked PDF with Gemini in the cloud, then lets the person check it.
struct PrepareView: View {
    let pdf: PickedPDF
    let onSave: (Visit) -> Void

    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss

    private enum Phase {
        case ready
        case building(Date)
        case review(BoardBuilder.Built)
        case failed(String)
    }

    @State private var phase: Phase = .ready
    @State private var board = VisitBoard(title: "", topics: [], youMayHear: [])

    var body: some View {
        NavigationStack {
            Group {
                switch phase {
                case .ready:
                    readyView
                case .building(let started):
                    buildingView(started)
                case .review(let built):
                    BoardEditorView(board: $board, note: "Built in the cloud by \(built.model) in \(String(format: "%.1f", Double(built.millis) / 1000)) s. Check that it matches your visit; nothing here is medical advice.")
                case .failed(let message):
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle").font(.largeTitle)
                        Text(message).multilineTextAlignment(.center)
                        Button("Try again") { Task { await build() } }.buttonStyle(.borderedProminent)
                    }
                    .padding()
                }
            }
            .navigationTitle("Prepare a visit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                if case .review(let built) = phase {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") { save(built) }.bold()
                    }
                }
            }
            .interactiveDismissDisabled(isBuilding)
        }
    }

    private var isBuilding: Bool {
        if case .building = phase { return true }
        return false
    }

    private var readyView: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label(pdf.name, systemImage: "doc.richtext").font(.headline)
            Text("Gemini reads this handout in the cloud and makes a board of the words and questions this visit is likely to need. You can check and change everything before the visit.")
            Text("Use the clinic’s general handout, not your medical record. The board leaves out names, dates of birth, phone numbers and ID numbers.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Button {
                Task { await build() }
            } label: {
                Label("Build my board", systemImage: "cloud")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            Spacer()
        }
        .padding()
    }

    private func buildingView(_ started: Date) -> some View {
        VStack(spacing: 16) {
            ProgressView()
            Text("Reading \(pdf.name) in the cloud").font(.headline)
            TimelineView(.periodic(from: started, by: 0.1)) { context in
                Text(String(format: "%.1f s", context.date.timeIntervalSince(started)))
                    .font(.system(size: 44, weight: .bold, design: .rounded).monospacedDigit())
            }
            Text("This happens only now, before the visit. It usually takes 5 to 20 seconds.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    private func build() async {
        guard let resources = app.resources else {
            phase = .failed("The app’s resources didn’t load.")
            return
        }
        phase = .building(Date())
        do {
            let built = try await BoardBuilder(instructions: resources.boardInstructions).build(pdf: pdf.data)
            board = built.board
            phase = .review(built)
        } catch let invalid as BoardNormalizer.Invalid {
            phase = .failed(invalid.description)
        } catch {
            phase = .failed("The board couldn’t be built. Check the internet connection and try again.\n\n\(error.localizedDescription)")
        }
    }

    private func save(_ built: BoardBuilder.Built) {
        let visit = Visit(id: UUID().uuidString, board: board.cleaned(), origin: .pdf, createdAt: Date(),
                          pdfName: pdf.name, pdfPages: built.pages, buildMillis: built.millis,
                          buildModel: built.model)
        app.visits.saveHandout(pdf.data, for: visit.id)
        onSave(visit)
    }
}

extension VisitBoard {
    /// Drops empty topics, words, questions and phrases left behind by editing.
    func cleaned() -> VisitBoard {
        let trim = { (s: String) in s.trimmingCharacters(in: .whitespacesAndNewlines) }
        let topics = self.topics
            .filter { !trim($0.label).isEmpty }
            .map { topic -> Topic in
                var t = topic
                t.label = trim(t.label)
                t.words = t.words.map(trim).filter { !$0.isEmpty }
                t.questions = t.questions.map(trim).filter { !$0.isEmpty }
                return t
            }
        let ids = Set(topics.map(\.id))
        let heard = youMayHear.filter { !trim($0.phrase).isEmpty && ids.contains($0.topicId) }
        return VisitBoard(title: trim(title).isEmpty ? "Clinic visit" : trim(title), topics: topics, youMayHear: heard)
    }
}
