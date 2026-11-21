import Foundation
import FirebaseCore
import FirebaseAppCheck

enum FirebaseSetup {
    /// True once `FirebaseApp.configure()` has run. CI bundles GoogleService-Info.plist only when
    /// the repo secret is set, so the app must still launch, and still run on-device, without it.
    private(set) static var isConfigured = false

    static func configureIfPossible() {
        guard !isConfigured else { return }
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
            return
        }
        // Must be installed before FirebaseApp.configure(). The debug provider is the only App
        // Check provider a free (Personal Team) Apple ID can use, because App Attest needs the
        // paid program. Debug tokens are accepted for hackathon submissions.
        AppCheck.setAppCheckProviderFactory(AppCheckDebugProviderFactory())
        FirebaseApp.configure()
        isConfigured = true
    }

    /// The token to register under App Check > Manage debug tokens. It lives in UserDefaults
    /// (key GACAppCheckDebugToken), so it changes whenever the app is reinstalled.
    static func debugToken() -> String? {
        guard isConfigured, let app = FirebaseApp.app(),
              let provider = AppCheckDebugProvider(app: app) else { return nil }
        return provider.localDebugToken()
    }
}
