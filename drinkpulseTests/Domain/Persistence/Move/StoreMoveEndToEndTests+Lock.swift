import Foundation
import SwiftData
import Synchronization
import Testing
@testable import drinkpulse

/// Launches with the store in the group while a widget reads, and what happens to the marker.
extension StoreMoveEndToEndTests {

    /// The store in the group as an earlier launch left it, closed and ready.
    private static func installInGroup(_ fixture: LaunchFixture) async throws -> LaunchFixture.Launch {
        try fixture.seed(.v7, at: fixture.location.oldStoreURL)
        let launch = try await fixture.launch()
        #expect(launch.storeURL == fixture.location.storeURL)
        return launch
    }

    /// `storeBusy` while a widget reads, with every file as before and without an open.
    private static func expectBusy(_ fixture: LaunchFixture, build: BuildIdentity = LaunchFixture.build) async throws {
        try await fixture.whileAWidgetReads {
            let before = try fixture.snapshot()
            let launch = try await fixture.launch(build: build)
            #expect(launch.diagnosis == .storeBusy)
            #expect(launch.blockedStep == nil)
            #expect(launch.error?.storeURL == fixture.location.storeURL)
            #expect(launch.openCalls == 0)
            #expect(try fixture.snapshot() == before)
        }
        #expect(fixture.isLockFree())
    }

    // MARK: - Work that needs the lock

