import Testing
import Foundation
import SwiftData
@testable import drinkpulse

/// Pins where the production store lives: always at an explicit URL. With `groupContainer: .automatic` the
/// entitlements would pick the place, and SwiftData would open an empty store there.
extension StoreBootstrapTests {

    private static let url = URL(filePath: "/store/Group/Store/default.store")

    @Test func productionStore_isAtTheGivenURL() {
        let configuration = StoreBootstrap.productionConfiguration(
            schema: MigrationFixtures.liveSchema(), url: Self.url
        )
        #expect(configuration.url == Self.url)
        #expect(configuration.groupAppContainerIdentifier == nil)
        #expect(configuration.allowsSave)
        #expect(!configuration.isStoredInMemoryOnly)
    }

    /// The configuration before the move to the App Group. An explicit URL must not turn CloudKit on or off.
    @Test func productionStore_keepsTheCloudKitDatabase() {
        let schema = MigrationFixtures.liveSchema()
        let before = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false, groupContainer: .none)
        let configuration = StoreBootstrap.productionConfiguration(schema: schema, url: Self.url)
        #expect(String(describing: configuration.cloudKitDatabase) == String(describing: before.cloudKitDatabase))
        #expect(configuration.cloudKitContainerIdentifier == before.cloudKitContainerIdentifier)
        #expect(configuration.cloudKitContainerIdentifier == nil)
        #expect(configuration.name == before.name)
    }

    // MARK: - The pipeline of the app

    @Test func productionPipeline_usesTheAppContainers() throws {
        let pipeline = StoreOpenPipeline.production(
            schema: MigrationFixtures.liveSchema(), protectedData: FakeProtectedData(available: false)
        )
        let appSupport = URL.applicationSupportDirectory
        #expect(pipeline.location?.storeURL == StoreLocation.production()?.storeURL)
        #expect(pipeline.oldStoreURL.standardizedFileURL
            == appSupport.appending(path: "default.store").standardizedFileURL)
        #expect(!pipeline.placement.isProtectedDataAvailable())
        #expect(pipeline.placement.rollbackGate === RollbackGate.shared)
        #expect(pipeline.placement.moveLockTimeout == .seconds(2))
        #expect(pipeline.placement.openLockTimeout == .seconds(5))

        for holdsExclusiveAccess in [true, false] {
            let environment = pipeline.makeEnvironment(Self.url, holdsExclusiveAccess)
            #expect(environment.storeURL == Self.url)
            #expect(environment.holdsExclusiveAccess == holdsExclusiveAccess)
            #expect(environment.backup.root == PreMigrationBackup.defaultRoot())
            #expect(environment.recoveryRoot == StoreBootstrap.defaultRecoveryRoot())
        }
    }
}
