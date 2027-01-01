import Foundation
import OSLog
import SwiftData

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// What Delete Data removes of the move (ADR 0025, decision 7): the old store, confirmed or not, and the
/// folders of interrupted moves. Each of them is a copy of the history.
///
/// Call it after the delete is saved. It never touches the store that the app has open, and in the group
/// neither the store folder nor the lock file nor the marker. It needs no lock, because no widget reads
/// what it removes.
struct OldStoreRemoval {
    /// Nil without an App Group. Then there is only the old place, and so nothing to remove.
    let location: StoreLocation?
    /// The store that the app has open. The old store goes only if this is the one in the group; nil means
    /// that nobody knows.
    let liveStoreURL: URL?
    let ops: StoreFileOps
    let now: () -> Date
    /// Writes a file in one step.
    let write: (Data, URL) throws -> Void
    /// Forces a file or a folder to disk.
    let flush: (URL) throws -> Void

    /// True when no copy is left. The answer comes from the disk, and not from the steps before it. Each
    /// step runs, also after another one failed.
    func run() -> Bool {
        guard let location else { return true }
        let mover = StoreMover(
            source: location.oldStoreURL, targetFolder: location.storeFolder, ops: ops, available: nil
        )
        if isLive(location.storeURL) { removeOldStore(location) }
        mover.removeLeftovers()
        // A store that stays because it is not the open one, or because nobody knows which one is, is a copy too.
        let hasOldCopy = !isLive(location.oldStoreURL) && hasOldFiles(location)
        let hasGroupCopy = !isLive(location.storeURL)
            && !StoreFileSet(storeURL: location.storeURL).presentFiles(using: ops).isEmpty
        return !hasOldCopy && !hasGroupCopy && !mover.hasLeftover()
    }

    private func isLive(_ url: URL) -> Bool {
        liveStoreURL?.standardizedFileURL.path == url.standardizedFileURL.path
    }

    // MARK: - The old store

    private func removeOldStore(_ location: StoreLocation) {
        guard hasOldFiles(location) else { return finish(location) }
        // If the process ends below, or a file stays, the next launch then knows these files. Otherwise it
        // would take them for a changed store and offer the deleted drinks as a recovered copy.
        changeReceipt(location, createIfMissing: true) { receipt in
            receipt.oldFiles = try StoreFingerprint.read(location.oldStoreURL)
            receipt.oldStoreRemovedAt = nil
            receipt.copyFolderName = nil
            receipt.removalStartedAt = now()
        }
        // The main file first: without it nobody can open the rest.
        var count = 0
        for file in oldFiles(location) where ops.exists(file) {
            do {
                try ops.remove(file)
                count += 1
            } catch {
                log.error("Delete Data: old store file not removed: \(String(describing: type(of: error)), privacy: .public)")
            }
        }
        log.notice("Delete Data: old store files removed: \(count, privacy: .public)")
        if !hasOldFiles(location) { finish(location) }
    }

    /// Later launches then neither look for the old store nor take it for changed.
    private func finish(_ location: StoreLocation) {
        changeReceipt(location) { receipt in
            guard receipt.oldStoreRemovedAt == nil else { return }
            // After a loss of power the files could be back, so the removal reaches the disk first.
            try flush(location.oldStoreURL.deletingLastPathComponent())
            receipt.removalStartedAt = nil
            receipt.copyFolderName = nil
            receipt.oldStoreRemovedAt = now()
        }
    }

    private func oldFiles(_ location: StoreLocation) -> [URL] {
        StoreFileSet(storeURL: location.oldStoreURL).allURLs + [StoreStateFile.url(forStore: location.oldStoreURL)]
    }

    /// True also when nobody can tell.
    private func hasOldFiles(_ location: StoreLocation) -> Bool {
        do {
            let names = try ops.listDirectory(location.oldStoreURL.deletingLastPathComponent())
            return !Set(names).isDisjoint(with: oldFiles(location).map(\.lastPathComponent))
        } catch CocoaError.fileReadNoSuchFile {
            // iOS does not create this folder by itself.
            return false
        } catch {
            log.error("Delete Data: old place not listed: \(String(describing: type(of: error)), privacy: .public)")
            return true
        }
    }

    // MARK: - The receipt

    /// The receipt stays, because it proves that the group had a store. A failure is only logged: the user
    /// wants the drinks gone, with or without a receipt.
    private func changeReceipt(
        _ location: StoreLocation, createIfMissing: Bool = false, _ change: (inout StoreMoveReceipt) throws -> Void
    ) {
        let receipt: StoreMoveReceipt?
        switch StoreMoveReceipt.load(at: location.receiptURL) {
        case .loaded(let loaded): receipt = loaded
        case .missing where createIfMissing: receipt = nil
        case .missing, .unreadable: return
        }
        do {
            // As in `StoreMoveFollowUp`: a receipt must not reach the disk before its store.
            if receipt == nil { try flush(location.storeFolder.deletingLastPathComponent()) }
            var changed = receipt ?? StoreMoveReceipt(origin: .moved, movedAt: now())
            try change(&changed)
            guard changed != receipt else { return }
            try changed.save(to: location.receiptURL, write: write)
            try flush(location.receiptURL)
            try flush(location.receiptURL.deletingLastPathComponent())
        } catch {
            log.error("Delete Data: move receipt not changed: \(String(describing: type(of: error)), privacy: .public)")
        }
    }
}

// MARK: - Production

extension OldStoreRemoval {
    /// For the store that `container` has open.
    static func production(
        container: ModelContainer, location: StoreLocation? = .production()
    ) -> OldStoreRemoval {
        OldStoreRemoval(
            location: location, liveStoreURL: container.onlyStoreURL, ops: .live, now: { Date() },
            write: { try $0.write(to: $1, options: .atomic) }, flush: StoreMover.flushToDisk
        )
    }
}

extension ModelContainer {
    /// Where the store of this container is; nil when it has more than one.
    var onlyStoreURL: URL? { configurations.count == 1 ? configurations.first?.url : nil }
}
