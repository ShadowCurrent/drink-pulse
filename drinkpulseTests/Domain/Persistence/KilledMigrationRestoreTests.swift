import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// ADR 0021, coordinator part: a process killed inside a migration leaves an `opening` journal and a
/// store between two schemas. The next launch restores the backup and migrates again. Real files,
/// synthetic drinks.
@MainActor
struct KilledMigrationRestoreTests {

    private static let build = StoreOpenCoordinatorEndToEndTests.buildA
    private static let nextBuild = StoreOpenCoordinatorEndToEndTests.buildB

    private struct CopyError: Error {}

    private func withKilledImage(
        plan: any SchemaMigrationPlan.Type = KilledFirstMigrationPlan.self,
        seed: (URL) throws -> Void = { _ = try MigrationFixtures.seedV1Store(at: $0) },
        _ body: (E2EStore) throws -> Void
    ) throws {
        try E2EStore.with { store in
            try seed(store.storeURL)
            _ = store.launch(plan: plan, build: Self.build)
            let image = E2EStore(
                directory: store.directory.appendingPathComponent(KilledProcessImage.folderName, isDirectory: true)
            )
            try #require(image.loadState()?.journal?.phase == .opening)
            try body(image)
        }
    }

    /// Distinct uuids of the drinks a launch with the shipped plan opens; nil when it failed.
    private func openedUUIDs(_ store: E2EStore, build: BuildIdentity = Self.build) -> Int? {
        var uuids: Int?
        store.onOpened = { uuids = Set(try $0.mainContext.fetch(FetchDescriptor<ConsumptionEvent>()).map(\.uuid)).count }
        defer { store.onOpened = { _ in } }
        _ = store.launch(plan: MigrationPlan.self, build: build)
        return uuids
    }

    // MARK: - The restore

    @Test func killedStep_isRepeatedFromTheBackup_andLeavesACleanState() throws {
        try withKilledImage { image in
            let backup = try E2EStore.bytes(of: image.backupMain, includeShm: false)
            #expect(openedUUIDs(image) == 2)

            let state = try #require(image.loadState())
            #expect(state.journal == nil)
            #expect(state.failure == nil)
            #expect(state.schemaMarker?.appSchema == "SchemaV5")
            #expect(try E2EStore.bytes(of: image.backupMain, includeShm: false) == backup, "the backup changed")
            #expect(image.folders(in: image.recoveryRoot).count == 1, "the half-migrated files are not kept")
        }
    }

    @Test func killedSecondStep_fillsTheCreationDateOfEveryDrink() throws {
        try withKilledImage(
            plan: KilledSecondMigrationPlan.self, seed: { _ = try MigrationFixtures.seedV2Store(at: $0) }
        ) { image in
            var dates: [(created: Date, consumed: Date)] = []
            image.onOpened = {
                dates = try $0.mainContext.fetch(FetchDescriptor<ConsumptionEvent>()).map { ($0.creationDate, $0.consumptionDate) }
            }
            _ = image.launch(plan: MigrationPlan.self, build: Self.build)
            #expect(dates.count == 2)
            #expect(dates.allSatisfy { $0.created == $0.consumed })
        }
    }

    // MARK: - Killed again, or a restore that fails

    @Test func killedDuringTheRestore_nextLaunchFinishesIt_andOpens() throws {
        try withKilledImage { image in
            let name = "kill-evidence"
            var state = try #require(image.loadState())
            state.journal?.phase = .rollingBack(evidenceFolderName: name)
            state.journal?.processWasKilled = true
            try image.saveState(state)
            let evidence = image.recoveryRoot.appendingPathComponent(name, isDirectory: true)
            try FileManager.default.createDirectory(at: evidence, withIntermediateDirectories: true)
            try FileManager.default.moveItem(
                at: image.storeURL, to: evidence.appendingPathComponent(image.storeURL.lastPathComponent)
            )

            #expect(openedUUIDs(image) == 2)
            #expect(image.loadState()?.failure == nil)
        }
    }

