import Foundation
import SayAheadCore

/// App-wide state: the shared contract, the guard, the composer and the saved visits.
@MainActor
final class AppModel: ObservableObject {
    let resources: SharedResources?
    let loadError: String?
    let composer: Composer?
    let visits: VisitStore

    init() {
        var loaded: SharedResources?
        var failure: String?
        var composer: Composer?
        do {
            let resources = try SharedResources.load()
            loaded = resources
            composer = Composer(resources: resources,
                                meaningGuard: MeaningGuard(config: resources.guardConfig, tiles: resources.tiles))
        } catch {
            failure = String(describing: error)
        }
        self.resources = loaded
        self.loadError = failure
        self.composer = composer
        self.visits = VisitStore(sampleBoard: loaded?.sampleBoard)
    }
}
