import SwiftUI
import SayAheadCore

/// Builds a board from the picked PDF with Gemini in the cloud, then lets the person check it.
struct PrepareView: View {
    let pdf: PickedPDF
    let onSave: (Visit) -> Void

    @EnvironmentObject private var app: AppModel
    @Environment(\.dismiss) private var dismiss

    enum Phase {
        case ready
        case building(Date)
        case review(BoardBuilder.Built)
        case failed(String)
    }

    @State private var phase: Phase
    @State private var board: VisitBoard

    init(pdf: PickedPDF, phase: Phase = .ready, board: VisitBoard? = nil, onSave: @escaping (Visit) -> Void) {
        self.pdf = pdf
        self.onSave = onSave
        _phase = State(initialValue: phase)
        _board = State(initialValue: board ?? VisitBoard(title: "", topics: [], youMayHear: []))
    }

    var body: some View {
        NavigationStack {
            Group {
                switch phase {
                case .ready:
                    readyView
                case .building(let started):
                    buildingView(started)
                case .review(let built):
                    BoardEditorView(board: $board, note: "Built in the cloud by \(built.model) in \(Theme.seconds(built.millis)). Check that it matches your visit; nothing here is medical advice.")
                case .failed(let message):
                    ContentUnavailableView {
                        Label("The board wasn’t built", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Try again") { Task { await build() } }
                            .buttonStyle(SignButtonStyle(kind: .primary, fullWidth: false))
                    }
                    .background(Theme.ground)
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
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(pdf.name).font(.headline).foregroundStyle(Theme.ink)
                        Text(Int64(pdf.data.count).formatted(.byteCount(style: .file)))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Inset(symbol: "doc.text", size: .large)
                }
                .labelStyle(InsetLabelStyle())
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.panel, in: .rect(cornerRadius: Theme.radius))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.radius).strokeBorder(Theme.line, lineWidth: 1)
                }
                Text("Gemini reads this handout in the cloud and makes a board of the words and questions this visit is likely to need. You can check and change everything before the visit.")
                    .font(.body)
                Label {
                    Text("Use the clinic’s general handout, not your medical record. The board leaves out names, dates of birth, phone numbers and ID numbers.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } icon: {
                    Inset(symbol: "lock", size: .small)
                }
                .labelStyle(InsetLabelStyle(alignment: .top))
                Button {
                    Task { await build() }
                } label: {
                    Label("Build my board", systemImage: "cloud.fill")
                }
                .buttonStyle(.signPrimary)
            }
            .padding()
        }
        .background(Theme.ground)
    }

    /// The build timer reads like a departures board while Gemini works. It scrolls when the text
    /// is too large to fit.
    private func buildingView(_ started: Date) -> some View {
        ViewThatFits(in: .vertical) {
            buildingContent(started)
            ScrollView { buildingContent(started) }
        }
        .background(Theme.ground)
    }

    private func buildingContent(_ started: Date) -> some View {
        VStack(spacing: 20) {
            Spacer(minLength: 0)
            Text("Reading \(pdf.name) in the cloud")
                .font(.headline)
                .multilineTextAlignment(.center)
            TimelineView(.periodic(from: started, by: 0.1)) { context in
                Text(String(format: "%.1f s", context.date.timeIntervalSince(started)))
                    .font(Theme.display(60, relativeTo: .largeTitle))
                    .monospacedDigit()
                    .foregroundStyle(Theme.sign)
                    .padding(.horizontal, 28)
                    .padding(.top, 18)
                    .padding(.bottom, 8)
                    .background(Theme.frame, in: .rect(cornerRadius: Theme.radius))
            }
            .accessibilityLabel("Building the board")
            Text("This happens only now, before the visit. It usually takes 5 to 20 seconds.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
        .padding()
        .frame(maxWidth: .infinity)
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
