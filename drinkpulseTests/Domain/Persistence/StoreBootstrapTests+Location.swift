import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// Pins where the production store lives. An App Group entitlement alone is enough for SwiftData to
/// move a store with the default `groupContainer: .automatic` into the group container, and the
/// history in Application Support would then look lost.
extension StoreBootstrapTests {

    @Test func productionStore_isInApplicationSupport() {
        let configuration = StoreBootstrap.productionConfiguration(schema: MigrationFixtures.liveSchema())
        #expect(configuration.url.standardizedFileURL
            == URL.applicationSupportDirectory.appending(path: "default.store").standardizedFileURL)
    }

    @Test func productionStore_usesNoAppGroup() {
        let configuration = StoreBootstrap.productionConfiguration(schema: MigrationFixtures.liveSchema())
        #expect(configuration.groupAppContainerIdentifier == nil)
    }
}
