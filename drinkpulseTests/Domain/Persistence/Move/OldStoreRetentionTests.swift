import Foundation
import Testing
@testable import drinkpulse

/// The rule alone, without files.
struct OldStoreRetentionTests {
    private static let confirmedAt = Date(timeIntervalSince1970: 1_800_000_000)
    private static let threeDays: TimeInterval = 259_200
    private static let due = confirmedAt.addingTimeInterval(threeDays)

    private static let main = StoreFingerprint.File(size: 4_096, modifiedNs: 1_000)
    private static let wal = StoreFingerprint.File(size: 512, modifiedNs: 2_000)
    private static let old = StoreFingerprint(main: main, wal: wal)
    private static let changedFile = StoreFingerprint.File(size: 4_096, modifiedNs: 1_001)

    /// Confirmed, and due for removal at `due`.
    private static func receipt(_ change: (inout StoreMoveReceipt) -> Void = { _ in }) -> StoreMoveReceipt {
        var receipt = StoreMoveReceipt(
            origin: .moved, movedAt: confirmedAt, counts: StoreRecordCounts(drinks: 1, templates: 1, profiles: 1),
            oldFiles: old, comparison: .equal, confirmedAt: confirmedAt, launchesSinceConfirmed: 2
        )
        change(&receipt)
        return receipt
    }

    private static func decide(
        _ receipt: StoreMoveReceipt, _ files: StoreFingerprint = old, now: Date = due
    ) -> OldStoreRetention.Decision {
        OldStoreRetention.decision(receipt: receipt, oldFiles: files, now: now)
    }

    // MARK: - Time and launches

    @Test(arguments: [
        (threeDays, 2, OldStoreRetention.Decision.remove),
        (threeDays, 3, .remove),
        (threeDays * 100, 2, .remove),
        (threeDays - 0.001, 2, .keep),
        (threeDays, 1, .keep),
        (threeDays * 100, 1, .keep),
        (threeDays, 0, .keep),
        (0, 2, .keep),
        // The clock was set back.
        (-1, 2, .keep),
        (-threeDays * 100, 50, .keep)
    ])
    func test_confirmedStore_isRemoved_afterThreeDaysAndTwoLaunches(
        elapsed: TimeInterval, launches: Int, expected: OldStoreRetention.Decision
    ) {
        let receipt = Self.receipt { $0.launchesSinceConfirmed = launches }
        #expect(Self.decide(receipt, now: Self.confirmedAt.addingTimeInterval(elapsed)) == expected)
    }

    // MARK: - Confirmation

    @Test(arguments: [nil, .different, .unreadable] as [StoreMoveReceipt.Comparison?])
    func test_unconfirmedStore_isNeverRemoved(comparison: StoreMoveReceipt.Comparison?) {
        let receipt = Self.receipt { $0.comparison = comparison; $0.confirmedAt = nil }
        #expect(Self.decide(receipt, now: .distantFuture) == .keep)
    }

    /// Nothing but both together is a confirmation.
    @Test func test_halfAConfirmation_isNone() {
        #expect(Self.decide(Self.receipt { $0.confirmedAt = nil }) == .keep)
        #expect(Self.decide(Self.receipt { $0.comparison = .different }) == .keep)
    }

    // MARK: - Changed files

    static let changes: [StoreFingerprint] = [
        StoreFingerprint(main: changedFile, wal: wal),
        StoreFingerprint(main: StoreFingerprint.File(size: 4_097, modifiedNs: 1_000), wal: wal),
        StoreFingerprint(main: main, wal: changedFile),
        StoreFingerprint(main: main, wal: nil)
    ]

    /// At once and without a confirmation.
    @Test(arguments: changes)
    func test_changedStore_becomesACopy(files: StoreFingerprint) {
        #expect(Self.decide(Self.receipt(), files) == .preserveAsCopy)
        #expect(Self.decide(Self.receipt(), files, now: Self.confirmedAt) == .preserveAsCopy)
        #expect(Self.decide(Self.receipt { $0.comparison = .different; $0.confirmedAt = nil }, files) == .preserveAsCopy)
    }

