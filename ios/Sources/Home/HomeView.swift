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
                // The sign is the way in: like the web's yellow "Try the sample visit", tapping it
                // opens the sample visit. The mark is the app icon's, on the 16-pt gutter.
                Button {
                    path = [VisitStore.sampleID]
                } label: {
                    HStack(alignment: .top, spacing: 14) {
                        SayAheadMark()
                            .frame(width: 50)
                            .padding(.top, 4)
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Say your own thing when the visit goes off script.")
                                .font(.title2.bold())
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Tap a few tiles, check the sentence, and speak it. Drafting works offline on this iPhone.")
                                .font(.callout)
                            HStack(spacing: 6) {
                                Text("Try the sample visit")
                                Image(systemName: "arrow.right").accessibilityHidden(true)
                            }
                            .font(.headline)
                            .padding(.top, 6)
                        }
                    }
                    .foregroundStyle(Theme.onSign)
                    .padding(.horizontal)
                    .padding(.vertical, 18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.pressable)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Theme.onSign).frame(height: Theme.rule)
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Theme.sign)
                .listRowSeparator(.hidden)
                .accessibilityLabel("Try the sample visit")
                .accessibilityHint("Say your own thing when the visit goes off script.")
                Section {
                    ForEach(visits.visits) { visit in
                        NavigationLink(value: visit.id) {
                            Label {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(visit.title).font(.headline).foregroundStyle(Theme.ink)
                                    Text(visit.summary).font(.subheadline).foregroundStyle(Theme.muted)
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
                    Text("Your visits").font(.subheadline.bold()).foregroundStyle(Theme.ink)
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
                    // A row on Ground rather than a section footer, which draws its own background.
                    Text("Gemini reads the handout in the cloud, before the visit. What you say in the room stays on this iPhone.")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                        .listRowBackground(Theme.ground)
                        .listRowSeparator(.hidden)
                }
            }
            // Square, ruled rows: the sign system has no rounded cards.
            .listStyle(.plain)
            .listRowSeparatorTint(Theme.line)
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