    @Test func test_pendingMigration_waitsForTheWidget() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.location.storeURL)
            try Self.ready.write(to: fixture.location.markerURL)
            try await Self.expectBusy(fixture)
            let launch = try await fixture.launch()
            #expect(launch.drinks == 2)
        }
    }

    @Test func test_unreadableState_waitsForTheWidget() async throws {
        try await LaunchFixture.with { fixture in
            _ = try await Self.installInGroup(fixture)
            try fixture.write("garbage", to: StoreStateFile.url(forStore: fixture.location.storeURL))
            try await Self.expectBusy(fixture)
        }
    }

    @Test func test_rollback_waitsForTheWidget() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.location.storeURL)
            let before = try E2EStore.bytes(of: fixture.location.storeURL, includeShm: false)
            let failed = try await fixture.launch(plan: ThrowingDidMigratePlan.self)
            #expect(failed.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(!fixture.exists(fixture.location.storeURL))
            #expect(fixture.marker == nil)
            #expect(fixture.isLockFree())

            try await Self.expectBusy(fixture)
            let restored = try await fixture.launch()
            #expect(restored.diagnosis == .cannotOpenWithThisVersion(.migrationFailed))
            #expect(try E2EStore.bytes(of: fixture.location.storeURL, includeShm: false) == before)
            #expect(fixture.marker == nil)

            try await Self.expectBusy(fixture, build: LaunchFixture.nextBuild)
            let retried = try await fixture.launch(build: LaunchFixture.nextBuild)
            #expect(retried.storeURL == fixture.location.storeURL)
            #expect(retried.drinks == 2)
            #expect(fixture.marker == Self.ready)
        }
    }

    @Test func test_restoreAfterAKill_waitsForTheWidget() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v1, at: fixture.location.storeURL)
            _ = try await fixture.launch(plan: KilledFirstMigrationPlan.self)
            // Back to what the killed process left: the folder from that moment, and no rollback.
            let files = FileManager.default
            let image = fixture.group.appending(path: "image")
            try files.moveItem(at: fixture.location.storeFolder.appending(path: KilledProcessImage.folderName), to: image)
            try files.removeItem(at: fixture.location.storeFolder)
            try files.moveItem(at: image, to: fixture.location.storeFolder)
            try files.removeItem(at: fixture.recoveryRoot)
            try #require(fixture.state(ofStore: fixture.location.storeURL)?.journal?.phase == .opening)

            try await Self.expectBusy(fixture)
            let launch = try await fixture.launch()
            #expect(launch.storeURL == fixture.location.storeURL)
            #expect(launch.records?.snapshot.events.count == 2, "each drink has a uuid of its own")
            #expect(try fixture.names(in: fixture.recoveryRoot).count == 1, "the restore ran")
            #expect(fixture.marker == Self.ready)
        }
    }

    /// The first store is created under the lock too: a widget must not meet a half-made one.
    @Test func test_newInstallation_waitsForTheWidget() async throws {
        try await LaunchFixture.with { try await Self.expectBusy($0) }
    }

    @Test func test_lockFails_isUnknown_andChangesNothing() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.location.storeURL)
            try fixture.makeTheLockFail()
            let before = try fixture.snapshot()
            let launch = try await fixture.launch()
            #expect(launch.diagnosis == .unknown)
            #expect(launch.blockedStep == .lockFailed)
            #expect(launch.openCalls == 0)
            #expect(try fixture.snapshot() == before)
        }
    }

    // MARK: - Ordinary launches

    @Test func test_ordinaryLaunch_opensWhileAWidgetReads_andKeepsTheMarker() async throws {
        try await LaunchFixture.with { fixture in
            let installed = try await Self.installInGroup(fixture)
            let marker = try FileManager.default.attributesOfItem(atPath: fixture.location.markerURL.path)
            try await fixture.whileAWidgetReads {
                let launch = try await fixture.launch(onOpened: { _ in #expect(fixture.marker == Self.ready) })
                #expect(launch.storeURL == fixture.location.storeURL)
                #expect(launch.records == installed.records)
            }
            let after = try FileManager.default.attributesOfItem(atPath: fixture.location.markerURL.path)
            #expect(after[.systemFileNumber] as? Int == marker[.systemFileNumber] as? Int, "not written again")
        }
    }

    @Test(arguments: [nil, "SchemaV6"])
    func test_ordinaryLaunch_writesTheMarker_whenItSaysSomethingElse(schema: String?) async throws {
        try await LaunchFixture.with { fixture in
            _ = try await Self.installInGroup(fixture)
            try StoreReadyMarker.remove(at: fixture.location.markerURL)
            if let schema { try StoreReadyMarker(schema: schema).write(to: fixture.location.markerURL) }
            try await fixture.whileAWidgetReads {
                let launch = try await fixture.launch()
                #expect(launch.error == nil)
            }
            #expect(fixture.marker == Self.ready)
        }
    }

    // MARK: - The marker

    @Test func test_markerIsGone_beforeAMigrationStarts() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.location.storeURL)
            try StoreReadyMarker(schema: "SchemaV6").write(to: fixture.location.markerURL)
            let marker = fixture.location.markerURL
            let wasThereAtTheBackup = Mutex<Bool?>(nil)
            fixture.ops.makeDirectory = { url in
                wasThereAtTheBackup.withLock { $0 = FileManager.default.fileExists(atPath: marker.path) }
                try StoreFileOps.live.makeDirectory(url)
            }
            let launch = try await fixture.launch()
            #expect(wasThereAtTheBackup.withLock { $0 } == false)
            #expect(launch.drinks == 2)
            #expect(launch.wasLockFreeDuringOpen == false)
            #expect(fixture.marker == Self.ready)
        }
    }

    @Test func test_markerNotRemoved_stopsBeforeTheMigration() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.location.storeURL)
            try fixture.makeTheMarkerStay()
            let before = try fixture.snapshot()
            let launch = try await fixture.launch()
            #expect(launch.diagnosis == .unknown)
            #expect(launch.blockedStep == .markerNotRemoved)
            #expect(launch.openCalls == 0)
            #expect(try fixture.snapshot() == before)
            #expect(fixture.isLockFree())
        }
    }

    /// Only the move needs the marker gone, and the old store works without it.
    @Test func test_markerNotRemoved_opensTheOldStore_andALaterLaunchMoves() async throws {
        try await LaunchFixture.with { fixture in
            _ = try await Self.openOnceAtTheOldPlace(fixture)
            try fixture.makeTheMarkerStay()
            let stayed = try await fixture.launch(onOpened: fixture.addDrink)
            #expect(stayed.storeURL == fixture.location.oldStoreURL)
            #expect(stayed.drinks == 3)
            #expect(stayed.wasLockFreeDuringOpen == true)
            #expect(try fixture.names(in: fixture.group) == ["store-ready.json", "store.lock"])

            try fixture.letTheMarkerGo()
            let moved = try await fixture.launch()
            #expect(moved.storeURL == fixture.location.storeURL)
            #expect(moved.records == stayed.records)
            #expect(fixture.marker == Self.ready)
        }
    }

    /// The widget then says "open the app", which is no reason to keep the user out.
    @Test func test_markerNotWritten_stillOpens() async throws {
        try await LaunchFixture.with { fixture in
            let installed = try await Self.installInGroup(fixture)
            try StoreReadyMarker.remove(at: fixture.location.markerURL)
            try StoreFailureFixture.setReadOnly(fixture.group)
            let launch = try await fixture.launch()
            #expect(launch.records == installed.records)
            #expect(fixture.marker == nil)
        }
    }

    /// The iPhone is locked while the app waits for the widget.
    @Test func test_protectedDataLostDuringTheWait_isLocked_andChangesNothing() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.seed(.v6, at: fixture.location.storeURL)
            try Self.ready.write(to: fixture.location.markerURL)
            let before = try fixture.snapshot()
            fixture.protectedData = FakeProtectedData(readings: [true, true, false])
            let launch = try await fixture.launch()
            #expect(launch.diagnosis == .locked)
            #expect(try fixture.snapshot() == before)
        }
    }
}
