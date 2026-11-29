import SwiftUI
import SayAheadCore

/// Type the 6-character code shown by the web app's "Send to my phone".
struct CodeEntryView: View {
    let onOpen: (Visit) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var code: String
    @State private var busy = false
    @State private var error: String?
    @FocusState private var focused: Bool

    init(code: String = "", onOpen: @escaping (Visit) -> Void) {
        self.onOpen = onOpen
        _code = State(initialValue: code)
    }

    private var ready: Bool { ShareCode.normalize(code).count == ShareCode.length }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("On your laptop, open the board in SayAhead, choose “Send to my phone”, and type the code it shows.")
                        .font(.body)
                    TextField("Code", text: $code, prompt: Text("K7P 3QX").foregroundStyle(Theme.muted))
                        .font(.system(.largeTitle, design: .monospaced).bold())
                        .multilineTextAlignment(.center)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .padding(.vertical, 14)
                        .background(Theme.panel, in: .rect(cornerRadius: Theme.radius))
                        .overlay {
                            RoundedRectangle(cornerRadius: Theme.radius)
                                .strokeBorder(focused ? Theme.ink : Theme.lineStrong, lineWidth: focused ? 3 : 2)
                        }
                        .focused($focused)
                        .onSubmit { Task { await open() } }
                        .accessibilityLabel("Code")
                    if let error {
                        Label {
                            Text(error).font(.callout).foregroundStyle(Theme.ink)
                        } icon: {
                            Inset(symbol: "exclamationmark.triangle", size: .small)
                        }
                        .labelStyle(InsetLabelStyle(alignment: .top))
                    }
                    Button {
                        Task { await open() }
                    } label: {
                        if busy {
                            ProgressView().tint(Theme.onSign)
                        } else {
                            Label("Open board", systemImage: "arrow.down.circle.fill")
                        }
                    }
                    .buttonStyle(.signPrimary)
                    .disabled(busy || !ready)
                    Text("Codes work for 48 hours. Only the board’s words are shared, never what you say.")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                }
                .padding()
            }
            .background(Theme.ground)
            .navigationTitle("Open a board from a code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .onAppear { focused = code.isEmpty }
        }
    }

    private func open() async {
        guard !busy, ready else { return }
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
