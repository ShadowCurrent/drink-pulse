import Foundation
import os
import SQLite3
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 15-01: one recovered copy becomes plain values through the real migration plan, on a
/// scratch copy, and the original files never change.
@MainActor
@Suite(.serialized)
struct RecoveredCopyReaderTests {

    typealias Seed = RecoveredCopyFixture.Seed

    // MARK: - Content

    /// Runs off the main actor, as the app does it.
    @Test func read_returnsEveryDrink_andLeavesTheOriginalUntouched() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addCopy("2026-11-09T12-34-56Z", seed: .v2)
            let before = try fixture.bytes(in: fixture.folder("2026-11-09T12-34-56Z"))
            let catalog = fixture.catalog
            let scratchRoot = fixture.scratchRoot
            try #require(catalog.entries().map(\.id) == ["2026-11-09T12-34-56Z"])

            let records = try await Task.detached {
                try RecoveredCopyReader.read(
                    storeURL: catalog.storeURL(for: "2026-11-09T12-34-56Z"), scratchRoot: scratchRoot, available: nil
                )
            }.value

            let seed = MigrationFixtures.v2Seed
            #expect(records.events.count == 2)
            let linked = try #require(records.events.first { $0.uuid == seed.linked.uuid })
            #expect(linked.consumptionDate == seed.linked.consumptionDate)
            #expect(linked.volumeMl == seed.linked.values.volumeMl)
            #expect(linked.abv == seed.linked.values.abv)
            #expect(linked.quantity == seed.linked.values.quantity)
            #expect(linked.category == seed.linked.values.category.rawValue)
            #expect(linked.notes == seed.linked.values.notes)
            #expect(linked.price == seed.linked.values.price)
            #expect(linked.modifiedDate == seed.linked.modifiedDate)
            #expect(records.events.contains { $0.uuid == seed.plain.uuid })
            #expect(records.templates.map(\.uuid) == [seed.templateUUID])
            #expect(records.templates.map(\.name) == [seed.template.name])
            #expect(records.profile?.bodyWeightKg == seed.profile.bodyWeightKg)
            #expect(records.profile?.guidelineChoice == seed.profile.guidelineChoice)
            #expect(records.profile?.modifiedDate == seed.profileModifiedDate)

