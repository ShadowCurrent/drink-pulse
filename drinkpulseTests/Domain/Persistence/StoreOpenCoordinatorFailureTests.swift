import Foundation
import Testing
@testable import drinkpulse

/// Plan 14-04 Task 2: a failed open with an active journal is decided by comparing the live set
/// with the verified backup, never by the thrown error (REC-02, REC-05, Pitfall 2). Resume and
/// kill simulation live in `StoreOpenCoordinatorFailureTests+Resume`.
@MainActor
struct StoreOpenCoordinatorFailureTests {

    /// A seeded store with a marker from an older schema, so the launch backs up into
    /// `SchemaV4` and journals before the open.
    static func pendingHarness(_ body: (StoreOpenHarness) throws -> Void) throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            try harness.saveState(StoreState(schemaMarker: SchemaMarker(appSchema: "SchemaV4", fileDigest: "old")))
            try body(harness)
        }
    }

    static func backupMain(_ harness: StoreOpenHarness) -> URL {
        harness.backupRoot.appendingPathComponent("SchemaV4").appendingPathComponent(harness.storeURL.lastPathComponent)
    }

    /// The next process: a fresh rollback gate, so a pending restore runs.
    static func relaunch(_ harness: StoreOpenHarness) -> StartupError? {
        harness.gate = RollbackGate()
        harness.openBehavior = .real
        return harness.launchError()
    }

    static func liveMatchesBackup(_ harness: StoreOpenHarness) throws -> Bool {
        try Data(contentsOf: harness.storeURL) == Data(contentsOf: backupMain(harness))
    }

    // MARK: - Live set unchanged

    @Test func unchanged_unknownDataStoreSchema_reportsVersion_clearsJournal_andWritesNoMarker() throws {
        try StoreOpenHarness.with { harness in
            _ = try StoreFailureFixture.make(.storeNewerThanApp, in: harness.directory)
            let before = try StoreOpenFailureTests.storeBytes(of: harness.storeURL)
            let error = try #require(harness.launchError())
            #expect(error.diagnostics.diagnosis == .cannotOpenWithThisVersion(.unknownDataStoreSchema))
            #expect(harness.stateSeenByOpen.first??.journal != nil)
            #expect(harness.loadState()?.journal == nil)
            #expect(harness.loadState()?.failure == nil)
            #expect(!harness.exists(harness.recoveryRoot))
            #expect(try StoreOpenFailureTests.storeBytes(of: harness.storeURL) == before)
        }
    }

    @Test func unchanged_otherError_writesMigrationFailedMarker_withoutEvidence() throws {
        try Self.pendingHarness { harness in
            harness.openBehavior = .fail
            let before = try StoreOpenFailureTests.storeBytes(of: harness.storeURL)
            let error = try #require(harness.launchError())
            #expect(error.diagnostics.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            let state = try #require(harness.loadState())
            #expect(state.journal == nil)
            #expect(state.failure?.kind == .migrationFailed)
            #expect(state.failure?.build == harness.build)
            #expect(state.failure?.evidenceFolderName == nil)
            #expect(!harness.exists(harness.recoveryRoot))
            #expect(try StoreOpenFailureTests.storeBytes(of: harness.storeURL) == before)
        }
    }

    @Test func unchanged_spaceBelowBoundAfterOpen_writesOutOfSpaceMarker() throws {
        try Self.pendingHarness { harness in
            harness.openBehavior = .fail
            harness.availableAfterOpen = 1_000_000
            let error = try #require(harness.launchError())
            guard case .lowSpace = error.variant else { Issue.record("expected lowSpace, got \(error.variant)"); return }
            #expect(harness.loadState()?.failure?.kind == .outOfSpace)
            #expect(!harness.exists(harness.recoveryRoot))
        }
    }

    // MARK: - Live set changed (rollback)

    @Test func changed_rollsBack_keepsEvidence_restoresBackup_andBlocksTheBuild() throws {
        try Self.pendingHarness { harness in
            harness.openBehavior = .mutateThenFail
            let phases = PhaseRecorder(stateURL: harness.stateURL)
            let live = StoreFileOps.live
            let liveDirectory = harness.directory.standardizedFileURL
            harness.ops.move = { from, to in
                // Only moves of live store files; the backup swap also moves a folder.
                if from.deletingLastPathComponent().standardizedFileURL == liveDirectory { phases.record() }
                try live.move(from, to)
            }
            let error = try #require(harness.launchError())

            #expect(error.diagnostics.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(!error.allowsManualRetry)
            guard case .rollingBack(let name) = phases.first else { Issue.record("no rollingBack journal before the first move"); return }
            #expect(harness.folders(in: harness.recoveryRoot) == [name])
            let evidence = harness.recoveryRoot.appendingPathComponent(name)
            #expect(RecoveryManifest.read(in: evidence) == RecoveryManifest(kind: .evidence, createdBuild: harness.build))
            #expect(harness.exists(evidence.appendingPathComponent(harness.storeURL.lastPathComponent)))
            // Final review I2: the failed container may still hold SQLite handles that delete the
            // live `-wal` by name on close, so this process only moves; the restore waits.
            #expect(!harness.exists(harness.storeURL))
            #expect(harness.loadState()?.journal?.phase == .rollingBack(evidenceFolderName: name))
            let marker = FailureMarker(kind: .migrationFailed, build: harness.build, evidenceFolderName: name, outOfSpaceRetriesUsed: 0)
            #expect(harness.loadState()?.failure == marker)

            let next = try #require(Self.relaunch(harness))
            #expect(next.diagnostics.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(try Self.liveMatchesBackup(harness))
            #expect(harness.folders(in: harness.recoveryRoot) == [name])
            let state = try #require(harness.loadState())
            #expect(state.journal == nil)
            #expect(state.failure == marker)
        }
    }

    @Test func changed_spaceBelowBoundAfterRollback_writesOutOfSpaceMarker() throws {
        try Self.pendingHarness { harness in
            harness.openBehavior = .mutateThenFail
            harness.availableAfterOpen = 1_000_000
            let error = try #require(harness.launchError())
            guard case .lowSpace = error.variant else { Issue.record("expected lowSpace, got \(error.variant)"); return }
            #expect(harness.loadState()?.failure?.kind == .outOfSpace)
            guard case .lowSpace = Self.relaunch(harness)?.variant else { Issue.record("expected lowSpace after restore"); return }
            #expect(harness.loadState()?.failure?.kind == .outOfSpace)
            #expect(try Self.liveMatchesBackup(harness))
        }
    }

    @Test func changed_removesPreviousEvidence_andKeepsManifestlessFolder() throws {
        try Self.pendingHarness { harness in
            let old = harness.recoveryRoot.appendingPathComponent("old-evidence", isDirectory: true)
            let legacy = harness.recoveryRoot.appendingPathComponent("legacy", isDirectory: true)
            for folder in [old, legacy] {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            }
            try RecoveryManifest(kind: .evidence, createdBuild: harness.build).write(to: old)
            harness.openBehavior = .mutateThenFail
            _ = harness.launchError()
            let folders = harness.folders(in: harness.recoveryRoot)
            #expect(folders.count == 2)
            #expect(folders.contains("legacy"))
            #expect(!folders.contains("old-evidence"))
        }
    }

    @Test func changed_restoreCopyFails_returnsFailedFilesToLive_andKeepsManifest() throws {
        try Self.pendingHarness { harness in
            harness.openBehavior = .mutateThenFail
            _ = harness.launchError() // moves the failed set; the restore runs in the next process
            let liveDirectory = harness.directory.standardizedFileURL
            let live = StoreFileOps.live
            harness.ops.copy = { from, to in
                if to.deletingLastPathComponent().standardizedFileURL == liveDirectory { throw InjectedOpenError() }
                try live.copy(from, to)
            }
            let error = try #require(Self.relaunch(harness))
            #expect(error.diagnostics.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(harness.exists(harness.storeURL))
            #expect(try !Self.liveMatchesBackup(harness)) // the failed (mutated) file is back
            let name = try #require(harness.folders(in: harness.recoveryRoot).first)
            let evidence = harness.recoveryRoot.appendingPathComponent(name)
            #expect(harness.exists(evidence.appendingPathComponent(RecoveryManifest.fileName)))
            #expect(harness.loadState()?.failure?.kind == .migrationFailed)
            #expect(harness.loadState()?.journal?.phase == .rollingBack(evidenceFolderName: name))
        }
    }

    // MARK: - Guards

    @Test func journalActive_protectedDataGone_reportsLocked_keepsJournal_movesNothing() throws {
        try Self.pendingHarness { harness in
            harness.openBehavior = .mutateThenFail
            harness.protectedData = [true, false]
            #expect(harness.launchError()?.variant == .deviceLocked)
            #expect(harness.loadState()?.journal?.phase == .opening)
            #expect(!harness.exists(harness.recoveryRoot))
        }
    }

    @Test func leftoverJournal_migrationAlreadyCompleted_neverRollsBack() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            harness.currentDigest = QuiescentStoreReader.digest(at: harness.storeURL)
            try harness.saveState(StoreState(
                schemaMarker: SchemaMarker(appSchema: "SchemaV4", fileDigest: "old"),
                journal: MigrationJournal(phase: .opening, fromSchema: "SchemaV4", fromDigest: "old",
                                          build: harness.build, backupFolderName: "SchemaV4")
            ))
            harness.openBehavior = .fail
            let before = try StoreOpenFailureTests.storeBytes(of: harness.storeURL)
            #expect(harness.launchError()?.variant == .unknown)
            #expect(harness.loadState()?.journal == nil)
            #expect(harness.loadState()?.failure == nil)
            #expect(!harness.exists(harness.recoveryRoot))
            #expect(try StoreOpenFailureTests.storeBytes(of: harness.storeURL) == before)
            // Final review I1: the marker now names the current schema, so the next launch does
            // not back up the migrated store over the pre-migration backup.
            #expect(harness.loadState()?.schemaMarker?.appSchema == "SchemaV5")
            harness.openBehavior = .real
            guard case .success = harness.launch() else { Issue.record("reopen failed"); return }
            #expect(!harness.exists(harness.backupRoot))
        }
    }

    /// Plan 14-05: a custom last stage's `didMigrate` runs after the metadata names the new schema,
    /// so a throw there must be rolled back, not taken for a completed migration.
    @Test func customLastStage_liveDigestMatchesCurrent_stillRollsBack() throws {
        try Self.pendingHarness { harness in
            harness.lastStageIsCustom = true
            harness.currentDigest = QuiescentStoreReader.digest(at: harness.storeURL)
            harness.openBehavior = .mutateThenFail
            let error = try #require(harness.launchError())
            #expect(error.diagnostics.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(harness.folders(in: harness.recoveryRoot).count == 1)
            #expect(harness.loadState()?.failure?.kind == .migrationFailed)
        }
    }

    @Test func secondFailureInSameProcess_doesNotRestructureAgain() throws {
        try Self.pendingHarness { harness in
            harness.openBehavior = .mutateThenFail
            _ = harness.launchError()
            let folders = harness.folders(in: harness.recoveryRoot)
            let journal = harness.loadState()?.journal
            _ = harness.launchError() // same process: the harness keeps its gate
            #expect(harness.folders(in: harness.recoveryRoot) == folders)
            #expect(harness.loadState()?.journal == journal)
            #expect(!harness.exists(harness.storeURL))
        }
    }
}

/// Records the journal phase on disk at the first move of a live store file.
final class PhaseRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private let stateURL: URL
    private var phase: JournalPhase??

    init(stateURL: URL) { self.stateURL = stateURL }

    var first: JournalPhase? { lock.withLock { phase ?? nil } }

    func record() {
        lock.withLock {
            guard phase == nil else { return }
            if case .loaded(let state) = StoreStateFile.load(at: stateURL) {
                phase = .some(state.journal?.phase)
            } else {
                phase = .some(nil)
            }
        }
    }
}
