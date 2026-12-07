import Foundation
import SwiftData
@testable import drinkpulse

// Opens a fixture the way the app does, without the recovery branch: the recovering bootstrap
// helper would move the fixture's files aside, so it is never used here.
extension StoreFailureFixture {

    enum OpenOutcome {
        /// The container opened; `eventCount` is the `ConsumptionEvent` count in its main context.
        case opened(eventCount: Int)
        /// Opening (or the first fetch) threw this error.
        case threw(any Error)
    }

    /// Opens `fixture` with the production call: the unversioned live `Schema` plus
    /// `MigrationPlan`, exactly as `StoreBootstrap` opens the real store. Never moves files.
    static func open(_ fixture: Fixture) -> OpenOutcome {
        let schema = MigrationFixtures.liveSchema()
        let configuration = ModelConfiguration(schema: schema, url: fixture.storeURL)
        do {
            let container = try ModelContainer(
                for: schema, migrationPlan: MigrationPlan.self, configurations: [configuration]
            )
            let count = try container.mainContext.fetchCount(FetchDescriptor<ConsumptionEvent>())
            return .opened(eventCount: count)
        } catch {
            return .threw(error)
        }
    }
}