    @Test func restoreFails_isReported_andTheNextLaunchTriesAgain() throws {
        try withKilledImage { image in
            image.ops.copy = { _, _ in throw CopyError() }
            let failed = image.launch(plan: MigrationPlan.self, build: Self.build)
            #expect(failed.openCalls == 0)
            #expect(failed.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(FileManager.default.fileExists(atPath: image.storeURL.path), "the live files are gone")

            image.ops = .live
            #expect(openedUUIDs(image) == 2)
            #expect(image.loadState()?.failure == nil)
        }
    }

    // MARK: - When nothing may be restored

    /// The migration completed and only the save of the state failed: drinks logged since then are
    /// in the live store and not in the backup.
    @Test func completedMigration_withALeftoverJournal_keepsNewDrinks() throws {
        try keepsNewDrinks(nextBuild: Self.build)
    }

    /// Another build may have another current schema, so it cannot tell a completed store apart.
    @Test func leftoverJournalOfAnotherBuild_keepsNewDrinks() throws {
        try keepsNewDrinks(nextBuild: Self.nextBuild)
    }

    private func keepsNewDrinks(nextBuild: BuildIdentity) throws {
        try E2EStore.with { store in
            _ = try MigrationFixtures.seedV1Store(at: store.storeURL)
            var journalState: StoreState?
            store.aroundOpen = { open in
                journalState = store.loadState()
                return try open()
            }
            store.onOpened = { container in
                container.mainContext.insert(ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺"))
                try container.mainContext.save()
            }
            _ = store.launch(plan: MigrationPlan.self, build: Self.build)
            try store.saveState(try #require(journalState))
            store.onOpened = { _ in }

            #expect(store.launch(plan: MigrationPlan.self, build: nextBuild).eventCount == 3)
            #expect(store.folders(in: store.recoveryRoot).isEmpty)
        }
    }

    @Test func halfMigratedStore_ofAnotherBuild_isNotMoved() throws {
        try withKilledImage { image in
            #expect(image.launch(plan: MigrationPlan.self, build: Self.nextBuild).eventCount == 2)
            #expect(image.folders(in: image.recoveryRoot).isEmpty)
        }
    }

    /// A container of this process may still hold the files open (14-04 final review, I2).
    @Test func secondOpenInOneProcess_movesNoFile() throws {
        try withKilledImage { image in
            let gate = RollbackGate()
            gate.didAttemptOpen = true
            image.sharedGate = gate
            #expect(image.launch(plan: MigrationPlan.self, build: Self.build).eventCount == 2)
            #expect(image.folders(in: image.recoveryRoot).isEmpty)
        }
    }

    @Test func missingBackup_opensTheStoreAsItIs() throws {
        try withKilledImage { image in
            try FileManager.default.removeItem(at: image.backupRoot)
            #expect(image.launch(plan: MigrationPlan.self, build: Self.build).eventCount == 2)
            #expect(image.folders(in: image.recoveryRoot).isEmpty)
        }
    }

    @Test func stateCannotBeSaved_stopsBeforeAnyFileIsMoved() throws {
        try StoreOpenHarness.with { harness in
            try harness.seed()
            harness.currentDigest = "current"
            let backup = harness.backupRoot.appendingPathComponent("SchemaV4", isDirectory: true)
            try FileManager.default.createDirectory(at: backup, withIntermediateDirectories: true)
            try FileManager.default.copyItem(
                at: harness.storeURL, to: backup.appendingPathComponent(harness.storeURL.lastPathComponent)
            )
            try harness.saveState(StoreState(journal: MigrationJournal(
                phase: .opening, fromSchema: "SchemaV4", fromDigest: "old", build: harness.build, backupFolderName: "SchemaV4"
            )))
            harness.failStateWrites = true
            let before = harness.snapshot()

            #expect(harness.launchError()?.diagnostics.diagnosis == .unknown)
            #expect(harness.openCalls == 0)
            #expect(harness.snapshot() == before)
        }
    }
}
