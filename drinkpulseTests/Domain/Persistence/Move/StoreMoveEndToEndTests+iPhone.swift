import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// What only matters on an iPhone: the protection class and the background task (ADR 0025, decisions 13 and
/// 15). The simulator keeps no class and suspends nothing, so these tests look at the calls.
extension StoreMoveEndToEndTests {

    private static let protected: Set<String> = [
        "Store", "default.store", "default.store-wal", "default.store-shm", "default.store.state.json",
        "store.lock", "store-ready.json",
    ]

    /// The marker and the state file are new files after each atomic write, so the class comes last.
    @Test func test_everyOpen_setsTheClassOfAllFiles_asTheLastStep() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.oldStoreURL)
            for _ in 0..<2 {
                var names: Set<String> = []
                fixture.setClass = {
                    #expect(fixture.marker != nil)
                    names.insert($0.lastPathComponent)
                }
                var whenOpen: Set<String> = []
                let launch = try await fixture.launch(onOpened: { _ in whenOpen = names })
                #expect(whenOpen == Self.protected)
                #expect(launch.storeURL == fixture.location.storeURL)
            }
        }
    }

    /// The Developer part of Settings shows it, because the repair hides it from everything that looks later.
    @Test func test_open_remembersTheWrongClassesOfThisProcess() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.oldStoreURL)
            let gate = RollbackGate()
            #expect(gate.wrongClasses == nil)
            fixture.readClass = { $0.lastPathComponent == "default.store-wal" ? .complete : .completeUntilFirstUserAuthentication }
            _ = try await fixture.launch(gate: gate)
            let wrong = FileProtection.WrongClass(file: "default.store-wal", type: .complete)
            #expect(gate.wrongClasses == [wrong])

            fixture.readClass = { _ in .completeUntilFirstUserAuthentication }
            _ = try await fixture.launch(gate: gate)
            #expect(gate.wrongClasses == [wrong], "a second open does not hide what the first one found")
        }
    }

    @Test func test_openAtTheOldPlace_touchesNoClass() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v7, at: fixture.oldStoreURL)
            fixture.setClass = { _ in Issue.record("no widget reads here, and the class is that of the container") }
            _ = try await fixture.launch(hasAppGroup: false)
        }
    }

    /// Suspended with the lock the app would be ended, so the task is around the whole hold.
    @Test func test_lock_isHeldOnlyInsideTheBackgroundTask() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.oldStoreURL)
            var wasLockFree: [Bool] = []
            fixture.backgroundTasks.onEvent = { _ in wasLockFree.append(fixture.isLockFree()) }
            fixture.aroundOpen = { open in
                #expect(fixture.backgroundTasks.running == 1)
                #expect(!fixture.isLockFree())
                return try open()
            }
            _ = try await fixture.launch()
            #expect(fixture.backgroundTasks.events == [.begin("Open store"), .end])
            #expect(wasLockFree == [true, true])
        }
    }

    @Test func test_backgroundTask_ends_whenTheOpenFails() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.location.storeURL)
            try await fixture.whileAWidgetReads {
                let launch = try await fixture.launch()
                #expect(launch.diagnosis == .storeBusy)
            }
            #expect(fixture.backgroundTasks.events == [.begin("Open store"), .end])
        }
    }
}
