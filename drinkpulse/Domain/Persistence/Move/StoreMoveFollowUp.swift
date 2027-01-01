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

    /// Right before the open, so that the numbers are those of the move.
    func beforeOpen() {
        guard ops.exists(location.storeURL), StoreMoveReceipt.load(at: location.receiptURL) == .missing else { return }
        _ = makeReceipt()
    }

    /// After a successful open, before anyone can change a record. `isNew` says that there was no store in
    /// the group before it.
    func afterOpen(isNew: Bool) {
        var receipt: StoreMoveReceipt
        switch StoreMoveReceipt.load(at: location.receiptURL) {
        case .loaded(let loaded):
            receipt = loaded
        case .missing:
            // Otherwise it failed before the open, and the next launch tries again.
            guard isNew, let new = makeReceipt() else { return }
            receipt = new
        case .unreadable:
            return
        }
        do {
            if recordLaunch(in: &receipt) { try save(receipt) }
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
                receipt.oldFiles = oldFiles
                receipt.counts = StoreRecordCounts.read(at: oldStoreURL)
            } else {
                try flush(location.storeFolder)
            }
            try flush(location.storeFolder.deletingLastPathComponent())
            try save(receipt)
            log.notice("Store move receipt written — origin: \(receipt.origin.rawValue, privacy: .public)")
            return receipt
        } catch {
            log.error("Store move receipt not written: \(String(describing: type(of: error)), privacy: .public)")
            return nil
        }
    }

    func save(_ receipt: StoreMoveReceipt) throws {
        try receipt.save(to: location.receiptURL, write: write)
    }

    /// The first launch compares the two stores, each later one is counted. True when the receipt changed.
    private func recordLaunch(in receipt: inout StoreMoveReceipt) -> Bool {
        // Without an old store there is nothing to confirm, and after its end nobody needs the number.
        guard receipt.origin == .moved, receipt.oldStoreRemovedAt == nil else { return false }
        if receipt.comparison == nil {
            let comparison = compare(with: receipt.counts)
            receipt.comparison = comparison
            receipt.confirmedAt = comparison == .equal ? now() : nil
            log.notice("New store compared with the old one: \(comparison.rawValue, privacy: .public)")
            return true
        }
        guard receipt.confirmedAt != nil else { return false }
        receipt.launchesSinceConfirmed += 1
        return true
    }

    private func compare(with old: StoreRecordCounts?) -> StoreMoveReceipt.Comparison {
        guard let old, let new = StoreRecordCounts.read(at: location.storeURL) else { return .unreadable }
        return new == old ? .equal : .different
    }
}
