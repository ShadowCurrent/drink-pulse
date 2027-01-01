import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// The same measurement with the move into the App Group (ADR 0025): the old place, the group and all
/// copies count. S is the size of the old store, and the baseline includes it, so the old store itself is
/// not part of a factor.
extension StoreDiskUsageTests {
    /// Approved by the owner on 2027-01-01 (plan 0059): 1 x more than without the move, while the old store
    /// exists. Never loosen these without the owner.
    static let movePeakBound = 5.5
    static let movePersistentBound = 4.0

    @MainActor
    struct MoveRun {
        let fixture: LaunchFixture
        let meter: DiskUsageMeter
        let baseline: Int64
        let storeSize: Int64

        func launchFactor(
            plan: any SchemaMigrationPlan.Type, build: BuildIdentity
        ) async throws -> (LaunchFixture.Launch, Double) {
            meter.resetPeak()
            let launch = try await fixture.launch(plan: plan, build: build)
            meter.sample()
            return (launch, factor(meter.peakBytes))
        }

        func factor(_ bytes: Int64) -> Double { Double(bytes - baseline) / Double(storeSize) }
        var finalFactor: Double { factor(meter.total()) }
    }

    private static func withMoveRun(_ body: (MoveRun) async throws -> Void) async throws {
        try await LaunchFixture.with { fixture in
            try seedLargeV4Store(at: fixture.oldStoreURL, events: eventCount)
            try #require(StoreHandles.waitUntilClosed(under: fixture.root), "the seed store stayed open")
            let meter = DiskUsageMeter(
                directory: fixture.root,
                excludedNames: [
                    StoreStateFile.url(forStore: fixture.oldStoreURL).lastPathComponent, StoreLocation.receiptName
                ]
            )
            fixture.ops = meter.instrumented(.live)
            fixture.aroundOpen = { open in
                try meter.whileSampling {
                    do { return try open() } catch {
                        #expect(fixture.waitUntilClosed(), "the failed store stayed open")
                        throw error
                    }
                }
            }
            fixture.setTime(0)
            let storeSize = StoreFileSet(storeURL: fixture.oldStoreURL).totalBytes(using: .live)
            try #require(storeSize > 1_000_000, "seeded store too small for S to dominate fixed overhead")
            try await body(MoveRun(fixture: fixture, meter: meter, baseline: meter.total(), storeSize: storeSize))
        }
    }

    /// Three builds fail to migrate after the move, each with its restore, and the fourth one works.
    @Test func moveAndFailedMigrations_peaksAndPersistentWithinBounds_untilTheOldStoreGoes() async throws {
        try await Self.withMoveRun { run in
            var peaks: [Double] = []
            for (index, build) in Self.builds.prefix(3).enumerated() {
                let (failed, failPeak) = try await run.launchFactor(plan: ThrowingDidMigratePlan.self, build: build)
                #expect(failed.openCalls == 1, "retry \(index + 1) did not migrate")
                let (restored, restorePeak) = try await run.launchFactor(plan: ThrowingDidMigratePlan.self, build: build)
                #expect(restored.openCalls == 0, "restore launch \(index + 1) opened the store")
                peaks += [failPeak, restorePeak]
            }
            let persistent = run.finalFactor
            let (opened, openPeak) = try await run.launchFactor(plan: MigrationPlan.self, build: Self.builds[3])
            #expect(opened.drinks == Self.eventCount)
            #expect(run.fixture.receipt?.comparison == .equal)
            peaks.append(openPeak)
            let peak = try #require(peaks.max())
            #expect(peak <= Self.movePeakBound, "move and failed migrations: peak extra above the bound")
            #expect(persistent <= Self.movePersistentBound, "after three retries: persistent extra above the bound")
            #expect(run.finalFactor <= Self.movePersistentBound, "after the migration: persistent extra above the bound")

            let withOldStore = run.finalFactor
            run.fixture.setTime(LaunchFixture.threeDays)
            for _ in 1...2 { _ = try await run.launchFactor(plan: MigrationPlan.self, build: Self.builds[3]) }
            #expect(try run.fixture.oldFiles().isEmpty)
            #expect(run.finalFactor <= withOldStore - 0.9, "the space of the old store is free again")
        }
    }
}
