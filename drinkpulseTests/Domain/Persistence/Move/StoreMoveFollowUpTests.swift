import Foundation
import Testing
@testable import drinkpulse

/// The receipt and the confirmation. What happens to the old store afterwards is in the other files of this
/// suite; whole launches are in `StoreMoveEndToEndTests+OldStore`.
@MainActor
struct StoreMoveFollowUpTests {
    struct Injected: Error {}

    static let counts = StoreRecordCounts(drinks: StoreImage.drinkCount, templates: 1, profiles: 1)

    // MARK: - The receipt

    @Test func test_receipt_describesTheOldStore() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            let before = try fixture.oldFiles()
            let files = try StoreFingerprint.read(fixture.oldStoreURL)
            fixture.followUp()
            let receipt = try #require(fixture.receipt)
            #expect(receipt.formatVersion == 1)
            #expect(receipt.origin == .moved)
            #expect(receipt.movedAt == LaunchFixture.movedAt)
            #expect(receipt.counts == Self.counts)
            #expect(receipt.oldFiles == files)
            #expect(receipt.comparison == .equal)
            #expect(receipt.confirmedAt == LaunchFixture.movedAt)
            #expect(receipt.launchesSinceConfirmed == 0)
            #expect(receipt.removalStartedAt == nil && receipt.copyFolderName == nil && receipt.oldStoreRemovedAt == nil)
            let after = try fixture.oldFiles()
            #expect(after["default.store"] == before["default.store"])
            #expect(after["default.store-wal"] == before["default.store-wal"])
        }
    }

    @Test func test_receipt_isCreated_withoutAnOldStore() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("store", to: fixture.location.storeURL)
            fixture.setTime(0)
            fixture.followUp()
            let expected = StoreMoveReceipt(origin: .created, movedAt: LaunchFixture.movedAt)
            #expect(fixture.receipt == expected)
            fixture.followUp()
            #expect(fixture.receipt == expected, "there is nothing to confirm or to count")
        }
    }

    /// Before the open there is no store of a new installation yet.
    @Test func test_receipt_isCreated_afterTheOpenOfANewStore() async throws {
        try await LaunchFixture.with { fixture in
            try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
            fixture.followUp()
            #expect(fixture.receipt?.origin == .created)
        }
    }

    /// A rollback had the main file of the moved store away, so the receipt comes after the open too.
    @Test func test_receipt_isMoved_whenTheNewStoreWasAwayAndThereIsAnOldOne() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            let away = fixture.group.appending(path: "away")
            try FileManager.default.moveItem(at: fixture.location.storeURL, to: away)
            let followUp = StoreMoveFollowUp(
                location: fixture.location, oldStoreURL: fixture.oldStoreURL, recoveryRoot: fixture.recoveryRoot,
                ops: .live, now: fixture.now, write: fixture.write, flush: fixture.flush
            )
            followUp.beforeOpen()
            #expect(fixture.receipt == nil)
            try FileManager.default.moveItem(at: away, to: fixture.location.storeURL)
            followUp.afterOpen(isNew: true)
            #expect(fixture.receipt?.origin == .moved)
            #expect(fixture.receipt?.confirmedAt != nil)
        }
    }

    /// After a loss of power a receipt without its store would block the app beside a complete old store.
    @Test func test_receipt_isWrittenOnlyAfterTheStoreIsOnDisk() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            #expect(Self.operationsUntilTheReceipt(fixture) == ["sync Group", "write store-move.json"])
        }
        try await LaunchFixture.with { fixture in
            try fixture.write("store", to: fixture.location.storeURL)
            #expect(Self.operationsUntilTheReceipt(fixture) == ["sync Store", "sync Group", "write store-move.json"])
        }
    }

    private static func operationsUntilTheReceipt(_ fixture: LaunchFixture) -> [String] {
        let recorder = MoveRecorder()
        fixture.write = recorder.write
        fixture.flush = recorder.sync
        fixture.followUp()
        let operations = recorder.operations.map(\.description)
        return Array(operations.prefix { !$0.hasPrefix("write") }) + operations.filter { $0.hasPrefix("write") }.prefix(1)
    }

    @Test(arguments: [true, false])
    func test_receipt_isNotWritten_whenTheFlushFails(hasOldStore: Bool) async throws {
        try await LaunchFixture.with { fixture in
            if hasOldStore { try fixture.makeMovedStore() } else { try fixture.write("store", to: fixture.location.storeURL) }
            fixture.flush = { _ in throw Injected() }
            fixture.followUp()
            #expect(!fixture.exists(fixture.location.receiptURL))

            fixture.flush = { _ in }
            fixture.followUp()
            #expect(fixture.receipt?.origin == (hasOldStore ? .moved : .created))
        }
    }

    @Test func test_receipt_isNotWritten_whenTheFlushAfterTheOpenFails() async throws {
        try await LaunchFixture.with { fixture in
            try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
            fixture.flush = { _ in throw Injected() }
            fixture.followUp()
            #expect(!fixture.exists(fixture.location.receiptURL))
        }
    }

    /// It can be a receipt that a newer build still needs.
    @Test(arguments: ["receipt", #"{"formatVersion":2,"origin":"moved","movedAt":5,"launchesSinceConfirmed":9}"#])
    func test_unreadableReceipt_isLeftAlone(content: String) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            try fixture.write(content, to: fixture.location.receiptURL)
            let before = try fixture.snapshot()
            fixture.setTime(LaunchFixture.threeDays * 10)
            for _ in 1...3 { fixture.followUp() }
            #expect(try fixture.snapshot() == before)
        }
    }

    // MARK: - The comparison

    /// Only the first comparison counts: later ones would compare what the user logged or deleted.
    @Test func test_differentStore_isNeverConfirmed_alsoWhenTheNumbersBecomeEqual() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            let complete = try MoveFixture.files(in: fixture.location.storeFolder)
            try Self.replaceNewStore(fixture, with: try Self.smallStore())
            fixture.followUp()
            #expect(fixture.receipt?.comparison == .different)
            #expect(fixture.receipt?.confirmedAt == nil)

            try Self.replaceNewStore(fixture, with: complete)
            fixture.setTime(LaunchFixture.threeDays * 10)
            let before = try fixture.snapshot()
            for _ in 1...4 { fixture.followUp() }
            #expect(fixture.receipt?.comparison == .different)
            let after = try fixture.snapshot()
            #expect(after.filter { !$0.key.hasSuffix("-shm") } == before.filter { !$0.key.hasSuffix("-shm") })
        }
    }

    @Test func test_laterNumbers_doNotTakeTheConfirmationBack() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            fixture.followUp()
            try Self.replaceNewStore(fixture, with: try Self.smallStore())
            fixture.followUp()
            #expect(fixture.receipt?.comparison == .equal)
            #expect(fixture.receipt?.confirmedAt == LaunchFixture.movedAt)
            #expect(fixture.receipt?.launchesSinceConfirmed == 1)
        }
    }

    @Test(arguments: [true, false])
    func test_unreadableStore_isNeverConfirmed(isTheOldOne: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            let url = isTheOldOne ? fixture.oldStoreURL : fixture.location.storeURL
            let complete = try Data(contentsOf: url)
            try StoreFailureFixture.removeSidecars(of: url)
            try fixture.write("not a database", to: url)
            fixture.followUp()
            #expect(fixture.receipt?.counts == (isTheOldOne ? nil : Self.counts))
            #expect(fixture.receipt?.comparison == .unreadable)
            #expect(fixture.receipt?.confirmedAt == nil)

            if !isTheOldOne { try complete.write(to: url) }
            fixture.setTime(LaunchFixture.threeDays * 10)
            for _ in 1...4 { fixture.followUp() }
            #expect(fixture.receipt?.confirmedAt == nil)
            #expect(fixture.exists(fixture.oldStoreURL))
        }
    }

    /// The store is open anyway, and the next launch compares.
    @Test func test_comparisonNotSaved_isDoneByTheNextLaunch() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            var writes = 0
            fixture.write = { data, url in
                writes += 1
                if writes > 1 { throw Injected() }
                try data.write(to: url, options: .atomic)
            }
            fixture.followUp()
            #expect(writes == 2)
            #expect(fixture.receipt?.comparison == nil)

            writes = 0
            fixture.setTime(60)
            fixture.followUp()
            #expect(fixture.receipt?.confirmedAt == LaunchFixture.movedAt.addingTimeInterval(60))
        }
    }

    @Test func test_launches_areCountedAfterTheConfirmation() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            for expected in 0...5 {
                fixture.followUp()
                #expect(fixture.receipt?.launchesSinceConfirmed == expected)
            }
            #expect(fixture.exists(fixture.oldStoreURL), "three days have not passed")
        }
    }

    // MARK: - Other stores

    private static func replaceNewStore(_ fixture: LaunchFixture, with files: [String: Data]) throws {
        try FileManager.default.removeItem(at: fixture.location.storeFolder)
        try FileManager.default.createDirectory(at: fixture.location.storeFolder, withIntermediateDirectories: true)
        for (name, data) in files { try data.write(to: fixture.location.storeFolder.appending(path: name)) }
    }

    /// Two drinks.
    private static func smallStore() throws -> [String: Data] {
        try StoreFailureFixture.withTemporaryDirectory { folder in
            try autoreleasepool { try RecoveredCopyFixture.Seed.v7.write(to: folder.appending(path: "default.store")) }
            #expect(StoreHandles.waitUntilClosed(under: folder))
            return try MoveFixture.files(in: folder)
        }
    }
}
