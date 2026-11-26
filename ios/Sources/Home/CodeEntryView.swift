import SwiftUI
import SayAheadCore

/// Type the 6-character code shown by the web app's "Send to my phone".
struct CodeEntryView: View {
    let onOpen: (Visit) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var busy = false
    @State private var error: String?
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("K7P 3QX", text: $code)
                        .font(.system(size: 40, weight: .bold, design: .rounded).monospacedDigit())
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .focused($focused)
                        .onSubmit { Task { await open() } }
                } footer: {
                    Text("On your laptop, open the board in SayAhead, choose “Send to my phone”, and type the code it shows. Codes work for 48 hours. Only the board’s words are shared.")
                }
                if let error {
                    Section { Text(error).foregroundStyle(.red) }
                }
                Section {
                    Button {
                        Task { await open() }
                    } label: {
                        HStack {
                            Spacer()
                            if busy { ProgressView() } else { Text("Open board").bold() }
                            Spacer()
                        }
                    }
                    .disabled(busy || ShareCode.normalize(code).count != ShareCode.length)
                }
            }
            .navigationTitle("Open a board from a code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear { focused = true }
        }
    }

    private func open() async {
        guard !busy else { return }
        busy = true
        error = nil
        defer { busy = false }
        do {
            let board = try await ShareClient.fetchBoard(code: code)
            onOpen(Visit(id: UUID().uuidString, board: board, origin: .code, createdAt: Date()))
        } catch {
            self.error = error.localizedDescription
        }
    }
}
