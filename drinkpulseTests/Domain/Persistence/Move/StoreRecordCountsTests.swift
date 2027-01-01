import Foundation
import SQLite3
import SwiftData
import Testing
@testable import drinkpulse

@MainActor
struct StoreRecordCountsTests {

    /// The three tables have the same names in every schema that shipped.
    @Test(arguments: RecoveredCopyFixture.Seed.allCases)
    func test_read_countsEverySchema(seed: RecoveredCopyFixture.Seed) throws {
        try StoreFailureFixture.withTemporaryDirectory { folder in
            let url = folder.appending(path: "default.store")
            try autoreleasepool { try seed.write(to: url) }
            #expect(StoreHandles.waitUntilClosed(under: folder))
            let before = try MoveFixture.files(in: folder)
            let times = try StoreFingerprint.read(url)
            #expect(StoreRecordCounts.read(at: url) == StoreRecordCounts(drinks: 2, templates: 1, profiles: 1))
            #expect(try MoveFixture.files(in: folder) == before)
            #expect(try StoreFingerprint.read(url) == times)
        }
    }

    /// As a killed app leaves a store: the main file alone has no drinks. The same after a loss of the
    /// `-shm`, which SQLite builds again.
    @Test(arguments: [true, false])
    func test_read_countsDrinksInTheWAL_andChangesNoData(hasSharedMemory: Bool) throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        let files = hasSharedMemory ? image.files : image.movedFiles
        try MoveFixture.with(files) { fixture in
            let times = try StoreFingerprint.read(fixture.source)
            #expect(StoreRecordCounts.read(at: fixture.source)?.drinks == StoreImage.drinkCount)
            #expect(try fixture.sourceFiles().filter { $0.key != "default.store-shm" } == image.movedFiles)
            #expect(try StoreFingerprint.read(fixture.source) == times)
        }
    }

    /// The new store is counted while its container is open.
    @Test func test_read_countsAnOpenStore() throws {
        try StoreFailureFixture.withTemporaryDirectory { folder in
            let url = folder.appending(path: "default.store")
            try autoreleasepool {
                let container = try StoreFailureFixture.makeSeededContainer(at: url, events: 7)
                withExtendedLifetime(container) { #expect(StoreRecordCounts.read(at: url)?.drinks == 7) }
            }
            #expect(StoreHandles.waitUntilClosed(under: folder))
        }
    }

    @Test(arguments: [nil, "", "not a database"])
    func test_read_isNil_withoutAReadableStore(content: String?) throws {
        try StoreFailureFixture.withTemporaryDirectory { folder in
            let url = folder.appending(path: "default.store")
            if let content { try Data(content.utf8).write(to: url) }
            #expect(StoreRecordCounts.read(at: url) == nil)
            #expect(FileManager.default.fileExists(atPath: url.path) == (content != nil))
        }
    }

    /// One result decides about the old store for good, so a short lock must not become "unreadable". Another
    /// connection holds the store exclusively and lets it go while the count waits.
    @Test func test_read_waitsForAShortLock() throws {
        try MoveFixture.with(try StoreImage.withAllDrinksInTheWAL().files) { fixture in
            nonisolated(unsafe) var db: OpaquePointer?
            #expect(sqlite3_open_v2(fixture.source.path, &db, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK)
            // Closing would delete the `-wal` under the waiting reader.
            var keepsWAL: Int32 = 1
            #expect(sqlite3_file_control(db, nil, SQLITE_FCNTL_PERSIST_WAL, &keepsWAL) == SQLITE_OK)
            let lock = "PRAGMA locking_mode = EXCLUSIVE; BEGIN EXCLUSIVE; COMMIT;"
            #expect(sqlite3_exec(db, lock, nil, nil, nil) == SQLITE_OK)
            let sql = "SELECT COUNT(*) FROM ZCONSUMPTIONEVENT"
            let withoutWaiting = StoreMetadataReader.probe(at: fixture.source, sql: sql)
            #expect((withoutWaiting.stepRC ?? withoutWaiting.prepareRC) == SQLITE_BUSY, "the other callers do not wait")

            let released = DispatchSemaphore(value: 0)
            DispatchQueue.global().asyncAfter(deadline: .now() + .milliseconds(50)) {
                sqlite3_close(db)
                released.signal()
            }
            #expect(StoreRecordCounts.read(at: fixture.source)?.drinks == StoreImage.drinkCount)
            released.wait()
        }
    }
}
