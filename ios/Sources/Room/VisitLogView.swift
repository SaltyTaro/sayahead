import SwiftUI

/// What I said in this visit (on this iPhone only), and a recap made only on this iPhone.
struct VisitLogView: View {
    let visitID: String

    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var log: VisitLog
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var recap: RecapDraft?
    @State private var recapMillis = 0
    @State private var working = false
    @State private var message: String?

    private var entries: [VisitLog.Entry] { log.entries(for: visitID) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if entries.isEmpty {
                        ContentUnavailableView("Nothing yet", systemImage: "text.bubble",
                                               description: Text("What you say in this visit appears here, on this iPhone only."))
                            .listRowBackground(Theme.panel)
                    }
                    // Time beside the words normally; above them at accessibility sizes.
                    let row = dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                        : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
                    ForEach(entries.reversed()) { entry in
                        row {
                            // The time column reads like a departures board.
                            Text(entry.date.formatted(date: .omitted, time: .shortened))
                                .font(.subheadline.bold().monospacedDigit())
                                .foregroundStyle(Theme.sign)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Theme.frame, in: .rect(cornerRadius: Theme.radius))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.text).font(.body).foregroundStyle(Theme.ink)
                                Text(entry.detail).font(.footnote).foregroundStyle(Theme.muted)
                            }
                        }
                        .padding(.vertical, 4)
                        .listRowBackground(Theme.panel)
                        .accessibilityElement(children: .combine)
                    }
                }
                Section {
                    Button {
                        Task { await makeRecap() }
                    } label: {
                        if working {
                            HStack {
                                ProgressView()
                                Text("Making the recap on this iPhone…")
                            }
                        } else {
                            Label("Make a recap", systemImage: "lock.iphone")
                        }
                    }
                    .disabled(entries.isEmpty || working)
                    .listRowBackground(Theme.panel)
                    if let message {
                        Text(message).font(.callout).foregroundStyle(Theme.muted)
                            .listRowBackground(Theme.panel)
                    }
                    if let recap {
                        Group {
                            Text("Made on this iPhone in \(Theme.seconds(recapMillis))")
                                .font(.footnote.monospacedDigit())
                                .foregroundStyle(Theme.muted)
                            RecapList(title: "You asked", items: recap.asked)
                            RecapList(title: "You said no or not yet to", items: recap.declined)
                            RecapList(title: "To follow up", items: recap.followUps)
                        }
                        .listRowBackground(Theme.panel)
                    }
                } header: {
                    Text("Recap, on this iPhone only")
                } footer: {
                    Text("Apple’s on-device model sorts what you said. It never uses the cloud: without the on-device model, the list above is your record.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ground)
            .navigationTitle("What I said")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
                ToolbarItem(placement: .destructiveAction) {
                    Button("Clear", role: .destructive) {
                        log.clear(visit: visitID)
                        recap = nil
                    }
                    .disabled(entries.isEmpty)
                }
            }
        }
    }

    private func makeRecap() async {
        guard let resources = app.resources else { return }
        guard RecapMaker.available else {
            message = "The recap needs Apple Intelligence on this iPhone, and it isn’t available. What you said is never sent to the cloud, so the list above is your record."
            return
        }
        working = true
        message = nil
        defer { working = false }
        do {
            let result = try await RecapMaker(instructions: resources.recapInstructions).make(entries: entries)
            recap = result.recap
            recapMillis = result.millis
        } catch {
            message = "The recap didn’t work this time. The list above is complete."
        }
    }
}

private struct RecapList: View {
    let title: String
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.headline)
            if items.isEmpty {
                Text("Nothing.").foregroundStyle(Theme.muted)
            } else {
                ForEach(items, id: \.self) { item in
                    Label(item, systemImage: "circle.fill")
                        .labelStyle(BulletLabelStyle())
                }
            }
        }
        .padding(.vertical, 2)
    }
}

private struct BulletLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            configuration.icon
                .font(.system(size: 6))
                .foregroundStyle(Theme.ink)
                .accessibilityHidden(true)
            configuration.title
        }
    }
}
