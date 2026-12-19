import Foundation
import Testing
@testable import drinkpulse

/// Plan 14-04 Task 2, edge REC-05/concurrency: a process killed at each rollback step leaves a
/// state the next launch finishes exactly once. Each kill point is rebuilt on disk as the killed
/// process would leave it (a throwing seam would run the in-process cleanup a kill never runs),
/// then a fresh coordinator with a fresh rollback gate (a new process) launches.
extension StoreOpenCoordinatorFailureTests {

    enum KillPoint: String, CaseIterable, Sendable {
        case afterRollingBackSave, afterMainMovedOnly, afterEvidenceMove, afterPartialRestore, afterRestoreCopy
    }

    static let evidenceName = "kill-evidence"

    /// Leaves a mutated live store with an `.opening` journal and the `SchemaV4` backup: the
    /// state right before the rollback starts. A used gate makes that launch skip the rollback.
    static func prepareFailedMigration(_ harness: StoreOpenHarness) throws {
        harness.openBehavior = .mutateThenFail
        harness.gate.didRollBack = true
        _ = harness.launchError()
        harness.gate = RollbackGate()
        harness.openBehavior = .real
    }

    static func simulateKill(at point: KillPoint, _ harness: StoreOpenHarness) throws {
        var state = try #require(harness.loadState())
        state.journal?.phase = .rollingBack(evidenceFolderName: evidenceName)
        try harness.saveState(state)
        guard point != .afterRollingBackSave else { return }

        let evidence = harness.recoveryRoot.appendingPathComponent(evidenceName, isDirectory: true)
        try FileManager.default.createDirectory(at: evidence, withIntermediateDirectories: true)
        let moved = point == .afterMainMovedOnly ? [harness.storeURL] : harness.set.allURLs
        for url in moved where harness.exists(url) {
            try FileManager.default.moveItem(at: url, to: evidence.appendingPathComponent(url.lastPathComponent))
        }
        guard point == .afterRestoreCopy || point == .afterPartialRestore else { return }

        try RecoveryManifest(kind: .evidence, createdBuild: harness.build).write(to: evidence)
        let backup = harness.backupRoot.appendingPathComponent("SchemaV4")
        // A partial restore copied the main file only (the kill hit before the sidecars).
        let restored = point == .afterPartialRestore ? [harness.storeURL] : harness.set.allURLs
        for url in restored {
            let source = backup.appendingPathComponent(url.lastPathComponent)
            if harness.exists(source) { try FileManager.default.copyItem(at: source, to: url) }
        }
    }

    @Test(arguments: KillPoint.allCases)
    func killDuringRollback_nextLaunchFinishesItExactlyOnce(point: KillPoint) throws {
        try Self.pendingHarness { harness in
            try Self.prepareFailedMigration(harness)
            #expect(try !Self.liveMatchesBackup(harness))
            let failedNames = harness.set.allURLs.filter(harness.exists).map(\.lastPathComponent)
            try Self.simulateKill(at: point, harness)

            let error = try #require(harness.launchError())
            #expect(error.diagnostics.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(try Self.liveMatchesBackup(harness))
            #expect(harness.folders(in: harness.recoveryRoot) == [Self.evidenceName])
            let evidence = harness.recoveryRoot.appendingPathComponent(Self.evidenceName)
            #expect(harness.exists(evidence.appendingPathComponent(harness.storeURL.lastPathComponent)))
            #expect(RecoveryManifest.read(in: evidence).kind == .evidence)
            for name in failedNames {
                #expect(harness.exists(evidence.appendingPathComponent(name)), "failed \(name) kept as evidence")
            }
            #expect(harness.loadState()?.journal == nil)
            #expect(harness.loadState()?.failure?.evidenceFolderName == Self.evidenceName)

            // A further launch of the same build is blocked and touches nothing.
            harness.gate = RollbackGate()
            let snapshot = harness.snapshot()
            _ = harness.launchError()
            #expect(harness.snapshot() == snapshot)
        }
    }

    // MARK: - Unreadable state file (14-VERIFICATION W3)

    /// The rollback was killed between the evidence move and the restore, and the state file that
    /// names it cannot be read: the app must not open an empty store as if nothing happened.
    @Test func unreadableState_absentStore_withBackup_isBlocked_andTouchesNothing() throws {
        try Self.pendingHarness { harness in
            try Self.prepareFailedMigration(harness)
            try Self.simulateKill(at: .afterEvidenceMove, harness)
            try Data("garbage".utf8).write(to: harness.stateURL)
            let openCalls = harness.openCalls
            let snapshot = harness.snapshot()

            let error = try #require(harness.launchError())
            #expect(error.diagnostics.diagnosis == .unknown)
            #expect(harness.openCalls == openCalls)
            #expect(harness.snapshot() == snapshot)
        }
    }

    /// The restore was killed half way, so the older backup is the only complete copy: an
    /// unreadable state file is never permission to delete it (owner decision 2026-12-19).
    @Test func unreadableState_storePresent_keepsTheOlderBackup() throws {
        try Self.pendingHarness { harness in
            try Self.prepareFailedMigration(harness)
            try Self.simulateKill(at: .afterPartialRestore, harness)
            try Data("garbage".utf8).write(to: harness.stateURL)
            let older = harness.snapshot().filter { $0.key.contains("/SchemaV4/") }
            #expect(!older.isEmpty)

            _ = harness.launch()
            #expect(harness.snapshot().filter { $0.key.contains("/SchemaV4/") } == older)
            #expect(harness.loadState() != nil)
        }
    }

    @Test func unreadableState_absentStore_withoutAnyCopy_opensAFreshStore() throws {
        try StoreOpenHarness.with { harness in
            try Data("garbage".utf8).write(to: harness.stateURL)
            guard case .success = harness.launch() else { Issue.record("open failed"); return }
            #expect(harness.loadState()?.schemaMarker != nil)
        }
    }
}
