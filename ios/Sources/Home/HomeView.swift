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
    @State private var showSettings = false
    /// Opened after the sheet that created it has gone away.
    @State private var openAfterSheet: String?

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Say your own thing when the visit goes off script.")
                            .font(Theme.display(30, relativeTo: .title))
                            .foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("Tap a few tiles, check the sentence, and speak it. Drafting works offline on this iPhone.")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 8, trailing: 4))
                }
                Section {
                    ForEach(visits.visits) { visit in
                        NavigationLink(value: visit.id) {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(visit.title).font(.headline).foregroundStyle(Theme.ink)
                                    Text(visit.summary).font(.subheadline).foregroundStyle(.secondary)
                                }
                            } icon: {
                                Inset(symbol: symbol(for: visit))
                            }
                            .labelStyle(InsetLabelStyle())
                            .padding(.vertical, 6)
                        }
                        .listRowBackground(Theme.panel)
                        .swipeActions {
                            Button(visit.id == VisitStore.sampleID ? "Reset" : "Delete", role: .destructive) {
                                visits.delete(id: visit.id)
                            }
                        }
                    }
                } header: {
                    Text("Your visits")
                }
                Section {
                    Button {
                        importing = true
                    } label: {
                        actionLabel("Prepare from a clinic PDF", symbol: "doc.badge.plus")
                    }
                    .listRowBackground(Theme.panel)
                    Button {
                        enteringCode = true
                    } label: {
                        actionLabel("Open a board from a code", symbol: "number")
                    }
                    .listRowBackground(Theme.panel)
                    if let importError {
                        Text(importError).font(.callout).foregroundStyle(.red)
                            .listRowBackground(Theme.panel)
                    }
                } footer: {
                    Text("Gemini reads the handout in the cloud, before the visit. What you say in the room stays on this iPhone.")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(Theme.ground)
            .navigationTitle("SayAhead")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape") { showSettings = true }
                }
            }
            .navigationDestination(for: String.self) { id in
                if let visit = visits.visit(id: id) {
                    RoomView(visit: visit)
                } else {
                    ContentUnavailableView("This visit was deleted", systemImage: "trash")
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
            .sheet(isPresented: $showSettings) { SettingsView() }
        }
    }

    private func actionLabel(_ title: String, symbol: String) -> some View {
        Label {
            Text(title).font(.headline).foregroundStyle(Theme.ink)
        } icon: {
            Inset(symbol: symbol)
        }
        .labelStyle(InsetLabelStyle())
        .frame(minHeight: 44)
    }

    private func symbol(for visit: Visit) -> String {
        switch visit.origin {
        case .sample: "signpost.right"
        case .pdf: "doc.text"
        case .code: "number"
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
