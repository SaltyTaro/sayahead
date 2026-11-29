import SwiftUI
import SayAheadCore

/// The in-room screen. The yellow band keeps Stop and Wait one tap away, with no model. Everything
/// the model drafts is checked by the meaning guard, and the tiles-only sentence is always offered.
struct RoomView: View {
    let visit: Visit

    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var visits: VisitStore
    @EnvironmentObject private var log: VisitLog
    @StateObject private var room: RoomModel
    @ObservedObject private var speaker = Speaker.shared
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var typingFocused: Bool
    @State private var say: SayRequest?
    @State private var showLog = false
    @State private var showWhyNot = false
    @State private var showVoiceHelp = false
    @State private var handoutPage: HandoutPage?
    @State private var lastSaid = ""
    /// Counts everything spoken, to drive the haptic tap.
    @State private var spoken = 0

    private let resultsID = "results"
    /// Where the board starts scrolled; only the screenshot scenarios set it.
    private let initialAnchor: UnitPoint?

    init(visit: Visit, room: RoomModel? = nil, initialAnchor: UnitPoint? = nil) {
        self.visit = visit
        self.initialAnchor = initialAnchor
        _room = StateObject(wrappedValue: room ?? RoomModel())
    }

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
                ContentUnavailableView("The board didn’t load", systemImage: "exclamationmark.triangle",
                                       description: Text(app.loadError ?? "Loading…"))
            }
        }
        .background(Theme.ground)
        .navigationTitle(visit.title)
        .navigationBarTitleDisplayMode(.inline)
        // The bar joins the sign band: solid yellow with black type in both appearances.
        .toolbarBackground(Theme.sign, for: .navigationBar)
        .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
        .toolbar { toolbar }
        .sheet(item: $say) { request in
            SaySheet(text: request.text, source: request.source) { text, edited, shown in
                log.add(text, how: request.source == nil ? .tiles : .draft, source: request.source,
                        edited: edited, shown: shown, visit: visit.id)
                lastSaid = text
                spoken += 1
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
            Text(Speaker.voiceHelp)
        }
    }

    // MARK: Layout

    private func content(resources: SharedResources, composer: Composer) -> some View {
        VStack(spacing: 0) {
            SignBand(
                stop: { immediate("stop", resources: resources) },
                wait: { immediate("wait", resources: resources) },
                type: { typingFocused = true }
            )
            if pinsHeader {
                strip
                composerPanel(composer: composer)
            }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if !pinsHeader {
                            strip
                            composerPanel(composer: composer)
                        }
                        results.id(resultsID)
                        boardPane(resources: resources)
                    }
                }
                .scrollDismissesKeyboard(.interactively)
                .defaultScrollAnchor(initialAnchor)
                .onChange(of: room.composing) { _, composing in
                    guard !composing, let outcome = room.outcome else { return }
                    if reduceMotion {
                        proxy.scrollTo(resultsID, anchor: .top)
                    } else {
                        withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo(resultsID, anchor: .top) }
                    }
                    AccessibilityNotification.Announcement(announcement(for: outcome)).post()
                }
            }
        }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: stripSign)
        // A tap you can feel: something was spoken, and drafts are ready. In a noisy room the
        // person may not hear the speaker.
        .sensoryFeedback(.impact(weight: .medium), trigger: spoken)
        .sensoryFeedback(trigger: room.composing) { wasComposing, isComposing in
            wasComposing && !isComposing && room.outcome != nil ? .success : nil
        }
    }

    /// The strip and composer stay pinned under the band only when there is room: not in landscape
    /// and not at accessibility text sizes, where they scroll with the board instead. The band
    /// itself is always pinned, so Stop and Wait stay one tap away.
    private var pinsHeader: Bool {
        !dynamicTypeSize.isAccessibilitySize && verticalSizeClass != .compact
    }

    @ViewBuilder
    private var strip: some View {
        if let sign = stripSign {
            // The strip re-signs like the web band: the old sign fades, the new one rises 8 pt.
            InfoStrip(sign: sign, clearHeard: room.heard.isEmpty ? nil : clearHeard)
                .id(sign)
                .transition(reduceMotion
                            ? .opacity
                            : .asymmetric(insertion: .opacity.combined(with: .offset(y: 8)), removal: .opacity))
        }
    }

    private func announcement(for outcome: ComposeOutcome) -> String {
        let place = outcome.source == .onDevice ? "on this iPhone" : "in the cloud"
        switch (outcome.source, outcome.passingDrafts.count) {
        case (.error, _): return "AI isn’t available right now. Your tiles-only sentence is ready."
        case (_, 0): return "No draft kept everything you chose. Your tiles-only sentence is ready."
        case (_, 1): return "1 draft ready, made \(place)."
        case (_, let n): return "\(n) drafts ready, made \(place)."
        }
    }

    /// What the black strip says now: drafting beats what staff said, which beats what you said.
    private var stripSign: InfoStrip.Sign? {
        if room.composing { return .drafting(onDevice: RecapMaker.available) }
        if !room.heard.isEmpty { return .heard(room.heard) }
        if !lastSaid.isEmpty { return .said(lastSaid) }
        return nil
    }

    private func clearHeard() {
        room.heard = ""
    }

    private func immediate(_ id: String, resources: SharedResources) {
        guard let tile = resources.tiles.immediate.first(where: { $0.id == id }) else { return }
        speaker.speak(tile.say)
        log.add(tile.say, how: .immediate, visit: visit.id)
        lastSaid = tile.say
        spoken += 1
    }

    // MARK: Composer

    private func composerPanel(composer: Composer) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            if room.chosen.isEmpty {
                Label {
                    Text("Tap tiles below. They line up here.")
                        .font(.body)
                        .foregroundStyle(Theme.muted)
                } icon: {
                    Inset(symbol: "arrow.down", size: .small)
                }
                .labelStyle(InsetLabelStyle())
                .frame(minHeight: Theme.tap, alignment: .leading)
            } else {
                FlowLayout(spacing: 8) {
                    ForEach(room.chosen, id: \.self) { item in
                        MessageChip(item: item) { room.remove(item) }
                    }
                }
            }
            TextField("Your own words", text: $room.typed,
                      prompt: Text("Your own words").foregroundStyle(Theme.muted), axis: .vertical)
                .lineLimit(1...3)
                .font(.body)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .frame(minHeight: Theme.tap)
                .background(Theme.ground, in: .rect(cornerRadius: Theme.radius))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.radius)
                        .strokeBorder(typingFocused ? Theme.ink : Theme.lineStrong, lineWidth: typingFocused ? 2 : 1.5)
                }
                .focused($typingFocused)
                .submitLabel(.done)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) {
                    speakAsIsButton(fill: false)
                    draftButton(composer: composer)
                    clearButton
                }
                VStack(alignment: .leading, spacing: 10) {
                    draftButton(composer: composer)
                    HStack(spacing: 10) {
                        speakAsIsButton(fill: true)
                        clearButton
                    }
                }
            }
        }
        .padding()
        .background(Theme.panel)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Theme.ink).frame(height: Theme.rule)
        }
    }

    /// In the one-row layout it keeps its natural width, never squeezed, so the primary Draft gets
    /// the rest; when the composer stacks the buttons, it fills its row beside Clear.
    @ViewBuilder
    private func speakAsIsButton(fill: Bool) -> some View {
        let button = Button {
            let text = room.template
            speaker.speak(text)
            log.add(text, how: room.chosen.isEmpty ? .typed : .tiles, visit: visit.id)
            lastSaid = text
            spoken += 1
            room.clear()
        } label: {
            Label("Speak as is", systemImage: "speaker.wave.2.fill")
                .lineLimit(1)
        }
        .buttonStyle(SignButtonStyle(kind: .outline, fullWidth: fill))
        .disabled(!room.hasMessage)
        .accessibilityHint("Speaks your tiles and words without AI")
        if fill {
            button
        } else {
            button.fixedSize(horizontal: true, vertical: false)
        }
    }

    private func draftButton(composer: Composer) -> some View {
        Button {
            typingFocused = false
            Task { await room.draft(using: composer, visitTitle: board.title) }
        } label: {
            Label(room.composing ? "Drafting…" : "Draft", systemImage: "text.bubble.fill")
        }
        .buttonStyle(.signPrimary)
        .disabled(!room.hasMessage || room.composing)
    }

    private var clearButton: some View {
        Button("Clear message", systemImage: "trash") { room.clear() }
            .labelStyle(.iconOnly)
            .buttonStyle(SignButtonStyle(kind: .outline, fullWidth: false))
            .disabled(!room.hasMessage && room.heard.isEmpty)
    }

    // MARK: Drafts

    @ViewBuilder
    private var results: some View {
        if room.composing {
            HStack(spacing: 12) {
                ProgressView()
                Text("Drafting…").font(.body).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, minHeight: Theme.tap, alignment: .leading)
            .padding([.horizontal, .top])
        } else if let outcome = room.outcome {
            VStack(alignment: .leading, spacing: 10) {
                DeparturesReadout(outcome: outcome)
                ForEach(Array(outcome.passingDrafts.enumerated()), id: \.element.id) { index, draft in
                    DraftCard(number: "\(index + 1)", text: draft.text) {
                        say = SayRequest(text: draft.text, source: outcome.source.rawValue)
                    }
                }
                if outcome.passingDrafts.isEmpty {
                    Text(outcome.error == nil
                         ? "No draft kept everything you chose, so none is offered. Your tiles-only sentence is below."
                         : "AI isn’t available right now. Your tiles-only sentence below still works.")
                        .font(.callout)
                        .foregroundStyle(Theme.muted)
                }
                DraftCard(number: "—", text: outcome.template, tag: "Tiles only, no AI", prominent: false) {
                    say = SayRequest(text: outcome.template, source: nil)
                }
                if !outcome.failingDrafts.isEmpty {
                    hiddenDrafts(outcome.failingDrafts)
                }
            }
            .padding([.horizontal, .top])
        }
    }

    private func hiddenDrafts(_ drafts: [DraftResult]) -> some View {
        DisclosureGroup(isExpanded: $showWhyNot) {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(drafts.enumerated()), id: \.offset) { _, draft in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(draft.text).strikethrough().foregroundStyle(Theme.muted)
                        Text(HiddenReason.sentence(draft.failures)).font(.callout)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.top, 8)
        } label: {
            Label {
                Text(drafts.count == 1 ? "1 draft hidden by the meaning check" : "\(drafts.count) drafts hidden by the meaning check")
                    .font(.callout.bold())
                    .foregroundStyle(Theme.ink)
            } icon: {
                Inset(symbol: "eye.slash", size: .small)
            }
            .labelStyle(InsetLabelStyle())
        }
        .tint(Theme.ink)
        .padding(12)
        .background(Theme.panel, in: .rect(cornerRadius: Theme.radius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.radius).strokeBorder(Theme.line, lineWidth: 1)
        }
    }

    // MARK: Board

    private func boardPane(resources: SharedResources) -> some View {
        VStack(alignment: .leading, spacing: 28) {
            if !board.youMayHear.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    BoardSectionTitle(title: "You may hear", symbol: "ear")
                    FlowLayout(spacing: 8) {
                        ForEach(board.youMayHear, id: \.self) { heard in
                            PhraseTile(phrase: heard.phrase, selected: room.heard == heard.phrase) {
                                room.heard = room.heard == heard.phrase ? "" : heard.phrase
                            }
                        }
                    }
                }
            }
            tileSection("Answers", symbol: "checkmark.circle", items: resources.tiles.responses.map { .core($0) })
            tileSection("Feelings and needs", symbol: "heart", items: resources.tiles.feelings.map { .core($0) })
            tileSection("Questions", symbol: "questionmark.bubble", items: resources.tiles.questions.map { .core($0) })
            VStack(alignment: .leading, spacing: 12) {
                BoardSectionTitle(title: "This visit", symbol: "signpost.right")
                ForEach(board.topics) { topic in topicCard(topic) }
            }
        }
        .padding()
        .padding(.bottom, 24)
    }

    private func tileSection(_ title: String, symbol: String, items: [ChosenItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            BoardSectionTitle(title: title, symbol: symbol)
            FlowLayout(spacing: 8) {
                ForEach(items, id: \.self) { item in
                    TileButton(item: item, selected: room.chosen.contains(item)) { room.toggle(item) }
                }
            }
        }
    }

    private func topicCard(_ topic: VisitBoard.Topic) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // Side by side normally; stacked at accessibility sizes so the topic tile keeps its width.
            let head = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                : AnyLayout(HStackLayout(alignment: .center, spacing: 10))
            head {
                TileButton(item: .term(topic.label), selected: room.chosen.contains(.term(topic.label))) {
                    room.toggle(.term(topic.label))
                }
                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer(minLength: 0)
                }
                pageButton(topic)
            }
            if !topic.gloss.isEmpty {
                Text(topic.gloss).font(.callout).foregroundStyle(Theme.muted)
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
        .padding(14)
        .background(Theme.panel, in: .rect(cornerRadius: Theme.radius))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.radius).strokeBorder(Theme.line, lineWidth: 1)
        }
    }

    @ViewBuilder
    private func pageButton(_ topic: VisitBoard.Topic) -> some View {
        if let first = topic.pages.first {
            let pages = topic.pages.map(String.init).joined(separator: ", ")
            if let url = visits.handoutURL(for: visit.id) {
                Button {
                    handoutPage = HandoutPage(url: url, page: first)
                } label: {
                    Label("p. \(pages)", systemImage: "doc.text.fill")
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(Theme.inkGlyph)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .background(Theme.ink, in: .rect(cornerRadius: Theme.radius))
                }
                .buttonStyle(.pressable)
                .accessibilityLabel("Open the handout at page \(first)")
                .accessibilityInputLabels(["p. \(pages)", "Page \(first)", "Handout"])
            } else {
                Text("p. \(pages)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu("More", systemImage: "ellipsis") {
                Button("What I said", systemImage: "list.bullet.rectangle") { showLog = true }
                Menu("Voice: \(speaker.currentVoiceName)", systemImage: "waveform") {
                    Picker("Voice", selection: $speaker.voiceChoice) {
                        Text("Most natural on this iPhone").tag("")
                        ForEach(speaker.voices, id: \.identifier) { voice in
                            Text("\(voice.name) · \(Speaker.qualityLabel(voice))").tag(voice.identifier)
                        }
                    }
                    if let name = speaker.personalVoiceName {
                        Toggle(isOn: $speaker.usePersonalVoice) {
                            Label("Use \(name)", systemImage: "person.wave.2")
                        }
                    } else {
                        Button("Use my Personal Voice", systemImage: "person.wave.2") {
                            speaker.requestPersonalVoice()
                        }
                    }
                    Button("Get a more natural voice", systemImage: "arrow.down.circle") { showVoiceHelp = true }
                }
            }
            .tint(Theme.onSign)
        }
    }
}
