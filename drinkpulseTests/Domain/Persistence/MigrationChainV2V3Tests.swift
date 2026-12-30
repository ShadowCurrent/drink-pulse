import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
struct MigrationChainV2V3Tests {

    private func open(_ url: URL) throws -> ModelContainer {
        let schema = MigrationFixtures.liveSchema()
        let config = ModelConfiguration(schema: schema, url: url)
        return try StoreBootstrap.openContainer(schema: schema, configuration: config)
    }

    private func event(withUUID uuid: UUID, in context: ModelContext) throws -> ConsumptionEvent {
        let events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        return try #require(events.first { $0.uuid == uuid })
    }

    /// Every stored property of every record equals what was seeded, except
    /// creationDate which the expectation already carries in its migrated form.
    private func expectMigrated(_ context: ModelContext, matches seeded: LegacyExpectation) throws {
        #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 2)
        #expect(try context.fetchCount(FetchDescriptor<DrinkTemplate>()) == 1)
        #expect(try context.fetchCount(FetchDescriptor<UserProfile>()) == 1)

        for expected in [seeded.linked, seeded.plain] {
            let live = try event(withUUID: expected.uuid, in: context)
            #expect(live.uuid == expected.uuid)
            #expect(live.consumptionDate == expected.consumptionDate)
            #expect(live.creationDate == expected.creationDate)
            #expect(live.modifiedDate == expected.modifiedDate)
            #expect(live.healthKitUUID == nil)
            #expect(EventValues(live) == expected.values)
        }
        let linkedLive = try event(withUUID: seeded.linked.uuid, in: context)
        let plainLive = try event(withUUID: seeded.plain.uuid, in: context)

        let template = try #require(try context.fetch(FetchDescriptor<DrinkTemplate>()).first)
        #expect(template.uuid == seeded.templateUUID)
        #expect(template.modifiedDate == seeded.templateModifiedDate)
        #expect(StoredTemplateValues(template) == seeded.template)
        #expect(linkedLive.template?.uuid == seeded.templateUUID)
        #expect(plainLive.template == nil)
        #expect(template.events?.map(\.uuid) == [seeded.linked.uuid])

        let profile = try #require(try context.fetch(FetchDescriptor<UserProfile>()).first)
        #expect(profile.id == "singleton")
        #expect(profile.modifiedDate == seeded.profileModifiedDate)
        #expect(StoredProfileValues(profile) == seeded.profile)
    }

    @Test func v2Store_migratesToV4_preservingIdentityAndDerivingCreationDate() throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let seeded = try MigrationFixtures.seedV2Store(at: url)

        let container = try open(url)

        #expect(FileManager.default.fileExists(atPath: url.path)) // opened in place, no move-aside
        #expect(FileManager.default.fileExists(atPath: url.path))
        try expectMigrated(container.mainContext, matches: seeded)
        // V2 had no creationDate: v2ToV3 derives it from consumptionDate.
        #expect(seeded.linked.creationDate == seeded.linked.consumptionDate)
        #expect(seeded.plain.creationDate == seeded.plain.consumptionDate)
    }

    @Test func v3Store_migratesToV4_keepingCreationDateDistinctFromConsumptionDate() throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        let seeded = try MigrationFixtures.seedV3Store(at: url)
        // Guard against a vacuous check: the seed must differ from the derived value.
        #expect(seeded.linked.creationDate != seeded.linked.consumptionDate)

        let container = try open(url)

        #expect(FileManager.default.fileExists(atPath: url.path)) // opened in place, no move-aside
        #expect(FileManager.default.fileExists(atPath: url.path))
        try expectMigrated(container.mainContext, matches: seeded)
    }

    @Test func v2AndV3Profiles_keepSingletonIdAndEveryField() throws {
        let v2URL = MigrationFixtures.makeTempStoreURL()
        let v3URL = MigrationFixtures.makeTempStoreURL()
        defer {
            MigrationFixtures.removeStoreFiles(at: v2URL)
            MigrationFixtures.removeStoreFiles(at: v3URL)
        }
        let v2 = try MigrationFixtures.seedV2Store(at: v2URL)
        let v3 = try MigrationFixtures.seedV3Store(at: v3URL)

        for (url, seeded) in [(v2URL, v2), (v3URL, v3)] {
            let container = try open(url)
            #expect(FileManager.default.fileExists(atPath: url.path)) // opened in place, no move-aside
            let profiles = try container.mainContext.fetch(FetchDescriptor<UserProfile>())
            let profile = try #require(profiles.first)
            #expect(profiles.count == 1)
            #expect(profile.id == "singleton")
            #expect(StoredProfileValues(profile) == seeded.profile)
            #expect(profile.modifiedDate == seeded.profileModifiedDate)
        }
    }

    // R-01 seam-level evidence, Phase 14 (D-14). A real process kill during a migration cannot
    // be reproduced on demand, so this simulates the state an interrupted write can leave behind
    // (an overwritten header) and proves the open reports it as a typed error and leaves the
    // damaged bytes where they are: no move-aside, no fresh store.
    @Test func corruptedStore_throwsCorruptFile_andLeavesOverwrittenBytesUnchanged() throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        _ = try MigrationFixtures.seedV3Store(at: url)

        let handle = try FileHandle(forWritingTo: url)
        try handle.write(contentsOf: Data(repeating: 0x5A, count: 100))
        try handle.close()
        let damaged = try Data(contentsOf: url)

        let schema = MigrationFixtures.liveSchema()
        let error = #expect(throws: StartupError.self) {
            try StoreBootstrap.makeTestContainer(
                schema: schema, configuration: ModelConfiguration(schema: schema, url: url),
                protectedData: FakeProtectedData(available: true)
            )
        }
        #expect(error?.variant == .corruptFile)
        #expect(try Data(contentsOf: url) == damaged)
    }
}
