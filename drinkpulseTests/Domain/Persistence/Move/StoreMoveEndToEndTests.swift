import Foundation
import SwiftData
import Synchronization
import Testing
@testable import drinkpulse

/// Whole launches over real stores: placement, move, migration and marker together. The lock is in
/// `StoreMoveEndToEndTests+Lock`.
@MainActor
struct StoreMoveEndToEndTests {

    static let ready = StoreReadyMarker(schema: "SchemaV7")

    // MARK: - The move

    /// Every earlier schema, and a store that an interrupted launch left without a state file.
    @Test(arguments: RecoveredCopyFixture.Seed.allCases)
    func test_launch_movesAndMigrates_whenAMigrationIsPending(seed: RecoveredCopyFixture.Seed) async throws {
        // What the same store holds after the migration without a move.
        let expected = try StoreFailureFixture.withTemporaryDirectory { folder in
            let url = folder.appending(path: "default.store")
            try autoreleasepool { try seed.write(to: url) }
            return try autoreleasepool {
                let container = try StoreBootstrap.openContainer(
                    schema: MigrationFixtures.liveSchema(), configuration: MigrationFixtures.liveConfiguration(at: url)
                )
                return try StoreRecords.take(from: container.mainContext)
            }
        }
        try await LaunchFixture.with { fixture in
            try fixture.seed(seed, at: fixture.location.oldStoreURL)
            let before = try MoveFixture.files(in: fixture.app)

            let launch = try await fixture.launch()
            #expect(launch.storeURL == fixture.location.storeURL)
            #expect(launch.drinks == 2)
            #expect(launch.wasLockFreeDuringOpen == false, "one hold for the move and the migration")
            if let uuids = seed.drinkUUIDs {
                #expect(launch.records == expected)
                #expect(Set(try #require(launch.records).snapshot.events.keys) == uuids)
            } else {
                // The first schema has no uuids, so the migration makes new ones each time.
                #expect(launch.records.map(Self.values) == Self.values(expected))
            }
            #expect(fixture.state(ofStore: fixture.location.storeURL)?.schemaMarker?.appSchema == "SchemaV7")
            #expect(fixture.state(ofStore: fixture.location.storeURL)?.journal == nil)
            #expect(fixture.marker == Self.ready)
            #expect(fixture.isLockFree())

            let after = try fixture.snapshot()
            for (name, data) in before { #expect(after["App/\(name)"] == data, "\(name) changed") }
            #expect(try fixture.names(in: fixture.app) == (before.keys + ["PreMigrationBackups"]).sorted())
            #expect(try fixture.names(in: fixture.backupRoot).count == 1)
            #expect(try fixture.names(in: fixture.group) == ["Store", "store-ready.json", "store.lock"])
        }
    }

    private static func values(_ records: StoreRecords) -> [EventValues] {
        records.snapshot.events.values.sorted { $0.consumptionDate < $1.consumptionDate }.map(\.values)
    }

    /// Without a pending migration the same hold of the lock covers the move only.
    @Test func test_launch_movesACurrentStore_withoutABackup() async throws {
        try await LaunchFixture.with { fixture in
            let old = try await Self.openOnceAtTheOldPlace(fixture)
            let launch = try await fixture.launch()
            #expect(launch.storeURL == fixture.location.storeURL)
            #expect(launch.records == old.records)
            #expect(fixture.marker == Self.ready)

            let next = try await fixture.launch()
            #expect(next.storeURL == fixture.location.storeURL)
            #expect(next.records == old.records)
        }
    }

    /// A store that this build already opened at the old place, so that nothing is pending.
    static func openOnceAtTheOldPlace(_ fixture: LaunchFixture) async throws -> LaunchFixture.Launch {
        try fixture.seed(.v7, at: fixture.location.oldStoreURL)
        let launch = try await fixture.launch(hasAppGroup: false)
        #expect(launch.storeURL == fixture.location.oldStoreURL)
        try FileManager.default.removeItem(at: fixture.backupRoot)
        return launch
    }

    /// The group is the truth from the move on, also while the rollback has its main file away. The old store
    /// would open without an error here, and the history would split in two.
    @Test func test_migrationFailsAfterTheMove_theRollbackStaysInTheGroup() async throws {
        try await LaunchFixture.with { fixture in
            let old = fixture.location.oldStoreURL
            try fixture.seed(.v6, at: old)
            let before = try E2EStore.bytes(of: old, includeShm: false)

            let failed = try await fixture.launch(plan: ThrowingDidMigratePlan.self)
            #expect(failed.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(failed.error?.storeURL == fixture.location.storeURL)
            #expect(!fixture.exists(fixture.location.storeURL))

            let restored = try await fixture.launch()
            #expect(restored.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(restored.openCalls == 0)
            #expect(fixture.exists(fixture.location.storeURL))

            let retried = try await fixture.launch(build: LaunchFixture.nextBuild)
            #expect(retried.storeURL == fixture.location.storeURL)
            #expect(retried.drinks == 2)
            #expect(try E2EStore.bytes(of: old, includeShm: false) == before)
        }
    }

    // MARK: - The old store for longer

    @Test func test_launch_keepsTheOldStore_whenItsMigrationFailed() async throws {
        try await LaunchFixture.with { fixture in
            let old = fixture.location.oldStoreURL
            try fixture.seed(.v6, at: old)
            let before = try E2EStore.bytes(of: old, includeShm: false)

            // No App Group, so the migration runs, and fails, at the old place.
            let failed = try await fixture.launch(plan: ThrowingDidMigratePlan.self, hasAppGroup: false)
            #expect(failed.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(!fixture.exists(old), "the main file waits in the recovery folder for the rollback")

            // The App Group is back, and the next launches still finish the work where it began.
            let restored = try await fixture.launch()
            #expect(restored.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(restored.openCalls == 0)
            #expect(try E2EStore.bytes(of: old, includeShm: false) == before)
            #expect(try fixture.names(in: fixture.group).isEmpty)

            let retried = try await fixture.launch(build: LaunchFixture.nextBuild)
            #expect(retried.storeURL == old)
            #expect(retried.drinks == 2)
            #expect(try fixture.names(in: fixture.group).isEmpty)

            let moved = try await fixture.launch(build: LaunchFixture.nextBuild)
            #expect(moved.storeURL == fixture.location.storeURL)
            #expect(moved.records == retried.records)
        }
    }

    @Test func test_nextLaunch_movesADrinkLoggedAfterAFailedMove() async throws {
        try await LaunchFixture.with { fixture in
            _ = try await Self.openOnceAtTheOldPlace(fixture)
            var atTheOldPlace: LaunchFixture.Launch?
            try await fixture.whileAWidgetReads {
                atTheOldPlace = try await fixture.launch(onOpened: fixture.addDrink)
            }
            #expect(atTheOldPlace?.storeURL == fixture.location.oldStoreURL)
            #expect(atTheOldPlace?.drinks == 3)

            let moved = try await fixture.launch()
            #expect(moved.storeURL == fixture.location.storeURL)
            #expect(moved.records == atTheOldPlace?.records)
        }
    }

    /// The first open of the process failed at the old place, so its container could still have files open.
    @Test func test_retryInTheSameProcess_doesNotMove() async throws {
        try await LaunchFixture.with { fixture in
            _ = try await Self.openOnceAtTheOldPlace(fixture)
            let gate = RollbackGate()
            gate.didAttemptOpen = true
            let launch = try await fixture.launch(gate: gate)
            #expect(launch.storeURL == fixture.location.oldStoreURL)
            #expect(try fixture.names(in: fixture.group).isEmpty)
        }
    }

    /// An attempt marks the process, also through the pipeline.
    @Test func test_open_marksTheProcess() async throws {
        try await LaunchFixture.with { fixture in
            let gate = RollbackGate()
            _ = try await fixture.launch(gate: gate)
            #expect(gate.didAttemptOpen)
        }
    }

    // MARK: - New installation

    @Test func test_newInstallation_createsTheStoreInTheGroup() async throws {
        try await LaunchFixture.with { fixture in
            // A remainder that a widget must not trust while the store is created.
            try StoreReadyMarker(schema: "SchemaV7").write(to: fixture.location.markerURL)
            let marker = fixture.location.markerURL
            let wasThereAtTheFirstChange = Mutex<Bool?>(nil)
            fixture.ops.makeDirectory = { url in
                wasThereAtTheFirstChange.withLock { $0 = FileManager.default.fileExists(atPath: marker.path) }
                try StoreFileOps.live.makeDirectory(url)
            }
            let first = try await fixture.launch(onOpened: fixture.addDrink)
            #expect(wasThereAtTheFirstChange.withLock { $0 } == false)
            #expect(first.storeURL == fixture.location.storeURL)
            #expect(first.drinks == 1)
            #expect(first.wasLockFreeDuringOpen == false)
            #expect(fixture.marker == Self.ready)
            #expect(try fixture.names(in: fixture.app).isEmpty)

            let second = try await fixture.launch()
            #expect(second.records == first.records)
            #expect(second.wasLockFreeDuringOpen == true)
            #expect(try fixture.names(in: fixture.app).isEmpty)
        }
    }

    // MARK: - Nothing may be opened

    @Test(arguments: [true, false])
    func test_lostStore_opensNothing_andCreatesNothing(hasAppGroup: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("receipt", to: fixture.location.receiptURL)
            let before = try fixture.snapshot()
            let launch = try await fixture.launch(hasAppGroup: hasAppGroup)
            #expect(launch.diagnosis == .unknown)
            #expect(launch.error?.storeURL == (hasAppGroup ? fixture.location.storeURL : nil))
            #expect(launch.openCalls == 0)
            #expect(try fixture.snapshot() == before)
        }
    }

