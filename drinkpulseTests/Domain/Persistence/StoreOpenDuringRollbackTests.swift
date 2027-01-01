import Foundation
import os
import SQLite3
import SwiftData
import Testing
@testable import drinkpulse

/// After a failed migration the app moves the store files at once, and SQLite may still have them
/// open (`StoreDiskUsageTests` waits for the close, so it cannot show this). Here the store is held
/// open on purpose: no copy may lose a row, wherever in the rollback the late close falls.
@MainActor
struct StoreOpenDuringRollbackTests {

    static let eventCount = 300

    enum LateClose: String, CaseIterable, CustomTestStringConvertible {
        /// The main file is already in the evidence folder, its `-wal` is still at the live path.
        case betweenTheMoves
        case afterTheRollback
        var testDescription: String { rawValue }
    }

    @Test(arguments: LateClose.allCases)
    func lateClose_keepsEveryRow_inEvidenceBackupAndRestoredStore(close: LateClose) throws {
        defer { HeldStore.shared.release() }
        HeldStore.shared.releaseAutomatically(after: nil)
        try E2EStore.with { store in
            try Self.seedStoreWithDrinksInTheWal(at: store.storeURL)

            let openAtTheMove = OSAllocatedUnfairLock(initialState: false)
            let directory = store.directory
            let mainName = StoreFailureFixture.storeFileName
            store.ops.move = { from, to in
                let isMain = from.lastPathComponent == mainName
                if isMain {
                    let isOpen = !StoreHandles.openFiles(under: directory).isEmpty
                    openAtTheMove.withLock { $0 = isOpen }
                }
                try StoreFileOps.live.move(from, to)
                guard isMain, close == .betweenTheMoves else { return }
                HeldStore.shared.release()
                #expect(StoreHandles.waitUntilClosed(under: directory))
            }
            let build = StoreDiskUsageTests.builds[0]
            let failed = store.launch(plan: HoldingDidMigratePlan.self, build: build)
            #expect(failed.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            try #require(openAtTheMove.withLock { $0 }, "the store was already closed, so this run proves nothing")
            HeldStore.shared.release()
            try #require(StoreHandles.waitUntilClosed(under: store.directory))

            let evidence = try #require(store.folders(in: store.recoveryRoot).first)
            let evidenceMain = store.recoveryRoot.appendingPathComponent(evidence, isDirectory: true)
                .appendingPathComponent(StoreFailureFixture.storeFileName)
            try Self.expectComplete(evidenceMain, "evidence", changedByMigration: true)
            try Self.expectComplete(store.backupMain, "backup", changedByMigration: false)

            // The next process restores the backup; the next build then migrates it.
            let restored = store.launch(plan: MigrationPlan.self, build: build)
            #expect(restored.openCalls == 0)
            try Self.expectComplete(store.storeURL, "restored store", changedByMigration: false)
            let retried = store.launch(plan: MigrationPlan.self, build: StoreDiskUsageTests.builds[1])
            #expect(retried.eventCount == Self.eventCount)
        }
    }

    /// A V6 store as a killed app leaves it: the drinks are in the `-wal` only, so a lost or deleted
    /// `-wal` loses them. Copied while a second container keeps SQLite from emptying the `-wal`.
    private static func seedStoreWithDrinksInTheWal(at url: URL) throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let source = directory.appendingPathComponent(url.lastPathComponent)
            let schema = Schema(versionedSchema: SchemaV6.self)
            let keeper = try ModelContainer(
                for: schema, configurations: [ModelConfiguration(schema: schema, url: source)]
            )
            try withExtendedLifetime(keeper) {
                try StoreDiskUsageTests.seedLargeV6Store(at: source, events: eventCount)
                for suffix in ["", "-wal", "-shm"] {
                    try FileManager.default.copyItem(atPath: source.path + suffix, toPath: url.path + suffix)
                }
            }
        }
        try withCopy(of: url, includingWal: false) { database in
            let drinks = firstValue("SELECT count(*) FROM ZCONSUMPTIONEVENT", in: database)
            try #require(drinks != "\(eventCount)", "the drinks are in the main file, so this run proves nothing")
        }
    }

    private static func expectComplete(_ main: URL, _ name: String, changedByMigration: Bool) throws {
        try withCopy(of: main) { database in
            #expect(firstValue("PRAGMA integrity_check", in: database) == "ok", "\(name) is damaged")
            let drinks = firstValue("SELECT count(DISTINCT ZNOTES) FROM ZCONSUMPTIONEVENT", in: database)
            #expect(drinks == "\(eventCount)", "\(name) lost drinks")
            // `saveChangeAndThrow` sets this date on every drink before it throws.
            let date = Date(timeIntervalSince1970: 2_000_000).timeIntervalSinceReferenceDate
            let changed = firstValue("SELECT count(*) FROM ZCONSUMPTIONEVENT WHERE ZMODIFIEDDATE = \(date)", in: database)
            #expect(changed == (changedByMigration ? "\(eventCount)" : "0"), "\(name) is not the expected version")
        }
    }

    /// Opens a private copy, so that SQLite does not change the files under test.
    private static func withCopy(
        of main: URL, includingWal: Bool = true, _ body: (OpaquePointer?) throws -> Void
    ) throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let copy = directory.appendingPathComponent("copy.sqlite")
            try FileManager.default.copyItem(at: main, to: copy)
            let wal = main.path + "-wal"
            if includingWal, FileManager.default.fileExists(atPath: wal) {
                try FileManager.default.copyItem(atPath: wal, toPath: copy.path + "-wal")
            }
            var database: OpaquePointer?
            defer { sqlite3_close(database) }
            try #require(sqlite3_open(copy.path, &database) == SQLITE_OK)
            try body(database)
        }
    }

    private static func firstValue(_ sql: String, in database: OpaquePointer?) -> String? {
        var statement: OpaquePointer?
        defer { sqlite3_finalize(statement) }
        guard sqlite3_prepare_v2(database, sql, -1, &statement, nil) == SQLITE_OK,
              sqlite3_step(statement) == SQLITE_ROW else { return nil }
        return sqlite3_column_text(statement, 0).map { String(cString: $0) }
    }
}
