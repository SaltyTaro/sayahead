import SwiftUI
import SayAheadCore

/// Check and change a board: the visit name, topics, words, questions and "You may hear".
struct BoardEditorView: View {
    @Binding var board: VisitBoard
    let note: String

    var body: some View {
        Form {
            Section {
                TextField("Visit name", text: $board.title)
                    .font(.title3.weight(.semibold))
            } footer: {
                Text(note)
            }
            ForEach($board.topics) { $topic in
                Section {
                    TextField("Topic", text: $topic.label).font(.headline)
                    TextField("What it is, in plain words", text: $topic.gloss, axis: .vertical)
                        .foregroundStyle(Theme.muted)
                    if !topic.pages.isEmpty {
                        Text("Handout page \(topic.pages.map(String.init).joined(separator: ", "))")
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                    }
                    StringListEditor(title: "Words to tap", items: $topic.words, limit: 5, placeholder: "Add a word")
                    StringListEditor(title: "Questions to tap", items: $topic.questions, limit: 3,
                                     placeholder: "Add a question", makeQuestion: true)
                    Button("Remove this topic", role: .destructive) {
                        let id = topic.id
                        // Removed on the next turn of the run loop: the ForEach still holds a
                        // binding to this topic while the button action runs.
                        DispatchQueue.main.async {
                            board.topics.removeAll { $0.id == id }
                            board.youMayHear.removeAll { $0.topicId == id }
                        }
                    }
                } header: {
                    Text(topic.label.isEmpty ? "Topic" : topic.label)
                }
            }
            if board.topics.count < 8 {
                Section {
                    Button {
                        let used = Set(board.topics.map(\.id))
                        var n = board.topics.count + 1
                        while used.contains("t\(n)") { n += 1 }
                        board.topics.append(.init(id: "t\(n)", label: "", gloss: "", pages: [], words: [], questions: []))
                    } label: {
                        Label("Add a topic", systemImage: "plus")
                    }
                }
            }
            Section {
                ForEach(board.youMayHear.indices, id: \.self) { index in
                    TextField("Phrase", text: $board.youMayHear[index].phrase)
                }
                .onDelete { board.youMayHear.remove(atOffsets: $0) }
            } header: {
                Text("You may hear")
            } footer: {
                Text("Things staff may say. In the room, tapping one tells the AI what you are answering. Swipe to remove.")
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.ground)
    }
}

struct StringListEditor: View {
    let title: String
    @Binding var items: [String]
    let limit: Int
    let placeholder: String
    var makeQuestion = false
    @State private var draft = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.subheadline.weight(.semibold))
            ForEach(items, id: \.self) { item in
                HStack {
                    Text(item)
                    Spacer()
                    Button {
                        items.removeAll { $0 == item }
                    } label: {
                        Image(systemName: "minus.circle.fill").foregroundStyle(.red)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel("Remove \(item)")
                }
            }
            if items.count < limit {
                HStack {
                    TextField(placeholder, text: $draft)
                        .onSubmit(add)
                    Button("Add", action: add)
                        .buttonStyle(.borderless)
                        .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func add() {
        var text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !items.contains(where: { $0.lowercased() == text.lowercased() }) else { return }
        if makeQuestion && !text.hasSuffix("?") { text += "?" }
        items.append(text)
        draft = ""
    }
}
