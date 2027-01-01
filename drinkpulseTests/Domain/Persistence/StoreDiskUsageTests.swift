import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 14-05 Task 2: REC-16 disk bound on real files (D-05, D-18; bounds amended 2026-12-13). B = bytes under the store
/// directory (store set, PreMigrationBackups, RecoveredStores; the state file left out) before
/// the first launch; S = the store set's size then. Every peak and final total is compared as a
/// factor of S, so a failure message names the factor, not byte counts.
@MainActor
struct StoreDiskUsageTests {

    static let eventCount = 3_000
    /// REC-16 bounds as amended by the owner on 2026-12-13 after the 14-05 measurement: a
    /// failed-migration evidence folder holds the migrated store with its `-wal` (~1.6 x S), and
    /// the previous evidence stays on disk while the next build retries (measured peak ~4.3 x S,
    /// persistent ~2.6 x S). Never loosen these without the owner.
    static let peakBound = 4.5
    static let persistentBound = 3.0
    static let builds = (1...4).map { BuildIdentity(bundleVersion: "\($0)", executableModifiedMillis: Int64($0) * 1_000) }

    /// A launched store with its meter, baseline and store size.
    @MainActor
    struct Run {
        let store: E2EStore
        let meter: DiskUsageMeter
        let baseline: Int64
        let storeSize: Int64

        /// One launch; returns the peak extra bytes during it as a factor of S.
        func launchFactor(plan: any SchemaMigrationPlan.Type, build: BuildIdentity) -> (E2EStore.LaunchResult, Double) {
            meter.resetPeak()
            let result = store.launch(plan: plan, build: build)
            meter.sample()
            return (result, factor(meter.peakBytes))
        }

        func factor(_ bytes: Int64) -> Double { Double(bytes - baseline) / Double(storeSize) }
        var finalFactor: Double { factor(meter.total()) }
    }

    static func withRun(
        seed: (URL, Int) throws -> Void = { try seedLargeV4Store(at: $0, events: $1) }, _ body: (Run) throws -> Void
    ) throws {
        try E2EStore.with { store in
            try seed(store.storeURL, eventCount)
            try #require(StoreHandles.waitUntilClosed(under: store.directory), "the seed store stayed open")
            let meter = DiskUsageMeter(
                directory: store.directory,
                excludedNames: [StoreStateFile.url(forStore: store.storeURL).lastPathComponent]
            )
            store.ops = meter.instrumented(.live)
            store.aroundOpen = { open in
                try meter.whileSampling {
                    do { return try open() } catch {
                        // The app moves the files as soon as this throws, even if SQLite has them open.
                        #expect(StoreHandles.waitUntilClosed(under: store.directory), "the failed store stayed open")
                        throw error
                    }
                }
            }
            let storeSize = StoreFileSet(storeURL: store.storeURL).totalBytes(using: .live)
            try #require(storeSize > 1_000_000, "seeded store too small for S to dominate fixed overhead")
            try body(Run(store: store, meter: meter, baseline: meter.total(), storeSize: storeSize))
        }
    }

    // MARK: - Peaks

    @Test func successfulMigration_peakWithinBound() throws {
        try Self.withRun { run in
            let (result, peak) = run.launchFactor(plan: MigrationPlan.self, build: Self.builds[0])
            #expect(result.eventCount == Self.eventCount)
            #expect(peak <= Self.peakBound, "successful migration: peak extra above the REC-16 peak bound")
        }
    }

    /// Starts at V6, the source of the last stage: from V5 the stage before it already changes the store.
    @Test func unchangedFailedMigration_peakWithinBound_andKeepsOnlyTheBackup() throws {
        try Self.withRun(seed: { try Self.seedLargeV6Store(at: $0, events: $1) }) { run in
            let (result, peak) = run.launchFactor(plan: ThrowingWillMigratePlan.self, build: Self.builds[0])
            #expect(result.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(peak <= Self.peakBound, "unchanged failed migration: peak extra above the REC-16 peak bound")
            #expect(run.finalFactor <= 1.0, "unchanged failed migration: persistent extra above one backup")
        }
    }

    @Test func changedFailedMigration_peakWithinBound_throughRollbackAndRestore() throws {
        try Self.withRun { run in
            let (failed, failPeak) = run.launchFactor(plan: ThrowingDidMigratePlan.self, build: Self.builds[0])
            #expect(failed.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(failPeak <= Self.peakBound, "changed failed migration: peak extra above the REC-16 peak bound")
            let (_, restorePeak) = run.launchFactor(plan: MigrationPlan.self, build: Self.builds[0])
            #expect(restorePeak <= Self.peakBound, "restore launch: peak extra above the REC-16 peak bound")
        }
    }

