import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// The follow-up of a move over real files. `followUp` stands for a launch that opened the store, without a
/// container, so that a test can run hundreds of them.
extension LaunchFixture {
    static let movedAt = Date(timeIntervalSince1970: 1_800_000_000)
    static let threeDays: TimeInterval = 259_200

    var oldStoreURL: URL { location.oldStoreURL }

    var receipt: StoreMoveReceipt? {
        if case .loaded(let receipt) = StoreMoveReceipt.load(at: location.receiptURL) { return receipt }
        return nil
    }

    func changeReceipt(_ change: (inout StoreMoveReceipt) -> Void) throws {
        var receipt = try #require(receipt)
        change(&receipt)
        try receipt.save(to: location.receiptURL) { try $0.write(to: $1, options: .atomic) }
    }

    /// An old store as a killed app leaves it, with all 300 drinks in the `-wal`, and its copy in the group.
    func makeMovedStore() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        try FileManager.default.createDirectory(at: location.storeFolder, withIntermediateDirectories: true)
        for (name, data) in image.files { try data.write(to: app.appending(path: name)) }
        for (name, data) in image.movedFiles { try data.write(to: location.storeFolder.appending(path: name)) }
        setTime(0)
    }

    /// Puts the time at `seconds` after the move.
    func setTime(_ seconds: TimeInterval) {
        now = { Self.movedAt.addingTimeInterval(seconds) }
    }

    func followUp(ops: StoreFileOps? = nil, oldStoreURL: URL? = nil) {
        followUp(ops: ops, oldStoreURL: oldStoreURL, duringOpen: {})
    }

    /// `duringOpen` changes the files where the container would open.
    func followUp(ops: StoreFileOps? = nil, oldStoreURL: URL? = nil, duringOpen: () throws -> Void) rethrows {
        let isNew = !exists(location.storeURL)
        let followUp = StoreMoveFollowUp(
            location: location, oldStoreURL: oldStoreURL ?? self.oldStoreURL, recoveryRoot: recoveryRoot,
            ops: ops ?? self.ops, now: now, write: write, flush: flush
        )
        let isUnusedCopy = followUp.beforeOpen()
        try duringOpen()
        followUp.afterOpen(isNew: isNew, isUnusedCopy: isUnusedCopy)
    }

    /// What Delete Data removes of the move while the app has the store at `live` open.
    func removal(live: URL?, ops: StoreFileOps? = nil, hasAppGroup: Bool = true) -> OldStoreRemoval {
        OldStoreRemoval(
            location: hasAppGroup ? location : nil, liveStoreURL: live, ops: ops ?? self.ops, now: now,
            write: write, flush: flush
        )
    }

    /// Confirmed, with one more launch, and three days old: the next launch removes the old store.
    func makeDue() throws {
        try makeMovedStore()
        followUp()
        followUp()
        #expect(receipt?.confirmedAt == Self.movedAt)
        #expect(receipt?.launchesSinceConfirmed == 1)
        setTime(Self.threeDays)
    }

    /// Main file, `-wal`, `-shm` and state file by name, as far as they are at the old place.
    func oldFiles() throws -> [String: Data] {
        try names(in: app).filter { $0.hasPrefix("default.store") }
            .reduce(into: [:]) { $0[$1] = try Data(contentsOf: app.appending(path: $1)) }
    }

    /// Without the `-shm`, which counting the records may change: it holds no data.
    func oldDataFiles() throws -> [String: Data] {
        try oldFiles().filter { !$0.key.hasSuffix("-shm") }
    }

    /// The files of the only recovered copy.
    func copyFiles() throws -> [String: Data] {
        let names = try names(in: recoveryRoot)
        #expect(names.count == 1)
        return try MoveFixture.files(in: recoveryRoot.appending(path: try #require(names.first)))
    }
}
