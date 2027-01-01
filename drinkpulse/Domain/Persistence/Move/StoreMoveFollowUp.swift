import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// What a launch does about the move beside the open itself (ADR 0025, decisions 7 and 8): it writes the
/// receipt, confirms the new store, and later removes the old one or keeps it as a recovered copy.
///
/// Call it only with the store in the App Group. Nothing here throws: the store opens without it, and the
/// next launch goes on where this one stopped. It needs no lock, because no widget reads the old place.
struct StoreMoveFollowUp {
    let location: StoreLocation
    let oldStoreURL: URL
    let recoveryRoot: URL
    let ops: StoreFileOps
    let now: () -> Date
    /// Writes a file in one step.
    let write: (Data, URL) throws -> Void
    /// Forces a file or a folder to disk.
    let flush: (URL) throws -> Void

    /// Right before the open, so that the numbers are those of the move. Returns whether the new store is
    /// still the unused copy of the old one. Only then does a comparison after the open prove anything.
    func beforeOpen() -> Bool {
        guard ops.exists(location.storeURL) else { return false }
        switch StoreMoveReceipt.load(at: location.receiptURL) {
        case .missing: return makeReceipt()?.oldFiles != nil
        // Reading both stores takes time, so only while the answer matters.
        case .loaded(let receipt): return receipt.isWaitingForComparison && isUnusedCopy()
        case .unreadable: return false
        }
    }

    /// After a successful open, before anyone can change a record. `isNew` says that there was no store in
    /// the group before it, and `isUnusedCopy` is the answer of `beforeOpen`.
    func afterOpen(isNew: Bool, isUnusedCopy: Bool) {
        var receipt: StoreMoveReceipt
        var canCompare = isUnusedCopy
        switch StoreMoveReceipt.load(at: location.receiptURL) {
        case .loaded(let loaded):
            receipt = loaded
        case .missing:
            // Otherwise it failed before the open, and the next launch tries again.
            guard isNew, let new = makeReceipt() else { return }
            receipt = new
            canCompare = new.oldFiles != nil
        case .unreadable:
            return
        }
        do {
            if recordLaunch(in: &receipt, canCompare: canCompare) { try save(receipt) }
            let oldFiles = try StoreFingerprint.read(oldStoreURL)
            switch OldStoreRetention.decision(receipt: receipt, oldFiles: oldFiles, now: now()) {
            case .keep:
                if oldFiles.main == nil, oldFiles != receipt.expectedOldFiles {
                    log.error("Old store has no main file, and the app did not remove it")
                }
            case .remove:
                try removeOldStore(receipt)
            case .preserveAsCopy:
                try preserveOldStore(receipt)
            }
        } catch {
            log.error("Move follow-up stopped: \(String(describing: type(of: error)), privacy: .public)")
        }
    }

    // MARK: - The receipt

    /// Nil when it could not be written. The store has to be on disk first: after a loss of power, a receipt
    /// without its store would block the app.
    private func makeReceipt() -> StoreMoveReceipt? {
        do {
            let oldFiles = try StoreFingerprint.read(oldStoreURL)
            var receipt = StoreMoveReceipt(origin: .created, movedAt: now())
            if oldFiles.main != nil {
                receipt.origin = .moved
                // An older build can have changed the old store since the move. Without `oldFiles` it then
                // becomes a recovered copy.
                if isUnusedCopy() {
                    receipt.oldFiles = oldFiles
                    receipt.counts = StoreRecordCounts.read(at: oldStoreURL)
                } else {
                    log.error("Old and new store differ before the receipt")
                }
            } else {
                try flush(location.storeFolder)
            }
            try flush(location.storeFolder.deletingLastPathComponent())
            // iOS creates no Application Support, and with the store in the group nothing else does.
            try ops.makeDirectory(location.receiptURL.deletingLastPathComponent())
            try save(receipt)
            log.notice("Store move receipt written — origin: \(receipt.origin.rawValue, privacy: .public)")
            return receipt
        } catch {
            log.error("Store move receipt not written: \(String(describing: type(of: error)), privacy: .public)")
            return nil
        }
    }

    /// The mover copied these two files, and every change to a store changes one of them.
    private func isUnusedCopy() -> Bool {
        let old = StoreFileSet(storeURL: oldStoreURL), new = StoreFileSet(storeURL: location.storeURL)
        return ["", "-wal"].allSatisfy { ops.isSame(old.url(suffix: $0), new.url(suffix: $0)) }
    }

    func save(_ receipt: StoreMoveReceipt) throws {
        try receipt.save(to: location.receiptURL, write: write)
    }

    /// The first launch compares the two stores, each later one is counted. True when the receipt changed.
    private func recordLaunch(in receipt: inout StoreMoveReceipt, canCompare: Bool) -> Bool {
        if receipt.isWaitingForComparison {
            // An earlier launch could not save its result. Equal numbers could be a lost drink and a new one.
            let comparison = canCompare ? compare(with: receipt.counts) : .unreadable
            receipt.comparison = comparison
            receipt.confirmedAt = comparison == .equal ? now() : nil
            log.notice("New store compared with the old one: \(comparison.rawValue, privacy: .public)")
            return true
        }
        // After the end of the old store nobody needs the number.
        guard receipt.confirmedAt != nil, receipt.oldStoreRemovedAt == nil else { return false }
        receipt.launchesSinceConfirmed += 1
        return true
    }

    private func compare(with old: StoreRecordCounts?) -> StoreMoveReceipt.Comparison {
        guard let old, let new = StoreRecordCounts.read(at: location.storeURL) else { return .unreadable }
        return new == old ? .equal : .different
    }
}
