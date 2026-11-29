import SwiftUI

struct ContentView: View {
    var body: some View {
        #if DEBUG
        if let scenario = ScreenshotScenario.current {
            ScreenshotRoot(scenario: scenario)
        } else {
            HomeView()
        }
        #else
        HomeView()
        #endif
    }
}
