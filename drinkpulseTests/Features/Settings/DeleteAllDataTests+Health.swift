import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Review of phase 15: samples that are written while Delete All Data removes the others, and the
/// backup files of an older build.
extension DeleteAllDataTests {

    private func delete(_ fx: Fixture, service: HealthService) async -> DeleteAllData.Outcome {
        await DeleteAllData.run(
            .everything, in: fx.context, healthService: service, recoveryRoot: fx.folders.recovery,
            backupRoot: fx.folders.backup, tempRoot: fx.folders.temp, removeOldStore: { true },
            suspendRecovery: {}, resetOnboarding: {}
        )
    }

    /// The Health switch in Settings writes the old drinks, newest first here, and the removal goes
    /// the other way.
    @Test func run_leavesNoSample_ofABackfillThatWasRunning() async throws {
        let fx = try makeFixture(eventCount: 40)
        defer { fx.folders.remove() }
        let store = FakeHealthStore()
        let service = HealthService(store: SlowHealthStore(wrapped: store))
        let order = try fx.context.fetch(FetchDescriptor<ConsumptionEvent>())
        let backfill = Task { await service.backfill(order.reversed()) }
        for _ in 0..<10_000 where store.saveCount == 0 { await Task.yield() }

        #expect(await delete(fx, service: service) == Self.complete)

        await backfill.value
        #expect(store.samplesByEvent.isEmpty)
        #expect(try counts(in: fx.container).events == 0)
    }

    /// A reminder or a widget could add a drink during a long removal.
    @Test func run_leavesNoSample_ofADrinkLoggedDuringTheRemoval() async throws {
        let fx = try makeFixture(eventCount: 10)
        defer { fx.folders.remove() }
        let slow = SlowHealthStore(wrapped: fx.store)
        let service = HealthService(store: slow)
        var write: Task<Void, Never>?
        slow.onFirstDelete = {
            let drink = ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺")
            fx.context.insert(drink)
            write = Task { await service.write(drink) }
        }

        #expect(await delete(fx, service: service) == Self.complete)

        await write?.value
        #expect(write != nil)
        #expect(fx.store.samplesByEvent.isEmpty)
        #expect(try counts(in: fx.container).events == 0)
    }

    @Test(arguments: [false, true])
    func run_letsHealthWritesGoOnAfterwards(failing: Bool) async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        await fx.run { if failing { throw SaveFailure() } else { try $0.save() } }

        await fx.service.write(ConsumptionEvent(volumeMl: 330, abv: 0.05, category: .beer, icon: "🍺"))

        #expect(fx.store.saveCount == 1)
    }

    // MARK: - Backup files of an older build

    @Test func run_removesOldBackupFiles_andNothingElse() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        let others = ["drinkpulse-backup-notes.txt", "my-drinkpulse-backup-2026-01-01.json", "other.json"]
        for name in ["drinkpulse-backup-2026-12-19.json", "drinkpulse-recovered-2026-12-20.json"] + others {
            try Data("x".utf8).write(to: fx.folders.temp.appendingPathComponent(name))
        }

        #expect(await fx.run() == Self.complete)

        #expect(Set(fx.folders.temporaryNames) == Set(others))
    }

    @Test func run_reportsCopiesRemain_whenABackupFileCannotBeRemoved() async throws {
        let fx = try makeFixture()
        defer { fx.folders.remove() }
        let locked = fx.folders.temp.appendingPathComponent("drinkpulse-backup-2026-12-19.json", isDirectory: true)
        try FileManager.default.createDirectory(at: locked, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: locked.appendingPathComponent("file"))
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: locked.path)

        #expect(await fx.run() == .deleted(healthRemovalIncomplete: false, copiesRemain: true))
    }
}
