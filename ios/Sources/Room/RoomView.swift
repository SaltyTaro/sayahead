import SwiftUI
import UIKit
import SayAheadCore

/// The in-room screen. Stop and Wait are always one tap away and use no model. Everything the
/// model drafts is checked by the meaning guard, and the tiles-only sentence is always offered.
struct RoomView: View {
    let visit: Visit

    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var visits: VisitStore
    @EnvironmentObject private var log: VisitLog
    @StateObject private var room = RoomModel()
    @ObservedObject private var speaker = Speaker.shared
    @FocusState private var typingFocused: Bool
    @State private var say: SayRequest?
    @State private var showLog = false
    @State private var showWhyNot = false
    @State private var handoutPage: HandoutPage?
    @State private var showVoiceHelp = false

    struct SayRequest: Identifiable {
        let id = UUID()
        let text: String
        let source: String?
    }

    struct HandoutPage: Identifiable {
        let id = UUID()
        let url: URL
        let page: Int
    }

    private var board: VisitBoard { visit.board }

    var body: some View {
        Group {
            if let resources = app.resources, let composer = app.composer {
                content(resources: resources, composer: composer)
            } else {
                Text(app.loadError ?? "Loading…").foregroundStyle(.red).padding()
            }
        }
        .navigationTitle(visit.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .sheet(item: $say) { request in
            SaySheet(text: request.text, source: request.source) { text, edited in
                log.add(text, how: request.source == nil ? .tiles : .draft, source: request.source,
                        edited: edited, visit: visit.id)
                room.clear()
            }
            .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showLog) { VisitLogView(visitID: visit.id) }
        .sheet(item: $handoutPage) { target in
            HandoutView(url: target.url, page: target.page, title: visit.pdfName ?? "Handout")
        }
        .alert("A more natural voice", isPresented: $showVoiceHelp) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(Self.voiceHelp)
        }
    }

    static let voiceHelp =
        "In Settings, search for “Voices”, open the Accessibility voices, and choose English. Download a "
        + "voice marked Premium or Enhanced, such as Ava, Zoe or Evan. SayAhead then uses the most natural voice on "
        + "this iPhone. Voices run on the iPhone, so they work offline.\n\n"
        + "To speak in your own voice, set up Personal Voice in Settings, then Accessibility."

    // MARK: Layout