    @Test func test_newWAL_isAChange() {
        let receipt = Self.receipt { $0.oldFiles?.wal = nil }
        #expect(Self.decide(receipt) == .preserveAsCopy)
        #expect(Self.decide(receipt, StoreFingerprint(main: Self.main)) == .remove)
    }

    /// Without its main file there is nothing to keep as a copy, and nothing that may be deleted.
    @Test(arguments: [StoreFingerprint(), StoreFingerprint(wal: wal), StoreFingerprint(wal: changedFile)])
    func test_storeWithoutMainFile_isLeftAlone(files: StoreFingerprint) {
        #expect(Self.decide(Self.receipt(), files) == .keep)
    }

    // MARK: - No old store

    @Test func test_newInstallation_hasNothingToDo() {
        let receipt = StoreMoveReceipt(origin: .created, movedAt: Self.confirmedAt)
        #expect(Self.decide(receipt, StoreFingerprint(), now: .distantFuture) == .keep)
    }

    /// An older build ran and made a store at the old place.
    @Test func test_storeThatAppears_becomesACopy() {
        #expect(Self.decide(StoreMoveReceipt(origin: .created, movedAt: Self.confirmedAt)) == .preserveAsCopy)
        let removed = Self.receipt { $0.oldStoreRemovedAt = Self.due }
        #expect(Self.decide(removed, now: .distantFuture) == .preserveAsCopy, "also with the old fingerprint")
        #expect(Self.decide(removed, StoreFingerprint(), now: .distantFuture) == .keep)
    }

    // MARK: - Stopped half-way

    @Test(arguments: [old, StoreFingerprint(main: main), StoreFingerprint(wal: wal), StoreFingerprint()])
    func test_removalThatStopped_goesOn(files: StoreFingerprint) {
        let receipt = Self.receipt { $0.removalStartedAt = Self.due }
        #expect(Self.decide(receipt, files) == .remove)
        #expect(Self.decide(receipt, files, now: .distantPast) == .remove, "a clock set back does not matter any more")
    }

    /// Delete Data removes an old store that was never confirmed, and it can be cut off too.
    @Test(arguments: [nil, .different, .unreadable] as [StoreMoveReceipt.Comparison?])
    func test_removalThatStopped_goesOn_withoutAConfirmation(comparison: StoreMoveReceipt.Comparison?) {
        let receipt = Self.receipt { ($0.comparison, $0.confirmedAt, $0.removalStartedAt) = (comparison, nil, Self.due) }
        #expect(Self.decide(receipt) == .remove)
        #expect(Self.decide(receipt, StoreFingerprint(wal: Self.wal)) == .remove)
        #expect(Self.decide(receipt, StoreFingerprint(main: Self.changedFile)) == .preserveAsCopy)
    }

    @Test(arguments: [
        StoreFingerprint(main: changedFile), StoreFingerprint(main: changedFile, wal: wal),
        StoreFingerprint(main: main, wal: changedFile)
    ])
    func test_removalThatStopped_deletesNothingMore_whenSomebodyWrote(files: StoreFingerprint) {
        #expect(Self.decide(Self.receipt { $0.removalStartedAt = Self.due }, files) == .preserveAsCopy)
    }

    @Test func test_removalThatStopped_leavesAForeignWALWithoutMainFile() {
        let receipt = Self.receipt { $0.removalStartedAt = Self.due }
        #expect(Self.decide(receipt, StoreFingerprint(wal: Self.changedFile)) == .keep)
    }

    @Test(arguments: [old, StoreFingerprint(wal: wal), StoreFingerprint()])
    func test_copyThatStopped_goesOn(files: StoreFingerprint) {
        #expect(Self.decide(Self.receipt { $0.copyFolderName = "made-up" }, files) == .preserveAsCopy)
    }
}
