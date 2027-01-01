import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Whole launches after the move: the confirmation, and the end of the old store.
extension StoreMoveEndToEndTests {
    struct Injected: Error {}

    private static func allDrinks(_ fixture: LaunchFixture, _ launches: Int, at seconds: TimeInterval) async throws {
        for _ in 0..<launches {
            fixture.setTime(seconds)
            let launch = try await fixture.launch()
            #expect(launch.storeURL == fixture.location.storeURL)
            #expect(launch.drinks == 2)
        }
    }

    @Test func test_oldStore_isRemoved_afterThreeDaysAndTwoLaunches() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.oldStoreURL)
            try await Self.allDrinks(fixture, 1, at: 0)
            #expect(fixture.receipt?.confirmedAt == LaunchFixture.movedAt)
            try await Self.allDrinks(fixture, 1, at: LaunchFixture.threeDays * 2)
            #expect(fixture.exists(fixture.oldStoreURL), "one later launch")
            try await Self.allDrinks(fixture, 1, at: LaunchFixture.threeDays - 1)
            #expect(fixture.exists(fixture.oldStoreURL), "not three days")
            try await Self.allDrinks(fixture, 1, at: LaunchFixture.threeDays)
            #expect(try fixture.oldFiles().isEmpty)
            #expect(!fixture.exists(fixture.recoveryRoot))
            try await Self.allDrinks(fixture, 1, at: LaunchFixture.threeDays)
        }
    }

    /// The comparison runs before the user can log a drink, and never again.
    @Test func test_drinksLoggedAfterTheMove_doNotChangeTheConfirmation() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.oldStoreURL)
            fixture.setTime(0)
            var comparisonBeforeTheUser: StoreMoveReceipt.Comparison?
            _ = try await fixture.launch(onOpened: { container in
                comparisonBeforeTheUser = fixture.receipt?.comparison
                try fixture.addDrink(container)
            })
            #expect(comparisonBeforeTheUser == .equal)
            let next = try await fixture.launch()
            #expect(next.drinks == 3)
            #expect(fixture.receipt?.comparison == .equal)
            #expect(fixture.receipt?.launchesSinceConfirmed == 1)
        }
    }

    /// Delete Data wrote its intent, and then the process ended. The user wanted this store gone, although the
    /// app itself never would have removed it.
    @Test func test_deleteDataThatStopped_isFinished_withoutAConfirmation() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.oldStoreURL)
            fixture.setTime(0)
            fixture.aroundOpen = Self.losingADrink
            var ops = StoreFileOps.live
            ops.remove = { _ in throw Injected() }
            _ = try await fixture.launch { container in
                #expect(!fixture.removal(live: container.onlyStoreURL, ops: ops).run())
            }
            fixture.aroundOpen = { try $0() }
            #expect(fixture.receipt?.comparison == .different)
            #expect(fixture.exists(fixture.oldStoreURL))

            _ = try await fixture.launch()
            #expect(try fixture.oldFiles().isEmpty)
            #expect(!fixture.exists(fixture.recoveryRoot))
            #expect(fixture.receipt?.oldStoreRemovedAt != nil)
        }
    }

    /// The new store loses a drink during its first open.
    @Test func test_storeWithFewerDrinks_isNotConfirmed_andTheOldOneStays() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.oldStoreURL)
            fixture.setTime(0)
            fixture.aroundOpen = Self.losingADrink
            let first = try await fixture.launch(onOpened: fixture.addDrink)
            fixture.aroundOpen = { try $0() }
            #expect(first.drinks == 2, "equal to the old store by now")
            #expect(fixture.receipt?.comparison == .different)
            for _ in 1...4 {
                fixture.setTime(LaunchFixture.threeDays * 10)
                let launch = try await fixture.launch()
                #expect(launch.drinks == 2)
            }
            #expect(fixture.receipt?.confirmedAt == nil)
            #expect(fixture.exists(fixture.oldStoreURL))
        }
    }

    /// The card on Today offers the drinks of the older build.
    @Test func test_drinkLoggedByAnOlderBuild_isInARecoveredCopy() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.oldStoreURL)
            fixture.setTime(0)
            _ = try await fixture.launch()
            // The older build knows nothing of the group or the receipt.
            let receipt = try Data(contentsOf: fixture.location.receiptURL)
            try FileManager.default.removeItem(at: fixture.location.receiptURL)
            let older = try await fixture.launch(hasAppGroup: false, onOpened: fixture.addDrink)
            #expect(older.storeURL == fixture.oldStoreURL)
            #expect(older.drinks == 3)
            try receipt.write(to: fixture.location.receiptURL)

            let launch = try await fixture.launch()
            #expect(launch.storeURL == fixture.location.storeURL)
            #expect(launch.drinks == 2)
            #expect(try fixture.oldFiles().isEmpty)
            #expect(try Self.recordsOfTheCopy(fixture).events.count == 3)
        }
    }

    /// The migration fails at the new place. The receipt is there already, and the comparison waits for the
    /// first open that works.
    @Test func test_failedMigration_isConfirmedByTheBuildThatOpens() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.oldStoreURL)
            fixture.setTime(0)
            _ = try await fixture.launch(plan: ThrowingDidMigratePlan.self)
            #expect(fixture.receipt?.origin == .moved)
            _ = try await fixture.launch()
            #expect(fixture.receipt?.comparison == nil)
            fixture.setTime(60)
            let opened = try await fixture.launch(build: LaunchFixture.nextBuild)
            #expect(opened.drinks == 2)
            #expect(fixture.receipt?.confirmedAt == fixture.now())
        }
    }

    // MARK: - Processes

    /// Try Again after an error opens a second time in the same process.
    @Test func test_secondOpenInTheSameProcess_isNoFurtherLaunch() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.oldStoreURL)
            let gate = RollbackGate()
            for _ in 1...3 { _ = try await fixture.launch(gate: gate) }
            #expect(fixture.receipt?.comparison == .equal)
            #expect(fixture.receipt?.launchesSinceConfirmed == 0)
            _ = try await fixture.launch()
            #expect(fixture.receipt?.launchesSinceConfirmed == 1)
        }
    }

    /// A first open that failed does not use up the launch.
    @Test func test_openAfterAFailedOne_isALaunch() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.oldStoreURL)
            _ = try await fixture.launch()
            let gate = RollbackGate()
            fixture.aroundOpen = { _ in throw Injected() }
            let failed = try await fixture.launch(gate: gate)
            #expect(failed.error != nil)
            #expect(fixture.receipt?.launchesSinceConfirmed == 0)
            fixture.aroundOpen = { try $0() }
            _ = try await fixture.launch(gate: gate)
            #expect(fixture.receipt?.launchesSinceConfirmed == 1)
        }
    }

    // MARK: - Failures

    /// Nothing of this can fail the open.
    @Test(arguments: [true, false])
    func test_launch_opens_whenNoReceiptCanBeWritten(hasOldStore: Bool) async throws {
        try await LaunchFixture.with { fixture in
            if hasOldStore { _ = try await Self.openOnceAtTheOldPlace(fixture) }
            fixture.write = { data, url in
                if url == fixture.location.receiptURL { throw Injected() }
                try data.write(to: url, options: .atomic)
            }
            let launch = try await fixture.launch()
            #expect(launch.storeURL == fixture.location.storeURL)
            #expect(launch.drinks == (hasOldStore ? 2 : 0))
            #expect(!fixture.exists(fixture.location.receiptURL))
        }
    }

    /// The receipt that this task writes, not a made-up one.
    @Test(arguments: [true, false])
    func test_lostGroup_blocks_afterALaunchWroteTheReceipt(hasOldStore: Bool) async throws {
        try await LaunchFixture.with { fixture in
            if hasOldStore { try fixture.seed(.v7, at: fixture.oldStoreURL) }
            _ = try await fixture.launch()
            #expect(fixture.receipt?.origin == (hasOldStore ? .moved : .created))
            try FileManager.default.removeItem(at: fixture.location.storeFolder)
            let launch = try await fixture.launch()
            #expect(launch.diagnosis == .unknown)
            #expect(launch.openCalls == 0)
            #expect(!fixture.exists(fixture.location.storeFolder))
        }
    }

    // MARK: - Kills

    /// The app is killed at any step from the rename to the end of the launch.
    @Test func test_moveKilledFromTheRenameOn_isConfirmedAndCleanedUpLater() async throws {
        let all = try await Self.stops { _ = try await Self.openOnceAtTheOldPlace($0) }
        let rename = try #require(all.firstIndex { $0.operation.kind == .move })
        let stops = all[rename...]
        #expect(stops.filter { $0.operation.url.lastPathComponent == StoreLocation.receiptName }.count == 4)
        for stop in stops {
            try await LaunchFixture.with { fixture in
                let old = try await Self.openOnceAtTheOldPlace(fixture)
                fixture.setTime(0)
                let recorder = MoveRecorder(stop: stop)
                try await Self.launch(fixture, recorder)
                #expect(recorder.isStopped, "\(stop)")
                #expect(fixture.receipt == nil || fixture.exists(fixture.location.storeURL), "\(stop)")
                #expect(fixture.exists(fixture.oldStoreURL), "\(stop)")

                let next = try await fixture.launch()
                #expect(next.records == old.records, "\(stop)")
                #expect(fixture.receipt?.origin == .moved, "\(stop)")
                #expect(fixture.receipt?.confirmedAt != nil, "\(stop)")
                try await Self.allDrinks(fixture, 2, at: LaunchFixture.threeDays)
                #expect(try fixture.oldFiles().isEmpty, "\(stop)")
            }
        }
    }

    static func stops(_ prepare: (LaunchFixture) async throws -> Void) async throws -> [MoveRecorder.Stop] {
        var stops: [MoveRecorder.Stop] = []
        try await LaunchFixture.with { fixture in
            try await prepare(fixture)
            let recorder = MoveRecorder()
            try await launch(fixture, recorder)
            stops = recorder.possibleStops
        }
        return stops
    }

    static func launch(_ fixture: LaunchFixture, _ recorder: MoveRecorder) async throws {
        fixture.ops = recorder.ops
        fixture.write = recorder.write
        fixture.flush = recorder.sync
        fixture.aroundOpen = { open in
            // A killed process opens nothing.
            if recorder.isStopped { throw Injected() }
            return try open()
        }
        _ = try await fixture.launch()
        fixture.ops = .live
        fixture.write = { try $0.write(to: $1, options: .atomic) }
        fixture.flush = { _ in }
        fixture.aroundOpen = { try $0() }
    }
}
