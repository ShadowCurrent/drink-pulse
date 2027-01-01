import Foundation
import Testing
@testable import drinkpulse

/// Without the exclusive lock the coordinator changes no store file, whatever the caller forgot
/// (ADR 0025). The same with a real lock: `StoreMoveEndToEndTests+Lock`.
@MainActor
struct StoreOpenCoordinatorLockTests {

    private static let evidenceName = StoreOpenCoordinatorFailureTests.evidenceName

    private static func journal(_ harness: StoreOpenHarness, phase: JournalPhase = .opening) -> MigrationJournal {
        MigrationJournal(
            phase: phase, fromSchema: "SchemaV4", fromDigest: "old", build: harness.build, backupFolderName: "SchemaV4"
        )
    }

    /// Launches without the lock: `storeBusy`, no open and every file as before.
    private static func expectBusy(_ harness: StoreOpenHarness) throws {
        harness.holdsExclusiveAccess = false
        let openCalls = harness.openCalls
        let before = harness.snapshot()
        #expect(StoreOpenCoordinator(env: harness.environment()).needsExclusiveAccess())
        let error = try #require(harness.launchError())
        #expect(error.diagnostics.diagnosis == .storeBusy)
        #expect(harness.openCalls == openCalls)
        #expect(harness.snapshot() == before)
    }

    // MARK: - Work that needs the lock

    @Test func pendingMigration_isNotStarted() throws {
        try StoreOpenCoordinatorFailureTests.pendingHarness { try Self.expectBusy($0) }
    }

    @Test func unreadableState_isNotMigrated() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try Data("garbage".utf8).write(to: harness.stateURL)
            try Self.expectBusy(harness)
        }
    }

    /// The open would go on with the migration that the journal names.
    @Test func leftoverOpeningJournal_isNotOpened() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try harness.saveState(StoreState(journal: Self.journal(harness)))
            try Self.expectBusy(harness)
        }
    }

    @Test func killedMigration_isNotRestored() throws {
        try StoreOpenCoordinatorFailureTests.pendingHarness { harness in
            try StoreOpenCoordinatorFailureTests.prepareFailedMigration(harness)
            harness.currentDigest = "current"
            var state = try #require(harness.loadState())
            state.journal?.fromDigest = "not the digest of the live store"
            try harness.saveState(state)
            try #require(StoreOpenCoordinator(env: harness.environment()).wasKilledDuringMigration(try #require(state.journal)))
            try Self.expectBusy(harness)
        }
    }

    @Test(arguments: StoreOpenCoordinatorFailureTests.KillPoint.allCases, [true, false])
    func pendingRollback_isNotFinished(point: StoreOpenCoordinatorFailureTests.KillPoint, processWasKilled: Bool) throws {
        try StoreOpenCoordinatorFailureTests.pendingHarness { harness in
            try StoreOpenCoordinatorFailureTests.prepareFailedMigration(harness)
            try StoreOpenCoordinatorFailureTests.simulateKill(at: point, harness)
            var state = try #require(harness.loadState())
            state.journal?.processWasKilled = processWasKilled
            try harness.saveState(state)
            try Self.expectBusy(harness)
            #expect(!harness.gate.didRollBack, "The next attempt with the lock must be allowed to roll back")
        }
    }

    /// Cannot happen through `open()`, which refuses the journal before the open. The last check still
    /// stands in front of the files.
    @Test func failedOpen_isNotRolledBack() throws {
        try StoreOpenCoordinatorFailureTests.pendingHarness { harness in
            try StoreOpenCoordinatorFailureTests.prepareFailedMigration(harness)
            harness.holdsExclusiveAccess = false
            let state = try #require(harness.loadState())
            let before = harness.snapshot()
            let error = StoreOpenCoordinator(env: harness.environment()).openFailed(InjectedOpenError(), state: state)
            #expect(error.diagnostics.diagnosis == .storeBusy)
            #expect(harness.snapshot() == before)
        }
    }

    // MARK: - Ordinary launches

    private static func saveCurrentState(_ harness: StoreOpenHarness) throws {
        let digest = QuiescentStoreReader.digest(at: harness.storeURL)
        try harness.saveState(StoreState(schemaMarker: SchemaMarker(appSchema: "SchemaV7", fileDigest: digest)))
    }

    @Test func currentStore_opensWithoutTheLock() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try Self.saveCurrentState(harness)
            harness.holdsExclusiveAccess = false
            #expect(!StoreOpenCoordinator(env: harness.environment()).needsExclusiveAccess())
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
        }
    }

    @Test func noStore_needsNoLock() throws {
        try StoreOpenHarness.with { harness in
            #expect(!StoreOpenCoordinator(env: harness.environment()).needsExclusiveAccess())
        }
    }

    @Test(arguments: [FailureKind.migrationFailed, .outOfSpace])
    func failureMarker_needsTheLock(kind: FailureKind) throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try Self.saveCurrentState(harness)
            var state = try #require(harness.loadState())
            state.failure = StoreOpenCoordinatorTests.failure(kind, build: harness.build)
            try harness.saveState(state)
            #expect(StoreOpenCoordinator(env: harness.environment()).needsExclusiveAccess())
        }
    }

    // MARK: - A store that is gone

    /// The state file names a store, so a missing main file is no new installation. An open would create
    /// an empty store next to the backup.
    @Test(arguments: [true, false])
    func absentStore_withAJournalOrAFailureMarker_isNeverOpenedAsNew(hasJournal: Bool) throws {
        try StoreOpenHarness.with { harness in
            var state = StoreState()
            if hasJournal {
                state.journal = Self.journal(harness)
            } else {
                state.failure = StoreOpenCoordinatorTests.failure(.migrationFailed, build: StoreOpenCoordinatorTests.otherBuild)
            }
            try harness.saveState(state)
            let before = harness.snapshot()
            let error = try #require(harness.launchError())
            #expect(error.diagnostics.diagnosis == .unknown)
            #expect(error.diagnostics.blockedStep == .stateWithoutStore)
            #expect(harness.openCalls == 0)
            #expect(harness.snapshot() == before)
        }
    }
}
