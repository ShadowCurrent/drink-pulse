import Foundation
import Testing
@testable import drinkpulse

/// Launches that find out that a store is gone. Nothing may be opened or created then, and a store beside the
/// lost one is not opened in its place.
extension StoreMoveEndToEndTests {

    @Test(arguments: [true, false])
    func test_lostStore_opensNothing_andCreatesNothing(hasAppGroup: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("receipt", to: fixture.location.receiptURL)
            let before = try fixture.snapshot()
            let launch = try await fixture.launch(hasAppGroup: hasAppGroup)
            #expect(launch.diagnosis == .unknown)
            #expect(launch.blockedStep == .storeLost)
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
            try FileManager.default.removeItem(at: fixture.location.receiptURL)
            for file in StoreBootstrap.storeFiles(of: fixture.location.storeURL) where fixture.exists(file) {
                try FileManager.default.removeItem(at: file)
            }
            let before = try fixture.snapshot()
            let launch = try await fixture.launch()
            #expect(launch.diagnosis == .unknown)
            #expect(launch.blockedStep == .storeLost)
            #expect(launch.error?.storeURL == fixture.location.storeURL)
            #expect(launch.openCalls == 0)
            #expect(try fixture.snapshot() == before)
            #expect(fixture.isLockFree())
        }
    }

    /// An unreadable state file without a store would otherwise open a new store in the coordinator.
    @Test(arguments: StorePlacementTests.Old.vanishedOnes, [true, false])
    func test_oldStoreThatVanished_isNoNewInstallation(old: StorePlacementTests.Old, hasAppGroup: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try old.write(to: fixture)
            let before = try fixture.snapshot()
            let launch = try await fixture.launch(hasAppGroup: hasAppGroup)
            #expect(launch.diagnosis == .unknown)
            #expect(launch.blockedStep == .storeLost)
            #expect(launch.openCalls == 0)
            #expect(try fixture.snapshot() == before)
        }
    }
}
