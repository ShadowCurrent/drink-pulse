import Foundation
import Testing
@testable import drinkpulse

/// Plan 14-02 Task 3: the free-space bound max(4.5 x S, 50 MB) (REC-16, D-05, research A6; factor
/// raised from 3 by the owner on 2026-12-13 after the 14-05 disk measurement).
@MainActor
struct StoragePreflightTests {

    @Test(arguments: [
        (Int64(0), Int64(50_000_000)),
        (Int64(1_000_000), Int64(50_000_000)),
        (Int64(20_000_000), Int64(90_000_000)),
        (Int64(20_000_001), Int64(90_000_005)), // 90_000_004.5 rounds up
    ])
    func requiredBytes_isFourAndAHalfTimesStoreOrFloor(storeBytes: Int64, expected: Int64) {
        #expect(StoragePreflight.requiredBytes(storeBytes: storeBytes) == expected)
    }

    @Test func requiredBytes_saturatesInsteadOfOverflowing() {
        #expect(StoragePreflight.requiredBytes(storeBytes: Int64.max / 2) == Int64.max)
        #expect(StoragePreflight.requiredBytes(storeBytes: Int64.max / 5) == Int64.max)
    }

    @Test func check_availableEqualsBound_proceeds() {
        #expect(StoragePreflight.check(storeBytes: 20_000_000, available: 90_000_000) == .proceed)
    }

    @Test func check_oneByteShort_isInsufficientOneMB() {
        #expect(StoragePreflight.check(storeBytes: 20_000_000, available: 89_999_999) == .insufficient(neededMB: 1))
    }

    @Test func check_oneMBAndOneByteShort_roundsUpToTwoMB() {
        #expect(StoragePreflight.check(storeBytes: 20_000_000, available: 88_999_999) == .insufficient(neededMB: 2))
    }

    @Test func check_unreadableCapacity_proceedsCapacityUnknown() {
        #expect(StoragePreflight.check(storeBytes: 20_000_000, available: nil) == .proceedCapacityUnknown)
    }

    @Test func check_readsAvailableThroughProvider() {
        let available = FakeStorageCapacity(available: 49_999_999).availableForImportantUsage(at: URL(fileURLWithPath: "/tmp"))
        #expect(StoragePreflight.check(storeBytes: 0, available: available) == .insufficient(neededMB: 1))
    }

    @Test func totalBytes_missingShm_countsMainPlusWal() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let storeURL = directory.appendingPathComponent("Live.sqlite")
            try Data(count: 1_000).write(to: storeURL)
            try Data(count: 300).write(to: URL(fileURLWithPath: storeURL.path + "-wal"))
            #expect(StoreFileSet(storeURL: storeURL).totalBytes(using: .live) == 1_300)
        }
    }
}
