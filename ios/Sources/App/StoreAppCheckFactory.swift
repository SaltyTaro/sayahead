import FirebaseCore
import FirebaseAppCheck

/// App Check for an App Store build: App Attest proves each cloud request comes from the genuine
/// app on a real iPhone. Development and sideloaded builds use the debug provider instead.
final class StoreAppCheckFactory: NSObject, AppCheckProviderFactory {
    func createProvider(with app: FirebaseApp) -> AppCheckProvider? {
        AppAttestProvider(app: app)
    }
}
