import SwiftUI
import UniformTypeIdentifiers

/// The visits on this iPhone, plus the two ways to add one: build a board from the clinic's PDF
/// (Gemini in the cloud), or open a board sent from the web app with a code.
struct HomeView: View {
    @EnvironmentObject private var visits: VisitStore
    @State private var path: [String] = []
    @State private var importing = false
    @State private var importError: String?
    @State private var picked: PickedPDF?
    @State private var enteringCode = false
    /// Opened after the sheet that created it has gone away.
    @State private var openAfterSheet: String?

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    Text("Say your own thing when the visit goes off script. In the room, tap a few tiles, check the sentence, and speak it. Drafting works offline on this iPhone.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Section("Your visits") {
                    ForEach(visits.visits) { visit in
                        NavigationLink(value: visit.id) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(visit.title).font(.headline)
                                Text(visit.summary).font(.footnote).foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .swipeActions {
                            Button(visit.id == VisitStore.sampleID ? "Reset" : "Delete", role: .destructive) {
                                visits.delete(id: visit.id)
                            }
                        }
                    }
                }
                Section {
                    Button {
                        importing = true
                    } label: {
                        Label("Prepare from a clinic PDF", systemImage: "doc.badge.plus")
                    }
                    Button {
                        enteringCode = true
                    } label: {
                        Label("Open a board from a code", systemImage: "number.square")
                    }
                    if let importError {
                        Text(importError).font(.footnote).foregroundStyle(.red)
                    }
                } footer: {
                    Text("Gemini reads the handout in the cloud, before the visit. What you say in the room stays on this iPhone.")
                }
            }
            .navigationTitle("SayAhead")
            .navigationDestination(for: String.self) { id in
                if let visit = visits.visit(id: id) {
                    RoomView(visit: visit)
                } else {
                    Text("This visit was deleted.").foregroundStyle(.secondary)
                }
            }
            .fileImporter(isPresented: $importing, allowedContentTypes: [.pdf]) { result in
                importError = nil
                switch result {
                case .success(let url):
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    do {
                        let data = try Data(contentsOf: url)
                        guard data.count <= 15 * 1024 * 1024 else {
                            importError = "That PDF is larger than 15 MB."
                            return
                        }
                        picked = PickedPDF(name: url.lastPathComponent, data: data)
                    } catch {
                        importError = "The PDF couldn’t be read: \(error.localizedDescription)"
                    }
                case .failure(let error):
                    importError = "The PDF couldn’t be opened: \(error.localizedDescription)"
                }
            }
            .sheet(item: $picked, onDismiss: openPending) { pdf in
                PrepareView(pdf: pdf) { visit in
                    visits.save(visit)
                    openAfterSheet = visit.id
                    picked = nil
                }
            }
            .sheet(isPresented: $enteringCode, onDismiss: openPending) {
                CodeEntryView { visit in
                    visits.save(visit)
                    openAfterSheet = visit.id
                    enteringCode = false
                }
            }
        }
    }

    private func openPending() {
        if let id = openAfterSheet {
            openAfterSheet = nil
            path = [id]
        }
    }
}

struct PickedPDF: Identifiable {
    let id = UUID()
    let name: String
    let data: Data
}
