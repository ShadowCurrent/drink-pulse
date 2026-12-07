import Foundation
import SwiftData
import Testing
@testable import drinkpulse

// Variant pins (RESEARCH "Measured Behaviour" rows 3, 5a, 5b, 6b, 8a, 8c). They are declared in
// an extension, so every variant runs under the one suite `StoreErrorShapeTests` and inherits its
// `@MainActor` isolation. Each test builds its own temp directory, so the order does not matter.
extension StoreErrorShapeTests {

    @Test func truncatedToHalfSize_throwsLoadIssue() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let url = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
            try StoreFailureFixture.seedValidStore(at: url, events: StoreFailureFixture.largeEventCount)
            let originalBytes = try #require(StoreFailureFixture.fileSize(url))
            try StoreFailureFixture.truncate(url, toBytes: originalBytes / 2)
            let outcome = StoreFailureFixture.open(Self.fixture(url, in: directory, as: .truncated))
            StoreErrorShape.expect(outcome, is: .throwsError(.loadIssueModelContainer), for: "truncated (half cut)")
        }
    }

    /// RESEARCH 5a: read-only directory and no store file at all.
    @Test func readOnlyDirectoryWithoutStore_throwsLoadIssue() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let url = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
            try StoreFailureFixture.setReadOnly(directory)
            let outcome = StoreFailureFixture.open(Self.fixture(url, in: directory, as: .readOnlyDirectory))
            StoreErrorShape.expect(outcome, is: .throwsError(.loadIssueModelContainer), for: "readOnlyDirectory 5a")
        }
    }

    /// RESEARCH 5b: read-only directory with the store plus its 0-byte `-wal` and its `-shm`.
    @Test func readOnlyDirectoryWithSidecars_opensAllEvents() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let url = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
            try StoreFailureFixture.seedValidStore(at: url, events: StoreFailureFixture.smallEventCount)
            #expect(StoreFailureFixture.fileSize(StoreFailureFixture.sidecarURL(url, suffix: "-wal")) == 0)
            #expect(StoreFailureFixture.fileSize(StoreFailureFixture.sidecarURL(url, suffix: "-shm")) != nil)
            try StoreFailureFixture.setReadOnly(directory)
            let outcome = StoreFailureFixture.open(Self.fixture(url, in: directory, as: .readOnlyDirectory))
            StoreErrorShape.expect(
                outcome, is: .opens(eventCount: StoreFailureFixture.smallEventCount), for: "readOnlyDirectory 5b"
            )
        }
    }

    /// RESEARCH 6b: a V5 store opened with `SchemaV4` and the full `MigrationPlan`, which knows V5.
    @Test func v5StoreOpenedWithV4SchemaAndFullPlan_throwsBackwardMigration() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let url = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
            try StoreFailureFixture.seedValidStore(at: url, events: StoreFailureFixture.smallEventCount)
            let outcome = Self.openWithV4SchemaAndFullPlan(url)
            StoreErrorShape.expect(outcome, is: .throwsError(.backwardMigration), for: "unknownModelVersion 6b")
        }
    }

    /// RESEARCH 8a: the main file copied after the seeding container was released.
    @Test func mainCopiedAfterRelease_opensAllEvents() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let source = try Self.sourceStoreURL(in: directory)
            try StoreFailureFixture.seedValidStore(at: source, events: StoreFailureFixture.largeEventCount)
            // Precondition: the release checkpointed the WAL, so every row is in the main file.
            let sourceWalBytes = StoreFailureFixture.fileSize(StoreFailureFixture.sidecarURL(source, suffix: "-wal"))
            try #require(sourceWalBytes == 0, "the seeding container was not released before the copy")
            let url = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
            try FileManager.default.copyItem(at: source, to: url)
            let outcome = StoreFailureFixture.open(Self.fixture(url, in: directory, as: .mainWithoutWal))
            StoreErrorShape.expect(
                outcome, is: .opens(eventCount: StoreFailureFixture.largeEventCount), for: "mainWithoutWal 8a"
            )
        }
    }

    /// RESEARCH 8c: the main file and the live `-wal`, but no `-shm`, copied while the container
    /// is alive.
    @Test func mainAndWalWithoutShm_opensAllEvents() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let source = try Self.sourceStoreURL(in: directory)
            let url = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
            let container = try Self.makeLiveContainer(at: source, events: StoreFailureFixture.largeEventCount)
            // Keeps the WAL un-checkpointed during the copy (RESEARCH Pitfall 1).
            try withExtendedLifetime(container) {
                let sourceWal = StoreFailureFixture.sidecarURL(source, suffix: "-wal")
                let walBytes = try #require(StoreFailureFixture.fileSize(sourceWal))
                try #require(walBytes > 0, "the source -wal was checkpointed before the copy")
                try FileManager.default.copyItem(at: source, to: url)
                try FileManager.default.copyItem(at: sourceWal, to: StoreFailureFixture.sidecarURL(url, suffix: "-wal"))
            }
            #expect(StoreFailureFixture.fileSize(StoreFailureFixture.sidecarURL(url, suffix: "-shm")) == nil)
            let outcome = StoreFailureFixture.open(Self.fixture(url, in: directory, as: .mainWithoutWal))
            StoreErrorShape.expect(
                outcome, is: .opens(eventCount: StoreFailureFixture.largeEventCount), for: "mainWithoutWal 8c"
            )
        }
    }

    // MARK: - Helpers

    /// A fixture value for a variant built by hand. `category` only selects the open path in
    /// `StoreFailureFixture.open(_:)`; every category used here opens through production.
    private static func fixture(
        _ url: URL, in directory: URL, as category: StoreFailureCategory
    ) -> StoreFailureFixture.Fixture {
        StoreFailureFixture.Fixture(directory: directory, storeURL: url, category: category, sourceWalBytes: nil)
    }

    /// `directory/source/Fixture.sqlite`, with the `source` folder created.
    private static func sourceStoreURL(in directory: URL) throws -> URL {
        let sourceDirectory = directory.appendingPathComponent("source", isDirectory: true)
        try FileManager.default.createDirectory(at: sourceDirectory, withIntermediateDirectories: true)
        return sourceDirectory.appendingPathComponent(StoreFailureFixture.storeFileName)
    }

    /// The raw open of RESEARCH row 6b: `Schema(versionedSchema: SchemaV4.self)` plus the full
    /// shipped `MigrationPlan`. Never moves files.
    private static func openWithV4SchemaAndFullPlan(_ url: URL) -> StoreFailureFixture.OpenOutcome {
        do {
            let schema = Schema(versionedSchema: SchemaV4.self)
            let configuration = ModelConfiguration(schema: schema, url: url)
            let container = try ModelContainer(
                for: schema, migrationPlan: MigrationPlan.self, configurations: [configuration]
            )
            return .opened(eventCount: try container.mainContext.fetchCount(FetchDescriptor<SchemaV4.ConsumptionEvent>()))
        } catch {
            return .threw(error)
        }
    }

    /// A V5 container at `url` with `events` synthetic events, returned alive so its `-wal` stays
    /// populated. Seeds with the live classes, like `StoreFailureFixture.seedValidStore`; Phase 17
    /// retargets both to the frozen `SchemaV5` snapshot.
    private static func makeLiveContainer(at url: URL, events: Int) throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV5.self)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
        let context = container.mainContext
        for index in 0..<events {
            context.insert(ConsumptionEvent(
                consumptionDate: Date(timeIntervalSince1970: 1_700_000_000 + Double(index) * 60),
                volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺", template: nil
            ))
        }
        try context.save()
        return container
    }
}
