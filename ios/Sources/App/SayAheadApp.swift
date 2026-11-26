import SwiftUI

@main
struct SayAheadApp: App {
    @StateObject private var app: AppModel
    @StateObject private var log = VisitLog()

    init() {
        FirebaseSetup.configureIfPossible()
        _app = StateObject(wrappedValue: AppModel())
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(app)
                .environmentObject(app.visits)
                .environmentObject(log)
        }
    }
}