    // MARK: - Repeated retries (edge REC-16/idempotency)

    /// Each retry is a new build: a launch that migrates and fails (evidence kept, restore
    /// deferred), then the next process restoring the backup. After three retries: one backup,
    /// one evidence folder, persistent extra within the REC-16 persistent bound.
    @Test func threeChangedRetries_peaksWithinBound_persistentOneBackupOneEvidence() throws {
        try Self.withRun { run in
            for (index, build) in Self.builds.prefix(3).enumerated() {
                let (failed, failPeak) = run.launchFactor(plan: ThrowingDidMigratePlan.self, build: build)
                #expect(failed.openCalls == 1, "retry \(index + 1) did not migrate")
                #expect(failPeak <= Self.peakBound, "retry \(index + 1): peak extra above the REC-16 peak bound")
                let (restored, restorePeak) = run.launchFactor(plan: ThrowingDidMigratePlan.self, build: build)
                #expect(restored.openCalls == 0, "restore launch \(index + 1) opened the store")
                #expect(restorePeak <= Self.peakBound, "restore launch \(index + 1): peak extra above the REC-16 peak bound")
            }
            #expect(run.store.folders(in: run.store.backupRoot).count == 1)
            #expect(run.store.folders(in: run.store.recoveryRoot).count == 1)
            #expect(run.finalFactor <= Self.persistentBound, "after three retries: persistent extra above the REC-16 bound")
        }
    }

    // MARK: - Late close

    /// A store that is still open when its files are moved or measured keeps its `-wal`, which adds
    /// about 1 x S and breaks the bounds. Both tests force what otherwise happens on a busy Mac only.
    @Test func seedStoreThatClosesLate_isClosedBeforeTheFirstLaunch() throws {
        HeldStore.shared.releaseAutomatically(after: 0.5)
        try Self.withRun(seed: { url, events in
            try Self.seedLargeV4Store(at: url, events: events)
            let schema = Schema(versionedSchema: SchemaV4.self)
            HeldStore.shared.hold(
                try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
            )
        }) { run in
            #expect(StoreHandles.openFiles(under: run.store.directory).isEmpty)
        }
    }

    @Test func failedStoreThatClosesLate_isClosedBeforeItsFilesMove() throws {
        HeldStore.shared.releaseAutomatically(after: 0.5)
        try Self.withRun { run in
            for (index, build) in Self.builds.prefix(2).enumerated() {
                let (failed, failPeak) = run.launchFactor(plan: HoldingDidMigratePlan.self, build: build)
                #expect(failed.openCalls == 1, "retry \(index + 1) did not migrate")
                #expect(failPeak <= Self.peakBound, "retry \(index + 1): peak extra above the REC-16 peak bound")
                _ = run.launchFactor(plan: HoldingDidMigratePlan.self, build: build)
            }
            #expect(run.finalFactor <= Self.persistentBound, "persistent extra above the REC-16 bound")
        }
    }

    // MARK: - Fixture

    /// A V4 store with one profile and `events` synthetic events, so S dominates fixed overhead.
    static func seedLargeV4Store(at url: URL, events: Int) throws {
        let schema = Schema(versionedSchema: SchemaV4.self)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
        let context = container.mainContext
        context.insert(SchemaV4.UserProfile())
        for index in 0..<events {
            let event = SchemaV4.ConsumptionEvent()
            event.uuid = UUID()
            event.consumptionDate = Date(timeIntervalSince1970: 1_900_000 + Double(index) * 60)
            event.creationDate = event.consumptionDate
            event.modifiedDate = event.consumptionDate
            event.volumeMl = 500
            event.abv = 0.05
            event.quantity = 1
            event.notes = "Synthetic disk-usage note \(index) " + String(repeating: "x", count: 200)
            context.insert(event)
        }
        try context.save()
    }

    /// A V6 store with one profile and `events` synthetic events, one stage before the current schema.
    static func seedLargeV6Store(at url: URL, events: Int) throws {
        let schema = Schema(versionedSchema: SchemaV6.self)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url)])
        let context = container.mainContext
        context.insert(SchemaV6.UserProfile())
        for index in 0..<events {
            let event = SchemaV6.ConsumptionEvent()
            event.uuid = UUID()
            event.consumptionDate = Date(timeIntervalSince1970: 1_900_000 + Double(index) * 60)
            event.creationDate = event.consumptionDate
            event.modifiedDate = event.consumptionDate
            event.volumeMl = 500
            event.abv = 0.05
            event.quantity = 1
            event.notes = "Synthetic disk-usage note \(index) " + String(repeating: "x", count: 200)
            context.insert(event)
        }
        try context.save()
    }
}
