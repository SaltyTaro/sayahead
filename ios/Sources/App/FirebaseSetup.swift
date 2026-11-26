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
        // A debug token registered under App Check > Manage debug tokens, injected at build time
        // from the APPCHECK_DEBUG_TOKEN repo secret. The debug provider reads the environment
        // when it starts, so this must happen before FirebaseApp.configure().
        if let token = Bundle.main.object(forInfoDictionaryKey: "SAAppCheckDebugToken") as? String,
           !token.isEmpty, !token.hasPrefix("$(") {
            setenv("AppCheckDebugToken", token, 1)
        }
        // The debug provider is the only App Check provider a free (Personal Team) Apple ID can
        // use, because App Attest needs the paid program. Debug tokens are accepted for
        // hackathon submissions.
        AppCheck.setAppCheckProviderFactory(AppCheckDebugProviderFactory())
        FirebaseApp.configure()
        isConfigured = true
    }

    /// True when the build carries the registered debug token from CI.
    static var usesInjectedDebugToken: Bool {
        ProcessInfo.processInfo.environment["AppCheckDebugToken"]?.isEmpty == false
    }

    /// The token in use. Without the injected one, it is a per-install token stored in
    /// UserDefaults that has to be registered by hand.
    static func debugToken() -> String? {
        guard isConfigured, let app = FirebaseApp.app(),
              let provider = AppCheckDebugProvider(app: app) else { return nil }
        return provider.currentDebugToken()
    }
}
