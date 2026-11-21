import Foundation
import SayAheadCore

/// App-wide state: the shared contract, the guard and the composer.
@MainActor
final class AppModel: ObservableObject {
    let resources: SharedResources?
    let loadError: String?
    let composer: Composer?

    init() {
        do {
            let resources = try SharedResources.load()
            self.resources = resources
            loadError = nil
            composer = Composer(resources: resources,
                                meaningGuard: MeaningGuard(config: resources.guardConfig,
                                                           tiles: resources.tiles))
        } catch {
            resources = nil
            loadError = String(describing: error)
            composer = nil
        }
    }
}