    /// Without a receipt only the state file still says that there was a store.
    @Test func test_storeThatVanishedFromTheGroup_opensNeitherAnEmptyStore_norTheOldOne() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.location.oldStoreURL)
            let moved = try await fixture.launch()
            #expect(moved.storeURL == fixture.location.storeURL)
            for file in StoreBootstrap.storeFiles(of: fixture.location.storeURL) where fixture.exists(file) {
                try FileManager.default.removeItem(at: file)
            }
            let before = try fixture.snapshot()
            let launch = try await fixture.launch()
            #expect(launch.diagnosis == .unknown)
            #expect(launch.error?.storeURL == fixture.location.storeURL)
            #expect(launch.openCalls == 0)
            #expect(try fixture.snapshot() == before)
            #expect(fixture.isLockFree())
        }
    }

    /// iOS can start the app in the background after an update, before the iPhone was unlocked.
    @Test func test_lockedIPhone_touchesNothing_andTheLaunchAfterUnlockingMoves() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.location.oldStoreURL)
            let before = try fixture.snapshot()
            let gate = RollbackGate()
            fixture.protectedData = FakeProtectedData(available: false)
            let locked = try await fixture.launch(gate: gate)
            #expect(locked.diagnosis == .locked)
            #expect(try fixture.snapshot() == before)
            #expect(!fixture.exists(fixture.location.lockURL))

            fixture.protectedData = FakeProtectedData(available: true)
            let unlocked = try await fixture.launch(gate: gate)
            #expect(unlocked.storeURL == fixture.location.storeURL)
            #expect(unlocked.drinks == 2)
        }
    }

    @Test func test_folderNotCreated_isUnknown_andTheLockIsFree() async throws {
        struct Injected: Error {}
        try await LaunchFixture.with { fixture in
            fixture.ops.makeDirectory = { _ in throw Injected() }
            let launch = try await fixture.launch()
            #expect(launch.diagnosis == .unknown)
            #expect(launch.openCalls == 0)
            #expect(fixture.isLockFree())
        }
    }
}
