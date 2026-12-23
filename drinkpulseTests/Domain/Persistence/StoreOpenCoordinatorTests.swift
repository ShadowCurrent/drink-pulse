import Foundation
import Testing
@testable import drinkpulse

/// Plan 14-04 Task 1: the store-open pipeline up to a successful open (REC-03, REC-04, REC-06,
/// REC-16 ordering). Block checks for failure markers live in `StoreOpenCoordinatorTests+Blocks`.
@MainActor
struct StoreOpenCoordinatorTests {

    // MARK: - Protected data (edge REC-03/idempotency)

    @Test func protectedDataUnavailable_threeLaunches_throwDeviceLocked_andWriteNothing() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            harness.protectedData = [false]
            let before = harness.snapshot()
            for _ in 0..<3 {
                #expect(harness.launchError()?.variant == .deviceLocked)
            }
            #expect(harness.snapshot() == before)
            #expect(!harness.exists(harness.stateURL))
            #expect(harness.openCalls == 0)
        }
    }

    // MARK: - Pending detection, backup, journal (REC-04, REC-06)

    @Test func noStore_opensWithoutBackupOrJournal_andWritesMarker() throws {
        try StoreOpenHarness.with { harness in
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.openCalls == 1)
            #expect(harness.stateSeenByOpen == [nil])
            #expect(!harness.exists(harness.backupRoot))
            let state = try #require(harness.loadState())
            #expect(state.schemaMarker?.appSchema == "SchemaV5")
            #expect(state.schemaMarker?.fileDigest != nil)
            #expect(state.journal == nil)
        }
    }

    @Test func storeWithoutMarker_backsUpToUnknown_journalsBeforeOpen_andClearsInOneSave() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.folders(in: harness.backupRoot) == ["unknown"])
            let seen = try #require(harness.stateSeenByOpen.first ?? nil)
            #expect(seen.journal?.phase == .opening)
            #expect(seen.journal?.backupFolderName == "unknown")
            let state = try #require(harness.loadState())
            #expect(state.journal == nil)
            #expect(state.schemaMarker?.appSchema == "SchemaV5")
            #expect(state.lastBackup?.folderName == "unknown")
            #expect(harness.stateWrites == 2) // journal, then marker + cleared journal together
        }
    }

    @Test func markerFromOlderSchema_namesBackupAfterTheMarkerSchema() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try harness.saveState(StoreState(schemaMarker: SchemaMarker(appSchema: "SchemaV4", fileDigest: "old")))
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.folders(in: harness.backupRoot) == ["SchemaV4"])
            #expect(harness.stateSeenByOpen.first??.journal?.fromSchema == "SchemaV4")
        }
    }

    @Test func currentMarkerAndDigest_opensWithoutBackupOrJournal() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            let digest = QuiescentStoreReader.digest(at: harness.storeURL)
            try harness.saveState(StoreState(schemaMarker: SchemaMarker(appSchema: "SchemaV5", fileDigest: digest)))
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.openCalls == 1)
            #expect(harness.stateSeenByOpen.first??.journal == nil)
            #expect(!harness.exists(harness.backupRoot))
        }
    }

    @Test func leftoverOpeningJournal_reopensWithoutNewBackup_andClearsTheJournal() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try harness.saveState(StoreState(
                schemaMarker: SchemaMarker(appSchema: "SchemaV4", fileDigest: "old"),
                journal: MigrationJournal(
                    phase: .opening, fromSchema: "SchemaV4", fromDigest: "old",
                    build: harness.build, backupFolderName: "SchemaV4"
                )
            ))
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.openCalls == 1)
            #expect(!harness.exists(harness.backupRoot))
            #expect(harness.loadState()?.journal == nil)
        }
    }

    /// Delete All Data removes the backups and leaves the state file, which still names one (REC-14).
    @Test func open_succeeds_afterTheBackupsWereCleared() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.loadState()?.lastBackup?.folderName == "unknown")

            #expect(StoreBootstrap.clearPreMigrationBackups(root: harness.backupRoot))
            #expect(!harness.exists(harness.backupRoot))
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(!harness.exists(harness.backupRoot), "Nothing is pending, so nothing is copied")

            // The same schema and digest as in the record, so only the missing folder asks for a copy.
            var state = try #require(harness.loadState())
            let digest = try #require(harness.loadState()?.schemaMarker?.fileDigest)
            state.schemaMarker = SchemaMarker(appSchema: "SchemaV4", fileDigest: digest)
            state.lastBackup = BackupRecord(folderName: "SchemaV4", fromSchema: "SchemaV4", fromDigest: digest)
            try harness.saveState(state)
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.folders(in: harness.backupRoot) == ["SchemaV4"], "The next migration has its backup")
        }
    }

    // MARK: - Preflight and backup failures (REC-04, REC-16 ordering)

    @Test func insufficientSpace_throwsLowSpace_withoutBackupOrOpen() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            harness.available = 10_000_000
            let error = try #require(harness.launchError())
            #expect(error.variant == .lowSpace(neededMB: 40))
            #expect(error.diagnostics.freeSpace == .below50MB)
            #expect(error.diagnostics.spaceVsBound == .belowBound)
            #expect(!harness.exists(harness.backupRoot))
            #expect(harness.openCalls == 0)
            #expect(harness.loadState()?.journal == nil)
        }
    }

    @Test func corruptSource_backupVerifyFails_throwsCorruptFile_withoutOpen() throws {
        try StoreOpenHarness.with { harness in
            try Data(repeating: 0x41, count: 4096).write(to: harness.storeURL)
            let error = try #require(harness.launchError())
            #expect(error.variant == .corruptFile)
            #expect(error.storeURL == harness.storeURL)
            #expect(harness.openCalls == 0)
            #expect(harness.folders(in: harness.backupRoot).isEmpty)
        }
    }

    @Test func backupCopyOutOfSpace_throwsLowSpace_withoutOpen() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            harness.ops.copy = { _, _ in throw NSError(domain: NSCocoaErrorDomain, code: NSFileWriteOutOfSpaceError) }
            let error = try #require(harness.launchError())
            guard case .lowSpace = error.variant else { Issue.record("expected lowSpace, got \(error.variant)"); return }
            #expect(harness.openCalls == 0)
        }
    }

    /// Owner decision 2026-12-13: a backup copy that fails because the device locked mid-copy is
    /// reported as locked (automatic retry on unlock), not as an unknown error.
    @Test func backupCopyFails_whileProtectedDataGone_throwsDeviceLocked_withoutOpen() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            harness.ops.copy = { _, _ in throw NSError(domain: NSCocoaErrorDomain, code: NSFileReadNoPermissionError) }
            harness.protectedData = [true, false]
            #expect(harness.launchError()?.variant == .deviceLocked)
            #expect(harness.openCalls == 0)
        }
    }

    @Test func backupCopyFails_withProtectedDataAvailable_throwsUnknown_withoutOpen() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            harness.ops.copy = { _, _ in throw NSError(domain: NSCocoaErrorDomain, code: NSFileReadNoPermissionError) }
            #expect(harness.launchError()?.variant == .unknown)
            #expect(harness.openCalls == 0)
        }
    }

    @Test func journalSaveFails_throwsUnknown_withoutOpen() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            harness.failStateWrites = true
            #expect(harness.launchError()?.variant == .unknown)
            #expect(harness.openCalls == 0)
        }
    }

    @Test func journalSaveFails_whileProtectedDataGone_throwsDeviceLocked() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            harness.failStateWrites = true
            harness.protectedData = [true, false]
            #expect(harness.launchError()?.variant == .deviceLocked)
            #expect(harness.openCalls == 0)
        }
    }

    // MARK: - Open failure without a journal

    @Test func openFailsWithoutJournal_classifiesOnly_andMovesNothing() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            let digest = QuiescentStoreReader.digest(at: harness.storeURL)
            let state = StoreState(schemaMarker: SchemaMarker(appSchema: "SchemaV5", fileDigest: digest))
            try harness.saveState(state)
            harness.openBehavior = .fail
            let before = try StoreOpenFailureTests.storeBytes(of: harness.storeURL)
            #expect(harness.launchError()?.variant == .unknown)
            #expect(try StoreOpenFailureTests.storeBytes(of: harness.storeURL) == before)
            #expect(harness.loadState() == state)
            #expect(!harness.exists(harness.recoveryRoot))
        }
    }

    // MARK: - Diagnostics buckets

    @Test(arguments: [
        (Int64(49_999_999), StartupDiagnostics.FreeSpaceBucket.below50MB),
        (50_000_000, .from50To500MB),
        (500_000_000, .from50To500MB),
        (500_000_001, .above500MB),
    ])
    func freeSpaceBucket_boundaries(bytes: Int64, bucket: StartupDiagnostics.FreeSpaceBucket) {
        #expect(StartupDiagnostics.FreeSpaceBucket(availableBytes: bytes) == bucket)
    }

    @Test func spaceVsBound_belowOnlyWhenAvailableIsLess() {
        #expect(StartupDiagnostics.SpaceVsBound(available: 49, required: 50) == .belowBound)
        #expect(StartupDiagnostics.SpaceVsBound(available: 50, required: 50) == .atOrAboveBound)
    }
}
