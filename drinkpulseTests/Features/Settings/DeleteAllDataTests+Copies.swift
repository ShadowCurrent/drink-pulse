import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 15-05 Task 1: the copies and backups outside the store, and the work on them that a delete
/// has to wait for (REC-14).
extension DeleteAllDataTests {

    typealias Harness = RecoveredDataHarness

    // MARK: - Real files

    @Test func run_removesEverything_onRealFiles() async throws {
        let live = Folders()
        defer { live.remove() }
        try FileManager.default.createDirectory(at: live.directory, withIntermediateDirectories: true)
        let storeURL = live.directory.appendingPathComponent("default.store")
        let schema = MigrationFixtures.liveSchema()
        let configuration = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
        let fx = try makeFixture(
            in: try StoreBootstrap.makeTestContainer(schema: schema, configuration: configuration)
        )
        defer { fx.folders.remove() }
        fx.context.insert(UserProfile(bodyWeightKg: 60, biologicalSex: .male))
        try fx.context.save()
        #expect(try counts(in: fx.container) == Counts(events: 2, templates: 1, profiles: 2))

        let outcome = await fx.run()

        #expect(outcome == Self.complete)
        #expect(try counts(in: fx.container) == Counts())
        #expect(!fx.folders.exists(fx.folders.recovery))
        #expect(!fx.folders.exists(fx.folders.backup))
        #expect(fx.folders.temporaryNames.isEmpty)
        #expect(live.exists(storeURL), "The live store stays")
        #expect(live.exists(StoreStateFile.url(forStore: storeURL)), "So does its state file")
        let next = try StoreBootstrap.makeTestContainer(schema: schema, configuration: configuration)
        #expect(try counts(in: next) == Counts(), "The next launch opens the empty store")
    }

    // MARK: - Order and leftovers

