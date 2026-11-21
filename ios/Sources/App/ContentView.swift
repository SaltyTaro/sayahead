import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            RoomView()
                .tabItem { Label("Room", systemImage: "bubble.left.and.text.bubble.right") }
            DiagnosticsView()
                .tabItem { Label("Diagnostics", systemImage: "stethoscope") }
        }
    }
}
