import SwiftUI

@main
struct SayAheadApp: App {
    @StateObject private var app = AppModel()

    init() {
        FirebaseSetup.configureIfPossible()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(app)
        }
    }
}