    /// A process that ends between the two steps then still starts with onboarding.
    @Test func run_callsTheFlagBeforeTheFolders() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }

        await fx.run()

        #expect(fx.flag.count == 1)
        #expect(fx.flag.recoveryExisted)
        #expect(fx.flag.backupExisted)
        #expect(!fx.folders.exists(fx.folders.recovery))
    }

    /// The folder of one copy without write permission, so its files cannot be removed.
    enum Locked: String, CaseIterable, Sendable {
        case recovery = "RecoveredStores/copy"
        case backup = "PreMigrationBackups/SchemaV4"
        case scratch = "tmp/RecoveredStoreScratch-1"
    }

    private func setPermission(_ value: Int, of folder: Locked, in fx: Fixture) throws {
        try FileManager.default.setAttributes(
            [.posixPermissions: value], ofItemAtPath: fx.folders.directory.appendingPathComponent(folder.rawValue).path
        )
    }

    @Test(arguments: Locked.allCases)
    func run_reportsCopiesRemain_whenAFolderCannotBeRemoved(_ folder: Locked) async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        try setPermission(0o555, of: folder, in: fx)

        let outcome = await fx.run()

        #expect(outcome == .deleted(healthRemovalIncomplete: false, copiesRemain: true))
        #expect(try counts(in: fx.container) == Counts())
        #expect(fx.flag.count == 1)
        #expect(fx.folders.exists(fx.folders.recovery) == (folder == .recovery), "One failure does not keep the others")
        #expect(fx.folders.exists(fx.folders.backup) == (folder == .backup))
        #expect(fx.folders.temporaryNames == (folder == .scratch ? ["RecoveredStoreScratch-1"] : []))
    }

    @Test func run_reportsHealthAndCopies_whenBothRemain() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        fx.store.status = .denied
        try setPermission(0o555, of: .recovery, in: fx)

        #expect(await fx.run() == .deleted(healthRemovalIncomplete: true, copiesRemain: true))
    }

    @Test(arguments: Locked.allCases)
    func run_removesTheRest_onTheSecondRun(_ folder: Locked) async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        try setPermission(0o555, of: folder, in: fx)
        #expect(await fx.run() == .deleted(healthRemovalIncomplete: false, copiesRemain: true))
        try setPermission(0o755, of: folder, in: fx)

        #expect(await fx.run() == Self.complete)

        #expect(!fx.folders.exists(fx.folders.recovery))
        #expect(!fx.folders.exists(fx.folders.backup))
        #expect(fx.folders.temporaryNames.isEmpty)
    }

    // MARK: - Work on the copies

    /// The delete as Settings runs it, on the store and the copies of `harness`.
    private func delete(_ harness: Harness, healthService: HealthService? = nil) async -> DeleteAllData.Outcome {
        await DeleteAllData.run(
            .everything, in: harness.context, healthService: healthService, recoveryRoot: harness.fixture.root,
            backupRoot: harness.fixture.root.deletingLastPathComponent().appendingPathComponent("PreMigrationBackups"),
            tempRoot: harness.fixture.scratchRoot, removeOldStore: { true },
            suspendRecovery: harness.model.suspend, resetOnboarding: {}
        )
    }

    @Test func run_waitsForARunningRead() async throws {
        let copies = [Harness.newest: RecoveredDataModelTests.twoDrinks, Harness.oldest: RecoveredDataModelTests.twoDrinks]
        try await Harness.with(copies) { harness in
            RecoveredDataModelTests.insertDrink(1, into: harness.context)
            try harness.context.save()
            harness.gate.close()
            let start = Task { await harness.model.start() }
            for _ in 0..<400 where harness.reads.isEmpty { try await Task.sleep(for: .milliseconds(5)) }
            let running = Task { await delete(harness) }
            try await Task.sleep(for: .milliseconds(100))
            #expect(harness.savedDrinkCount == 1, "Nothing is deleted while a copy is read")
            #expect(harness.fixture.catalog.entries().count == 2)

            harness.gate.open()
            #expect(await running.value == Self.complete)
            await start.value
            #expect(harness.reads == ["begin \(Harness.newest)", "end \(Harness.newest)"], "The waiting read never starts")
            #expect(harness.savedDrinkCount == 0)
            #expect(harness.fixture.catalog.entries().isEmpty)
            #expect(try harness.fixture.names(in: harness.fixture.scratchRoot).isEmpty)
        }
    }

    /// The restore has been tapped and has not written yet: its drinks must not come after the delete.
    @Test func run_waitsForARunningRestore() async throws {
        try await Harness.opened(RecoveredDataModelTests.twoDrinks) { harness in
            let restore = harness.model.restore(Harness.newest, in: harness.context)
            #expect(harness.copy?.activity == .restoring)

            #expect(await delete(harness) == Self.complete)

            await restore?.value
            #expect(harness.savedDrinkCount == 0, "No drink of the copy appears after the delete")
        }
    }

    /// A write that goes on after the removal would leave samples that nobody reports.
    @Test func run_leavesNoSample_ofAHealthWriteThatWasRunning() async throws {
        let store = FakeHealthStore()
        let service = HealthService(store: store)
        let drinks = (1...20).map { MergePlanTests.drink($0, at: MergePlanTests.date.addingTimeInterval(Double($0) * 3_600)) }
        try await Harness.opened(MergePlanTests.records(drinks)) { harness in
            await harness.model.restore(Harness.newest, in: harness.context, health: service, isHealthEnabled: true)?.value
            let write = harness.model.addToHealth(Harness.newest, in: harness.context, using: service)
            for _ in 0..<10_000 where store.saveCount == 0 { await Task.yield() }

            #expect(await delete(harness, healthService: service) == Self.complete)

            await write?.value
            #expect(store.samplesByEvent.isEmpty)
            #expect(store.saveCount < 20, "The write ends early, the delete does not wait for all of it")
            #expect(harness.savedDrinkCount == 0)
        }
    }
}
