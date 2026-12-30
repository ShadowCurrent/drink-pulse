import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 0055: the lightweight stage adds the time zone of a drink. Apple does not promise that a
/// property default fills the rows that already exist, so these tests pin it on real files.
@MainActor
struct MigrationV5ToV6Tests {

    private static let berlin = "Europe/Berlin"
    private static let build = StoreOpenCoordinatorEndToEndTests.buildA

    enum LegacySeed: String, CaseIterable, Sendable {
        case v1, v2, v3, v4

        @MainActor func write(to url: URL) throws {
            switch self {
            case .v1: _ = try MigrationFixtures.seedV1Store(at: url)
            case .v2: _ = try MigrationFixtures.seedV2Store(at: url)
            case .v3: _ = try MigrationFixtures.seedV3Store(at: url)
            case .v4: _ = try MigrationFixtures.seedV4Store(at: url)
            }
        }
    }

    // MARK: - Drinks from before the stage

    @Test func v5Store_getsBerlinOnEveryDrink_andKeepsEverythingElse() throws {
        try withStoreURL { url in
            let seeded = try MigrationFixtures.seedV5Store(at: url)
            try open(url) { context in
                #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 2)
                #expect(try context.fetchCount(FetchDescriptor<DrinkTemplate>()) == 1)
                #expect(try context.fetchCount(FetchDescriptor<UserProfile>()) == 1)

                let profile = try #require(try context.fetch(FetchDescriptor<UserProfile>()).first)
                #expect(profile.id == "singleton")
                #expect(StoredProfileValues(profile) == seeded.profile)
                #expect(profile.modifiedDate == seeded.profileModifiedDate)

                let template = try #require(try context.fetch(FetchDescriptor<DrinkTemplate>()).first)
                #expect(template.uuid == seeded.templateUUID)
                #expect(template.modifiedDate == seeded.templateModifiedDate)
                #expect(StoredTemplateValues(template) == seeded.template)

                let events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
                for (expected, healthKitUUID, templateUUID) in [
                    (seeded.linked, Optional(seeded.linkedHealthKitUUID), Optional(seeded.templateUUID)),
                    (seeded.plain, nil, nil),
                ] {
                    let live = try #require(events.first { $0.uuid == expected.uuid })
                    #expect(live.timeZoneIdentifier == Self.berlin)
                    #expect(live.consumptionDate == expected.consumptionDate)
                    #expect(live.creationDate == expected.creationDate)
                    #expect(live.modifiedDate == expected.modifiedDate)
                    #expect(live.healthKitUUID == healthKitUUID)
                    #expect(live.template?.uuid == templateUUID)
                    #expect(EventValues(live) == expected.values)
                }
            }
        }
    }

    @Test(arguments: LegacySeed.allCases)
    func olderStore_getsBerlinOnEveryDrink(seed: LegacySeed) throws {
        try withStoreURL { url in
            try seed.write(to: url)
            try open(url) { context in
                let zones = try Self.zones(context)
                #expect(zones == [Self.berlin, Self.berlin])
            }
        }
    }

    // MARK: - Drinks from after the stage

    /// Proves something only where the phone's zone is not Berlin; `explicitZoneAndNil_surviveAReopen`
    /// proves in every zone that `init` replaces the default.
    @Test func newDrink_getsThePhonesZone_notTheDefault() throws {
        try withStoreURL { url in
            _ = try MigrationFixtures.seedV5Store(at: url)
            var uuid: UUID?
            try open(url) { context in
                let drink = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
                uuid = drink.uuid
                context.insert(drink)
                try context.save()
            }
            try open(url) { context in
                let events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
                #expect(events.count == 3)
                let drink = try #require(events.first { $0.uuid == uuid })
                #expect(drink.timeZoneIdentifier == Calendar.current.timeZone.identifier)
            }
        }
    }

    @Test func explicitZoneAndNil_surviveAReopen() throws {
        try withStoreURL { url in
            _ = try MigrationFixtures.seedV5Store(at: url)
            try open(url) { context in
                for (icon, zone) in [("tokyo", "Asia/Tokyo"), ("none", nil)] {
                    context.insert(ConsumptionEvent(
                        volumeMl: 500, abv: 0.05, category: .beer, icon: icon, timeZoneIdentifier: zone
                    ))
                }
                try context.save()
            }
            try open(url) { context in
                let events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
                #expect(events.count == 4)
                let tokyo = try #require(events.first { $0.icon == "tokyo" })
                let none = try #require(events.first { $0.icon == "none" })
                #expect(tokyo.timeZoneIdentifier == "Asia/Tokyo")
                #expect(none.timeZoneIdentifier == nil)
                #expect(events.filter { $0.timeZoneIdentifier == Self.berlin }.count >= 2)
            }
        }
    }

