import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 0057: the lightweight stage adds the drink list to the profile and price and notes to the
/// template, drops two template fields and makes `DrinkTemplate.events` optional. Apple does not say
/// what happens to the links and the existing rows, so these tests pin it on real files.
@MainActor
struct MigrationV6ToV7Tests {

    private static let build = StoreOpenCoordinatorEndToEndTests.buildA

    // MARK: - Records from before the stage

    @Test func v6Store_keepsEveryValue_andEveryLink() throws {
        try withStoreURL { url in
            let seeded = try MigrationFixtures.seedV6Store(at: url)
            try open(url) { try Self.expect(seeded, in: $0) }
        }
    }

    /// Every store on a device: the app opens its container with an unversioned schema, so the file
    /// carries 1.0.0 and not the 6.0.0 of the other seeds.
    @Test func v6Store_writtenTheProductionWay_keepsEveryValue_andEveryLink() throws {
        try E2EStore.with { store in
            let seeded = try MigrationFixtures.seedV6Store(at: store.storeURL, schema: Schema(SchemaV6.models))
            let target = QuiescentStoreReader.target(for: store.storeURL)
            try #require(try StoreMetadataReader.read(at: store.storeURL, target: target).identifiers == ["1.0.0"])

            let container = try StoreBootstrap.makeContainer(
                schema: MigrationFixtures.liveSchema(),
                configuration: MigrationFixtures.liveConfiguration(at: store.storeURL),
                backupRoot: store.backupRoot, recoveryRoot: store.recoveryRoot
            )
            try Self.expect(seeded, in: container.mainContext)
            #expect(try TemplateLinks.read(container.mainContext) == .v6Seed)
            try Self.expectNewProfileFieldsAtDefaults(container.mainContext)
            #expect(store.loadState()?.schemaMarker?.appSchema == "SchemaV7")
            #expect(store.folders(in: store.recoveryRoot).isEmpty, "the backup was restored")
        }
    }

    @Test func v6Store_startsWithNothingHidden_ownSection_andRecentShown() throws {
        try withStoreURL { url in
            _ = try MigrationFixtures.seedV6Store(at: url)
            try open(url, Self.expectNewProfileFieldsAtDefaults)
        }
    }

    @Test func v6Store_templateStartsWithoutPriceAndNotes() throws {
        try withStoreURL { url in
            _ = try MigrationFixtures.seedV6Store(at: url)
            try open(url, Self.expectTemplateWithoutPriceAndNotes)
        }
    }

    @Test func v6Store_manyLinks_allSurvive() throws {
        try withStoreURL { url in
            let seeded = try MigrationFixtures.seedV6StoreWithManyLinks(at: url)
            try #require(seeded.drinks.count == 40)
            try #require(seeded.templateDrinks.values.map(\.count).sorted() == [13, 13, 14])
            // The second launch reads what the first one left on disk.
            for _ in 1...2 {
                try open(url) { context in
                    let links = try TemplateLinks.read(context)
                    #expect(links == seeded)
                }
            }
        }
    }

    @Test(arguments: [RecoveredCopyFixture.Seed.v1, .v2, .v3, .v4, .v5])
    func olderStore_v1ToV5_getsTheSameDefaults(seed: RecoveredCopyFixture.Seed) throws {
        try withStoreURL { url in
            try seed.write(to: url)
            try open(url) { context in
                try Self.expectNewProfileFieldsAtDefaults(context)
                try Self.expectTemplateWithoutPriceAndNotes(context)
                #expect(try context.fetchCount(FetchDescriptor<ConsumptionEvent>()) == 2)
                let template = try #require(try context.fetch(FetchDescriptor<DrinkTemplate>()).first)
                #expect(template.events?.count == 1)
            }
        }
    }

    // MARK: - After the stage

    @Test func newValues_surviveAReopen() throws {
        try withStoreURL { url in
            _ = try MigrationFixtures.seedV6Store(at: url)
            try open(url) { context in
                let profile = try #require(try context.fetch(FetchDescriptor<UserProfile>()).first)
                profile.hiddenTypesRaw = "beer,wine"
                profile.templateLayoutRaw = "byCategory"
                profile.showsRecent = false
                let template = try #require(try context.fetch(FetchDescriptor<DrinkTemplate>()).first)
                template.price = 4.5
                template.priceCurrency = "EUR"
                template.notes = "Bottle"
                try context.save()
            }
            try open(url) { context in
                let profile = try #require(try context.fetch(FetchDescriptor<UserProfile>()).first)
                #expect(profile.hiddenTypesRaw == "beer,wine")
                #expect(profile.templateLayoutRaw == "byCategory")
                #expect(!profile.showsRecent)
                let template = try #require(try context.fetch(FetchDescriptor<DrinkTemplate>()).first)
                #expect(template.price == 4.5)
                #expect(template.priceCurrency == "EUR")
                #expect(template.notes == "Bottle")
                #expect(try TemplateLinks.read(context) == .v6Seed)
            }
        }
    }

