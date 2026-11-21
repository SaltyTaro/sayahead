import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            RoomPlaceholderView()
                .tabItem { Label("Room", systemImage: "bubble.left.and.text.bubble.right") }
            DiagnosticsView()
                .tabItem { Label("Diagnostics", systemImage: "stethoscope") }
        }
    }
}

/// The in-room communication screen lands in milestone M1 (docs/PLAN.md).
struct RoomPlaceholderView: View {
    @EnvironmentObject private var app: AppModel

    var body: some View {
        VStack(spacing: 12) {
            Text("SayAhead").font(.largeTitle.bold())
            if let board = app.resources?.sampleBoard {
                Text("Sample board: \(board.title)").foregroundStyle(.secondary)
                Text("\(board.topics.count) topics · \(app.resources?.tiles.all.count ?? 0) core tiles")
                    .font(.footnote).foregroundStyle(.secondary)
            } else {
                Text(app.loadError ?? "Loading…").foregroundStyle(.red)
            }
            Text("The room screen arrives in the next build. Use Diagnostics to run the guardrail probe.")
                .multilineTextAlignment(.center).padding()
        }
        .padding()
    }
}