    // MARK: - A recovered copy

    /// The reader migrates a scratch copy. Its removal fails here, so the migrated file can be checked.
    @Test func v5Copy_isReadWithBerlin() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy", seed: .v5)
            var ops = StoreFileOps.live
            ops.remove = { _ in throw CocoaError(.fileWriteNoPermission) }
            #expect(try fixture.read(storeURL, ops: ops).events.map(\.timeZoneIdentifier) == [Self.berlin, Self.berlin])

            let scratch = try #require(try fixture.names(in: fixture.scratchRoot).first)
            let migrated = fixture.scratchRoot.appendingPathComponent(scratch, isDirectory: true)
                .appendingPathComponent(RecoveredCopyFixture.storeFileName)
            let current = try Self.currentDigest()
            try #require(QuiescentStoreReader.digest(at: migrated) == current)
            try open(migrated) { context in
                let zones = try Self.zones(context)
                #expect(zones == [Self.berlin, Self.berlin])
            }
        }
    }

    // MARK: - A killed process (ADR 0021)

    @Test func killedBeforeTheStep_migratesOnTheNextLaunch() throws {
        try E2EStore.with { store in
            _ = try MigrationFixtures.seedV5Store(at: store.storeURL)
            store.aroundOpen = { open in
                try KilledProcessImage.capture(directory: store.directory)
                return try open()
            }
            _ = store.launch(plan: MigrationPlan.self, build: Self.build)
            let image = E2EStore(
                directory: store.directory.appendingPathComponent(KilledProcessImage.folderName, isDirectory: true)
            )
            let journal = try #require(image.loadState()?.journal)
            try #require(journal.phase == .opening)
            try #require(QuiescentStoreReader.digest(at: image.storeURL) == journal.fromDigest)

            try expectNextLaunchOpensBothDrinksInBerlin(image)
        }
    }

    @Test func killedAfterTheStep_opensAsItIs() throws {
        try E2EStore.with { store in
            _ = try MigrationFixtures.seedV5Store(at: store.storeURL)
            var stateWhileOpening: StoreState?
            store.aroundOpen = { open in
                stateWhileOpening = store.loadState()
                return try open()
            }
            _ = store.launch(plan: MigrationPlan.self, build: Self.build)
            store.aroundOpen = { try $0() }
            let state = try #require(stateWhileOpening)
            try #require(state.journal?.phase == .opening)
            try store.saveState(state)
            let current = try Self.currentDigest()
            try #require(QuiescentStoreReader.digest(at: store.storeURL) == current)

            try expectNextLaunchOpensBothDrinksInBerlin(store)
        }
    }

    /// An evidence folder would show that the store was moved away and the backup restored.
    private func expectNextLaunchOpensBothDrinksInBerlin(_ store: E2EStore) throws {
        var zones: [String?] = []
        store.onOpened = { zones = try Self.zones($0.mainContext) }
        let result = store.launch(plan: MigrationPlan.self, build: Self.build)
        #expect(result.error == nil)
        #expect(result.eventCount == 2)
        #expect(zones == [Self.berlin, Self.berlin])
        #expect(store.folders(in: store.recoveryRoot).isEmpty, "the backup was restored")
        let state = try #require(store.loadState())
        #expect(state.journal == nil)
        #expect(state.failure == nil)
        #expect(state.schemaMarker?.appSchema == "SchemaV7")
    }

    // MARK: - Helpers

    private static func zones(_ context: ModelContext) throws -> [String?] {
        try context.fetch(FetchDescriptor<ConsumptionEvent>()).map(\.timeZoneIdentifier)
    }

    private static func currentDigest() throws -> String {
        try #require(CurrentSchemaDigest.read(schema: MigrationFixtures.liveSchema()))
    }

    private func withStoreURL(_ body: (URL) throws -> Void) throws {
        let url = MigrationFixtures.makeTempStoreURL()
        defer { MigrationFixtures.removeStoreFiles(at: url) }
        try body(url)
    }

    /// One launch: the container is released before the next one opens the same file.
    private func open(_ url: URL, _ body: (ModelContext) throws -> Void) throws {
        try autoreleasepool {
            let container = try StoreBootstrap.openContainer(
                schema: MigrationFixtures.liveSchema(), configuration: MigrationFixtures.liveConfiguration(at: url)
            )
            try withExtendedLifetime(container) { try body(container.mainContext) }
        }
    }
}
