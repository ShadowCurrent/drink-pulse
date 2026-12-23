import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 15-01 Task 4: which stored rows keep their uuid. The version is decided by the
/// model-version digest. The identifiers say nothing: production opens its container with an
/// unversioned schema, so every production store carries 1.0.0 (measured on real data in the
/// rehearsal of 2026-12-22).
extension RecoveredCopyReaderTests {

    // MARK: - Stores written the production way

    /// The regression of the plan's first rule ("identifiers 2.0.0 or higher"): with it every
    /// real copy would lose its stored uuids.
    @Test func read_keepsStoredUUIDs_ofAStoreWrittenTheProductionWay() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let drinks: Set<UUID> = [UUID(), UUID()]
            let template = UUID()
            let storeURL = try fixture.addCopy("copy") {
                try Self.seedProductionStore(at: $0, drinks: drinks, template: template)
            }
            try #require(try Self.identifiers(of: storeURL) == ["1.0.0"])

            let first = try fixture.read(storeURL)
            #expect(Set(first.events.compactMap(\.uuid)) == drinks)
            #expect(first.templates.map(\.uuid) == [template])
            #expect(first.assignedIdentity.isEmpty)
            #expect(try Set(fixture.read(storeURL).events.compactMap(\.uuid)) == drinks)
        }
    }

    /// The first schema written without a version gives the same digest as `SchemaV1`.
    @Test func read_assignsIdentity_toAFirstSchemaStoreWrittenTheProductionWay() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy") { url in
                let schema = Schema(SchemaV1.models)
                let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
                container.mainContext.insert(SchemaV1.ConsumptionEvent(
                    timestamp: Date(timeIntervalSince1970: 1_000_000), volumeMl: 500, abv: 0.05,
                    name: "Beer", category: .beer, icon: "🍺"
                ))
                try container.mainContext.save()
            }
            try #require(try Self.identifiers(of: storeURL) == ["1.0.0"])

            let first = try fixture.read(storeURL)
            #expect(first.events.count == 1)
            #expect(first.assignedIdentity == Set(first.events.compactMap(\.uuid)))
            #expect(try fixture.read(storeURL).assignedIdentity == first.assignedIdentity)
        }
    }

    // MARK: - An interrupted first migration

    @Test func read_keepsEveryDrink_whenTheFirstMigrationWasInterrupted() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy") { url in
                _ = try MigrationFixtures.seedV1Store(at: url)
                let schema = Schema(versionedSchema: SchemaV2.self)
                #expect(throws: (any Error).self) {
                    _ = try ModelContainer(
                        for: schema, migrationPlan: InterruptedFirstMigrationPlan.self,
                        configurations: [ModelConfiguration(schema: schema, url: url)]
                    )
                }
            }
            let first = try fixture.read(storeURL)
            #expect(first.events.count == 2)
            #expect(Set(first.events.compactMap(\.uuid)).count == 2)
            #expect(Set(try fixture.read(storeURL).events.compactMap(\.uuid)) == Set(first.events.compactMap(\.uuid)))
        }
    }

    // MARK: - The first schema

    @Test func read_givesSchemaV1RowsTheSameUUIDs_onEveryRead() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy", seed: .v1)
            let first = try fixture.read(storeURL)
            let second = try fixture.read(storeURL)
            #expect(Set(first.events.compactMap(\.uuid)) == Set(second.events.compactMap(\.uuid)))
            #expect(first.templates.map(\.uuid) == second.templates.map(\.uuid))
            #expect(first.assignedIdentity == Set((first.events.map(\.uuid) + first.templates.map(\.uuid)).compactMap(\.self)))
            #expect(first.assignedIdentity.count == 3)
        }
    }

    /// Three drinks, two of them equal in every field.
    @Test func identity_isDifferentForIdenticalDrinks() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy") { try MigrationFixtures.seedV1IdenticalEventsStore(at: $0) }
            let first = Set(try fixture.read(storeURL).events.compactMap(\.uuid))
            #expect(first.count == 3)
            #expect(Set(try fixture.read(storeURL).events.compactMap(\.uuid)) == first)
        }
    }

    // MARK: - Later schemas

    @Test(arguments: Seed.withStoredUUIDs)
    func read_marksNoRowAsAssigned_forSchemaV2AndLater(seed: Seed) async throws {
        try await RecoveredCopyFixture.with { fixture in
            let records = try fixture.read(fixture.addCopy("copy", seed: seed))
            #expect(records.assignedIdentity.isEmpty)
            #expect(Set(records.events.compactMap(\.uuid)) == seed.drinkUUIDs)
        }
    }

    /// A `-wal` with rows but no `-shm`: the digest must still be readable.
    @Test func read_keepsStoredUUIDs_whenTheShmIsMissing() async throws {
        try await RecoveredCopyFixture.with { fixture in
            for name in ["writer", "copy"] {
                try FileManager.default.createDirectory(at: fixture.folder(name), withIntermediateDirectories: true)
            }
            let sourceURL = fixture.folder("writer").appendingPathComponent(RecoveredCopyFixture.storeFileName)
            let storeURL = fixture.folder("copy").appendingPathComponent(RecoveredCopyFixture.storeFileName)
            let writer = try StoreFailureFixture.makeSeededContainer(at: sourceURL, events: 4)
            let stored = try withExtendedLifetime(writer) {
                for suffix in ["", "-wal"] {
                    try FileManager.default.copyItem(
                        at: StoreFailureFixture.sidecarURL(sourceURL, suffix: suffix),
                        to: StoreFailureFixture.sidecarURL(storeURL, suffix: suffix)
                    )
                }
                return Set(try writer.mainContext.fetch(FetchDescriptor<ConsumptionEvent>()).map(\.uuid))
            }
            try #require((StoreFailureFixture.fileSize(StoreFailureFixture.sidecarURL(storeURL, suffix: "-wal")) ?? 0) > 0)

            let records = try fixture.read(storeURL)
            #expect(Set(records.events.compactMap(\.uuid)) == stored)
            #expect(records.assignedIdentity.isEmpty)
            #expect(try fixture.names(in: fixture.folder("copy")) == ["default.store", "default.store-wal"])
        }
    }

    // MARK: - An unreadable version

    /// A guess would create duplicates or random identities, so the read fails instead.
    @Test func read_throwsVersionUnreadable_whenTheFirstSchemaDigestIsMissing() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy", seed: .v5)
            #expect(throws: RecoveredCopyReadError.versionUnreadable) {
                try RecoveredCopyReader.read(
                    storeURL: storeURL, scratchRoot: fixture.scratchRoot, available: nil, firstSchemaDigest: { _ in nil }
                )
            }
            #expect(try fixture.names(in: fixture.scratchRoot).isEmpty)
        }
    }

    /// SwiftData turns an empty file into a new store, which would read as an empty copy.
    @Test func read_throwsVersionUnreadable_forAnEmptyMainFile() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy") { try Data().write(to: $0) }
            #expect(fixture.readError(storeURL) == .versionUnreadable)
            #expect(try fixture.names(in: fixture.scratchRoot).isEmpty)
        }
    }

    // MARK: - Helpers

    private static func identifiers(of storeURL: URL) throws -> [String] {
        try StoreMetadataReader.read(at: storeURL, target: QuiescentStoreReader.target(for: storeURL)).identifiers
    }

    /// The schema expression of `drinkpulseApp`: a plain model list without a version.
    private static func seedProductionStore(at url: URL, drinks: Set<UUID>, template: UUID) throws {
        let schema = Schema([DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self])
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
        for uuid in drinks {
            let drink = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺")
            drink.uuid = uuid
            container.mainContext.insert(drink)
        }
        let lager = DrinkTemplate(
            name: "Lager", category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "mug.fill", colorHex: "#F5A623"
        )
        lager.uuid = template
        container.mainContext.insert(lager)
        try container.mainContext.save()
    }
}