            #expect(try fixture.bytes(in: fixture.folder("2026-11-09T12-34-56Z")) == before)
            #expect(try fixture.names(in: scratchRoot).isEmpty)
        }
    }

    @Test(arguments: Seed.allCases)
    func read_readsStoresOfEverySchema(seed: Seed) async throws {
        try await RecoveredCopyFixture.with { fixture in
            let records = try fixture.read(fixture.addCopy("copy", seed: seed))
            #expect(records.events.count == 2)
            #expect(records.templates.count == 1)
            #expect(records.profile != nil)
        }
    }

    @Test(arguments: Seed.withStoredUUIDs)
    func read_keepsStoredUUIDs_betweenTwoReads(seed: Seed) async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy", seed: seed)
            let first = try fixture.read(storeURL)
            let second = try fixture.read(storeURL)
            #expect(Set(first.events.compactMap(\.uuid)) == seed.drinkUUIDs)
            #expect(Set(second.events.compactMap(\.uuid)) == seed.drinkUUIDs)
            #expect(first.templates.map(\.uuid) == second.templates.map(\.uuid))
        }
    }

    @Test func read_includesDrinksThatAreOnlyInTheWal() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try FileManager.default.createDirectory(at: fixture.folder("copy"), withIntermediateDirectories: true)
            let storeURL = fixture.folder("copy").appendingPathComponent(RecoveredCopyFixture.storeFileName)
            let writer = try StoreFailureFixture.makeSeededContainer(at: storeURL, events: 7)
            try withExtendedLifetime(writer) {
                let wal = StoreFailureFixture.sidecarURL(storeURL, suffix: "-wal")
                try #require((StoreFailureFixture.fileSize(wal) ?? 0) > 0)
                #expect(try fixture.read(storeURL).events.count == 7)
            }
        }
    }

    // MARK: - Several rows with one identity

    @Test func read_keepsTheNewestRow_ofEqualUUIDsAndOfTheProfile() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy") { try Self.seedDuplicates(at: $0) }
            let records = try fixture.read(storeURL)
            #expect(records.events.map(\.volumeMl) == [200])
            #expect(records.templates.map(\.name) == ["200"])
            #expect(records.profile?.bodyWeightKg == 200)
        }
    }

    /// Three rows of each type with one uuid; the row with the value 200 has the newest clock.
    private static func seedDuplicates(at url: URL) throws {
        let schema = MigrationFixtures.liveSchema()
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
        let context = container.mainContext
        let drinkUUID = UUID()
        let templateUUID = UUID()
        for (value, clock) in [(100.0, 1_000.0), (200.0, 3_000.0), (300.0, 2_000.0)] {
            let modified = Date(timeIntervalSince1970: clock)
            let drink = ConsumptionEvent(volumeMl: value, abv: 0.05, category: .beer, icon: "🍺")
            drink.uuid = drinkUUID
            drink.modifiedDate = modified
            let template = DrinkTemplate(
                name: "\(Int(value))", category: .beer, defaultVolumeMl: value, abv: 0.05, icon: "mug.fill", colorHex: "#F5A623"
            )
            template.uuid = templateUUID
            template.modifiedDate = modified
            let profile = UserProfile(bodyWeightKg: value)
            profile.modifiedDate = modified
            context.insert(drink)
            context.insert(template)
            context.insert(profile)
        }
        try context.save()
    }

    // MARK: - Failures

    @Test func read_throwsOpenFailed_andRemovesTheScratch() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy") { try Data(repeating: 0x5A, count: 4_096).write(to: $0) }
            #expect(fixture.readError(storeURL) == .openFailed)
            #expect(try fixture.names(in: fixture.scratchRoot).isEmpty)
            #expect(try fixture.bytes(in: fixture.folder("copy")) == ["default.store": Data(repeating: 0x5A, count: 4_096)])
        }
    }

    @Test func read_throwsNotEnoughSpace_beforeCopying() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy", seed: .v5)
            let copies = OSAllocatedUnfairLock(initialState: 0)
            let ops = Self.ops(countingCopiesIn: copies)
            #expect(fixture.readError(storeURL, available: 1, ops: ops) == .notEnoughSpace)
            #expect(copies.withLock { $0 } == 0)
            #expect(try fixture.names(in: fixture.scratchRoot).isEmpty)
        }
    }

    @Test func read_throwsCopyFailed_andRemovesTheScratch() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy") { try Data("main".utf8).write(to: $0) }
            try Data("shm".utf8).write(to: StoreFailureFixture.sidecarURL(storeURL, suffix: "-shm"))
            let copies = OSAllocatedUnfairLock(initialState: 0)
            #expect(fixture.readError(storeURL, ops: Self.ops(countingCopiesIn: copies, failingAt: 2)) == .copyFailed)
            #expect(copies.withLock { $0 } == 2)
            #expect(try fixture.names(in: fixture.scratchRoot).isEmpty)
        }
    }

    /// Without this check an empty store would be created in the scratch folder and read as an empty copy.
    @Test func read_throwsCopyFailed_whenTheMainStoreIsMissing() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let missing = fixture.folder("copy").appendingPathComponent(RecoveredCopyFixture.storeFileName)
            #expect(fixture.readError(missing) == .copyFailed)
        }
    }

    @Test func read_throwsCopyFailed_whenTheScratchFolderCannotBeMade() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy", seed: .v5)
            var ops = StoreFileOps.live
            ops.makeDirectory = { _ in throw CocoaError(.fileWriteNoPermission) }
            #expect(fixture.readError(storeURL, ops: ops) == .copyFailed)
        }
    }

    /// The version matches, so the store opens, but the table of the drinks is gone.
    @Test func read_throwsFetchFailed_andRemovesTheScratch() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy") { url in
                try StoreFailureFixture.seedValidStore(at: url, events: 2)
                try Self.execute("DROP TABLE ZCONSUMPTIONEVENT", on: url)
            }
            #expect(fixture.readError(storeURL) == .fetchFailed)
            #expect(try fixture.names(in: fixture.scratchRoot).isEmpty)
        }
    }

    @Test func read_returnsTheRecords_whenTheScratchCannotBeRemoved() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let storeURL = try fixture.addCopy("copy", seed: .v5)
            var ops = StoreFileOps.live
            ops.remove = { _ in throw CocoaError(.fileWriteNoPermission) }
            #expect(try fixture.read(storeURL, ops: ops).events.count == 2)
            let left = try fixture.names(in: fixture.scratchRoot)
            #expect(left.count == 1)
            #expect(left.allSatisfy { $0.hasPrefix("RecoveredStoreScratch-") })
        }
    }

    // MARK: - Helpers

    private static func ops(countingCopiesIn copies: OSAllocatedUnfairLock<Int>, failingAt failing: Int? = nil) -> StoreFileOps {
        var ops = StoreFileOps.live
        ops.copy = { source, destination in
            let number = copies.withLock { $0 += 1; return $0 }
            if number == failing { throw CocoaError(.fileWriteUnknown) }
            try StoreFileOps.live.copy(source, destination)
        }
        return ops
    }

    private struct SQLError: Error { let code: Int32 }

    private static func execute(_ sql: String, on url: URL) throws {
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        let open = sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE, nil)
        guard open == SQLITE_OK else { throw SQLError(code: open) }
        let result = sqlite3_exec(db, sql, nil, nil, nil)
        guard result == SQLITE_OK else { throw SQLError(code: result) }
    }
}