    private func content(resources: SharedResources, composer: Composer) -> some View {
        VStack(spacing: 0) {
            immediateBar(resources: resources)
            messageArea(composer: composer)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    youMayHear
                    section("Answers", items: resources.tiles.responses.map { .core($0) })
                    section("Feelings and needs", items: resources.tiles.feelings.map { .core($0) })
                    section("Questions", items: resources.tiles.questions.map { .core($0) })
                    ForEach(board.topics) { topic in topicCard(topic) }
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    /// Stop and Wait speak at once with no model. They are never more than one tap away.
    private func immediateBar(resources: SharedResources) -> some View {
        HStack(spacing: 10) {
            ForEach(resources.tiles.immediate) { tile in
                Button {
                    speaker.speak(tile.say)
                    log.add(tile.say, how: .immediate, visit: visit.id)
                } label: {
                    Text(tile.label)
                        .font(.title3.weight(.heavy))
                        .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(.borderedProminent)
                .tint(tile.id == "stop" ? Color(red: 0.80, green: 0.18, blue: 0.16) : .orange)
                .accessibilityHint("Speaks \(tile.say) right away")
            }
            Button {
                typingFocused = true
            } label: {
                Image(systemName: "keyboard").font(.title3.weight(.bold)).frame(width: 52, height: 52)
            }
            .buttonStyle(.bordered)
            .accessibilityLabel("Type your own words")
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    private func messageArea(composer: Composer) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if !room.heard.isEmpty {
                HStack {
                    Label("Staff said: \u{201C}\(room.heard)\u{201D}", systemImage: "ear")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button { room.heard = "" } label: { Image(systemName: "xmark.circle.fill") }
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("Clear what staff said")
                }
            }
            if room.chosen.isEmpty {
                Text("Tap tiles below, or type.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                FlowLayout(spacing: 6) {
                    ForEach(room.chosen, id: \.self) { item in
                        MessageChip(item: item) { room.remove(item) }
                    }
                }
            }
            TextField("Your own words (optional)", text: $room.typed, axis: .vertical)
                .lineLimit(1...3)
                .textFieldStyle(.roundedBorder)
                .focused($typingFocused)
                .submitLabel(.done)
            HStack(spacing: 10) {
                Button {
                    let text = room.template
                    speaker.speak(text)
                    log.add(text, how: room.chosen.isEmpty ? .typed : .tiles, visit: visit.id)
                    room.clear()
                } label: {
                    Label("Speak as is", systemImage: "speaker.wave.2")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                .disabled(!room.hasMessage)
                .accessibilityHint("Speaks your tiles and words without AI")

                Button {
                    typingFocused = false
                    Task { await room.draft(using: composer, visitTitle: board.title) }
                } label: {
                    Label(room.composing ? "Drafting…" : "Draft", systemImage: "sparkles")
                        .font(.body.weight(.bold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!room.hasMessage || room.composing)

                Button { room.clear() } label: {
                    Image(systemName: "trash").frame(width: 44, height: 44)
                }
                .buttonStyle(.bordered)
                .disabled(!room.hasMessage && room.heard.isEmpty)
                .accessibilityLabel("Clear message")
            }
            draftsArea
        }
        .padding(.horizontal)
        .padding(.bottom, 10)
    }

    @ViewBuilder
    private var draftsArea: some View {
        if room.composing {
            HStack(spacing: 8) {
                ProgressView()
                Text("Drafting…").font(.footnote).foregroundStyle(.secondary)
            }
        } else if let outcome = room.outcome {
            VStack(alignment: .leading, spacing: 8) {
                SourceBadge(outcome: outcome)
                ForEach(outcome.passingDrafts) { draft in
                    draftRow(draft.text, source: outcome.source.rawValue, prominent: true)
                }
                if outcome.passingDrafts.isEmpty {
                    Text(outcome.error == nil
                         ? "No draft kept everything you chose. Your tiles are below."
                         : "AI isn't available right now. Your tiles are below.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                draftRow(outcome.template, source: nil, prominent: false, caption: "Tiles only, no AI")
                if !outcome.failingDrafts.isEmpty {
                    DisclosureGroup("Why some drafts were hidden (\(outcome.failingDrafts.count))",
                                    isExpanded: $showWhyNot) {
                        ForEach(Array(outcome.failingDrafts.enumerated()), id: \.offset) { _, draft in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(draft.text).font(.footnote).strikethrough()
                                Text(draft.failures.joined(separator: ", "))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .font(.footnote)
                }
            }
        }
    }

    private func draftRow(_ text: String, source: String?, prominent: Bool, caption: String? = nil) -> some View {
        Button {
            say = SayRequest(text: text, source: source)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                if let caption {
                    Text(caption).font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                }
                Text(text)
                    .font(prominent ? .title3.weight(.semibold) : .body)
                    .multilineTextAlignment(.leading)
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(prominent ? Color.accentColor.opacity(0.12) : Color(.secondarySystemBackground),
                        in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    // MARK: Board

    @ViewBuilder
    private var youMayHear: some View {
        if !board.youMayHear.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("You may hear").font(.headline)
                FlowLayout(spacing: 6) {
                    ForEach(board.youMayHear, id: \.self) { heard in
                        let selected = room.heard == heard.phrase
                        Button {
                            room.heard = selected ? "" : heard.phrase
                        } label: {
                            Label(heard.phrase, systemImage: "ear")
                                .font(.callout)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .foregroundStyle(selected ? Color.white : Color.primary)
                                .background(selected ? Color.gray : Color(.tertiarySystemFill), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
        }
    }

    private func section(_ title: String, items: [ChosenItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            FlowLayout(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    TileButton(item: item, selected: room.chosen.contains(item)) { room.toggle(item) }
                }
            }
        }
    }

    private func topicCard(_ topic: VisitBoard.Topic) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                TileButton(item: .term(topic.label), selected: room.chosen.contains(.term(topic.label))) {
                    room.toggle(.term(topic.label))
                }
                Spacer()
                if let first = topic.pages.first {
                    if let url = visits.handoutURL(for: visit.id) {
                        Button {
                            handoutPage = HandoutPage(url: url, page: first)
                        } label: {
                            Label("p. \(topic.pages.map(String.init).joined(separator: ", "))", systemImage: "doc.text")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                        .accessibilityLabel("Open the handout at page \(first)")
                    } else {
                        Text(topic.pages.map { "p. \($0)" }.joined(separator: ", "))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if !topic.gloss.isEmpty {
                Text(topic.gloss).font(.footnote).foregroundStyle(.secondary)
            }
            FlowLayout(spacing: 8) {
                ForEach(topic.words, id: \.self) { word in
                    let item = ChosenItem.term(word)
                    TileButton(item: item, selected: room.chosen.contains(item)) { room.toggle(item) }
                }
                ForEach(topic.questions, id: \.self) { question in
                    let item = ChosenItem.question(question)
                    TileButton(item: item, selected: room.chosen.contains(item)) { room.toggle(item) }
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button { showLog = true } label: { Label("What I said", systemImage: "list.bullet.rectangle") }
                Menu {
                    Picker("Voice", selection: Binding(
                        get: { speaker.voiceIdentifier ?? "" },
                        set: { speaker.choose(voice: $0.isEmpty ? nil : $0) }
                    )) {
                        Text("Most natural on this iPhone").tag("")
                        ForEach(speaker.voices, id: \.identifier) { voice in
                            Text("\(voice.name) · \(Speaker.qualityLabel(voice))").tag(voice.identifier)
                        }
                    }
                    if let name = speaker.personalVoiceName {
                        Toggle(isOn: $speaker.usePersonalVoice) { Label("Use \(name)", systemImage: "person.wave.2") }
                    } else {
                        Button { speaker.requestPersonalVoice() } label: {
                            Label("Use my Personal Voice", systemImage: "person.wave.2")
                        }
                    }
                    Button { showVoiceHelp = true } label: {
                        Label("Get a more natural voice", systemImage: "arrow.down.circle")
                    }
                } label: {
                    Label("Voice: \(speaker.currentVoiceName)", systemImage: "waveform")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
    }
}