    @Test func deletingATemplate_keepsItsDrinks() throws {
        try withStoreURL { url in
            let seeded = try MigrationFixtures.seedV6Store(at: url)
            try open(url) { context in
                context.delete(try #require(try context.fetch(FetchDescriptor<DrinkTemplate>()).first))
                try context.save()
            }
            try open(url) { context in
                #expect(try context.fetchCount(FetchDescriptor<DrinkTemplate>()) == 0)
                let events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
                #expect(Set(events.map(\.uuid)) == [seeded.linked.uuid, seeded.plain.uuid])
                #expect(events.allSatisfy { $0.template == nil })
                let linked = try #require(events.first { $0.uuid == seeded.linked.uuid })
                #expect(EventValues(linked) == seeded.linked.values)
            }
        }
    }

    /// CloudKit requires it (Apple, "Syncing model data across a person's devices"). The golden row
    /// does not show whether a relationship is optional.
    @Test func everyRelationship_isOptional_sinceV7() {
        func required(_ schema: Schema) -> [String] {
            schema.entities.flatMap { entity in
                entity.relationships.filter { !$0.isOptional }.map { "\(entity.name).\($0.name)" }
            }
        }
        #expect(required(Schema(versionedSchema: SchemaV6.self)) == ["DrinkTemplate.events"])
        #expect(required(Schema(versionedSchema: SchemaV7.self)).isEmpty)
    }

    // MARK: - A recovered copy

    @Test func v6Copy_isReadByTheRecoveredCopyReader() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy", seed: .v6)
            let before = try fixture.bytes(in: fixture.folder("copy"))

            let records = try fixture.read(storeURL)

            let seeded = V6Seed.records
            #expect(Set(records.events.compactMap(\.uuid)) == [seeded.linked.uuid, seeded.plain.uuid])
            let linked = try #require(records.events.first { $0.uuid == seeded.linked.uuid })
            #expect(linked.timeZoneIdentifier == V6Seed.linkedTimeZone)
            #expect(linked.notes == seeded.linked.values.notes)
            #expect(records.templates.map(\.uuid) == [seeded.templateUUID])
            #expect(records.templates.map(\.name) == [seeded.template.name])
            #expect(records.templates.map(\.isArchived) == [seeded.template.isArchived])
            #expect(records.profile?.bodyWeightKg == seeded.profile.bodyWeightKg)
            #expect(records.assignedIdentity.isEmpty)
            #expect(try fixture.bytes(in: fixture.folder("copy")) == before)
        }
    }

    // MARK: - A killed process (ADR 0021)

    @Test func killedBeforeTheStep_migratesOnTheNextLaunch() throws {
        try E2EStore.with { store in
            _ = try MigrationFixtures.seedV6Store(at: store.storeURL)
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

            try expectNextLaunchOpensEverything(image)
        }
    }

    @Test func killedAfterTheStep_opensAsItIs() throws {
        try E2EStore.with { store in
            _ = try MigrationFixtures.seedV6Store(at: store.storeURL)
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
            let current = try #require(CurrentSchemaDigest.read(schema: MigrationFixtures.liveSchema()))
            try #require(QuiescentStoreReader.digest(at: store.storeURL) == current)

            try expectNextLaunchOpensEverything(store)
        }
    }

    /// An evidence folder would show that the store was moved away and the backup restored.
    private func expectNextLaunchOpensEverything(_ store: E2EStore) throws {
        var links: TemplateLinks?
        store.onOpened = { container in
            links = try TemplateLinks.read(container.mainContext)
            try Self.expectNewProfileFieldsAtDefaults(container.mainContext)
            try Self.expectTemplateWithoutPriceAndNotes(container.mainContext)
        }
        let result = store.launch(plan: MigrationPlan.self, build: Self.build)
        #expect(result.error == nil)
        #expect(result.hookError == nil)
        #expect(result.eventCount == 2)
        #expect(links == .v6Seed)
        #expect(store.folders(in: store.recoveryRoot).isEmpty, "the backup was restored")
        let state = try #require(store.loadState())
        #expect(state.journal == nil)
        #expect(state.failure == nil)
        #expect(state.schemaMarker?.appSchema == "SchemaV7")
    }

    // MARK: - Helpers

    private static func expect(_ seeded: V5Expectation, in context: ModelContext) throws {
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
        #expect(template.events?.map(\.uuid) == [seeded.linked.uuid])

        let events = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        for (expected, healthKitUUID, templateUUID, zone) in [
            (seeded.linked, Optional(seeded.linkedHealthKitUUID), Optional(seeded.templateUUID), Optional(V6Seed.linkedTimeZone)),
            (seeded.plain, nil, nil, nil),
        ] {
            let live = try #require(events.first { $0.uuid == expected.uuid })
            #expect(live.consumptionDate == expected.consumptionDate)
            #expect(live.creationDate == expected.creationDate)
            #expect(live.modifiedDate == expected.modifiedDate)
            #expect(live.healthKitUUID == healthKitUUID)
            #expect(live.template?.uuid == templateUUID)
            #expect(live.timeZoneIdentifier == zone)
            #expect(EventValues(live) == expected.values)
        }
    }

    private static func expectNewProfileFieldsAtDefaults(_ context: ModelContext) throws {
        let profile = try #require(try context.fetch(FetchDescriptor<UserProfile>()).first)
        #expect(profile.hiddenTypesRaw == "")
        #expect(profile.templateLayoutRaw == "ownSection")
        #expect(profile.showsRecent)
    }

    private static func expectTemplateWithoutPriceAndNotes(_ context: ModelContext) throws {
        let template = try #require(try context.fetch(FetchDescriptor<DrinkTemplate>()).first)
        #expect(template.price == nil)
        #expect(template.priceCurrency == nil)
        #expect(template.notes == nil)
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
