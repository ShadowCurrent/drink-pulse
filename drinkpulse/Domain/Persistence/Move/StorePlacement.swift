import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// Which store this launch opens (ADR 0025; the table "How a launch decides" in plan 0059).
enum StorePlacement: Equatable {
    /// The store in the App Group. Without any store the open creates it there.
    case group(URL)
    /// The store in the app container, as before the move.
    case old(URL)
    /// Data existed or may exist, and it is not where it should be. Nothing may be opened or changed.
    case lost

    /// What the decision and the move need from outside.
    struct Environment {
        var isProtectedDataAvailable: () -> Bool
        var rollbackGate: RollbackGate
        var ops: StoreFileOps
        var capacity: any StorageCapacityProviding
        /// How long the move waits for a widget. The old store works too, so this is short.
        var moveLockTimeout: Duration
        /// How long everything waits that the app cannot open without: a migration, a restore, the first store.
        var openLockTimeout: Duration
    }

    /// Decides and, if it is due, moves the old store. Changes files in the group only with `access`, which it
    /// then leaves held for the migration after the move. The exception are folders of an interrupted move:
    /// only the app knows them.
    static func resolve(
        _ location: StoreLocation?, oldStoreURL: URL, access: ExclusiveStoreAccess, environment: Environment
    ) async throws(StartupError) -> StorePlacement {
        // On a locked iPhone every answer would be a guess, and the old store could open beside a live new one.
        guard environment.isProtectedDataAvailable() else {
            throw StartupError(diagnosis: .locked, diagnostics: .empty, storeURL: nil)
        }
        let placement: StorePlacement
        if let location {
            placement = try await StorePlacementDecision(
                location: location, oldStoreURL: oldStoreURL, access: access, environment: environment
            ).run()
        } else {
            let receiptURL = oldStoreURL.deletingLastPathComponent().appending(path: StoreLocation.receiptName)
            let isLost = environment.ops.exists(receiptURL) || OldStore.look(at: oldStoreURL, ops: environment.ops) == .vanished
            placement = isLost ? .lost : .old(oldStoreURL)
        }
        guard environment.isProtectedDataAvailable() else {
            throw StartupError(diagnosis: .locked, diagnostics: .empty, storeURL: nil)
        }
        return placement
    }
}

/// What the files at the old place say. The app writes a state file only for a store that existed, so one
/// without a main file is never a new installation.
private enum OldStore {
    case none
    case settled
    /// The coordinator has to go on with it. In a rollback the main file can be away: it comes back from
    /// the backup.
    case unsettled
    /// A journal or a failure marker and no main file, outside a rollback. The coordinator blocks it.
    case unsettledWithoutStore
    /// No main file, and no state that says how to go on.
    case vanished

    static func look(at storeURL: URL, ops: StoreFileOps) -> OldStore {
        let hasMainFile = ops.exists(storeURL)
        switch StoreStateFile.load(at: StoreStateFile.url(forStore: storeURL)) {
        case .fresh: return hasMainFile ? .settled : .none
        case .unreadable: return hasMainFile ? .unsettled : .vanished
        case .loaded(let state):
            if case .rollingBack = state.journal?.phase { return .unsettled }
            guard state.journal == nil, state.failure == nil else { return hasMainFile ? .unsettled : .unsettledWithoutStore }
            return hasMainFile ? .settled : .vanished
        }
    }
}

/// One pass through the table. `look()` only reads; `run()` does what it found.
private struct StorePlacementDecision {
    let location: StoreLocation
    let oldStoreURL: URL
    let access: ExclusiveStoreAccess
    let environment: StorePlacement.Environment

    private enum Finding {
        case decided(StorePlacement)
        /// A first launch was cut off before its store existed.
        case emptyFolder(hasOldStore: Bool)
        /// A settled old store, and nothing in the group.
        case movable
    }

    private var ops: StoreFileOps { environment.ops }
    private var group: StorePlacement { .group(location.storeURL) }
    private var old: StorePlacement { .old(oldStoreURL) }

    func run() async throws(StartupError) -> StorePlacement {
        // A container of an earlier open in this process could still have the files open.
        guard !environment.rollbackGate.didAttemptOpen else { return answerWithoutChanges(look()) }
        if ops.exists(location.storeURL) { mover().removeLeftovers() }

        var finding = look()
        if case .emptyFolder(let hasOldStore) = finding {
            guard try await removeEmptyFolder(hasOldStore: hasOldStore) else { return old }
            finding = look()
        }
        guard case .movable = finding else { return answerWithoutChanges(finding) }
        return try await move()
    }

    // MARK: - Looking

    private func look() -> Finding {
        if ops.exists(location.storeURL) { return .decided(group) }
        let hasFolder = ops.exists(location.storeFolder)
        if hasFolder {
            switch StoreStateFile.load(at: StoreStateFile.url(forStore: location.storeURL)) {
            case .loaded(let state) where state.journal != nil: return .decided(group)
            // The app writes this file only for a store that existed, so a first launch was not cut off here.
            case .loaded, .unreadable: return .decided(.lost)
            case .fresh: guard isStoreFolderEmpty() else { return .decided(.lost) }
            }
        }
        if ops.exists(location.receiptURL) { return .decided(.lost) }

        let oldStore = OldStore.look(at: oldStoreURL, ops: ops)
        switch oldStore {
        case .vanished: return .decided(.lost)
        // A leftover of a move is then the last copy.
        case .none, .unsettledWithoutStore: if mover().hasLeftoverWithStore() { return .decided(.lost) }
        case .settled, .unsettled: break
        }
        if hasFolder { return .emptyFolder(hasOldStore: oldStore != .none) }
        switch oldStore {
        case .none: return .decided(group)
        case .settled: return .movable
        case .unsettled, .unsettledWithoutStore, .vanished: return .decided(old)
        }
    }

    /// A cut-off first launch leaves nothing in the folder. Anything else may be the rest of a store.
    private func isStoreFolderEmpty() -> Bool {
        do {
            return try ops.listDirectory(location.storeFolder).isEmpty
        } catch {
            log.error("Store folder could not be listed: \(String(describing: type(of: error)), privacy: .public)")
            return false
        }
    }

    private func answerWithoutChanges(_ finding: Finding) -> StorePlacement {
        switch finding {
        case .decided(let placement): placement
        case .emptyFolder(let hasOldStore): hasOldStore ? old : group
        case .movable: old
        }
    }

    // MARK: - Changing files

    /// False when the folder stays and the old store has to do for this launch.
    private func removeEmptyFolder(hasOldStore: Bool) async throws(StartupError) -> Bool {
        guard try await beginAccess(orUseOldStore: hasOldStore) else { return false }
        do {
            try ops.remove(location.storeFolder)
            log.notice("Empty store folder of a cut-off launch removed")
            return true
        } catch {
            log.error("Empty store folder not removed: \(String(describing: type(of: error)), privacy: .public)")
            guard hasOldStore else { throw StartupError(diagnosis: .unknown, diagnostics: .empty, storeURL: location.storeURL) }
            return false
        }
    }

    private func move() async throws(StartupError) -> StorePlacement {
        guard try await beginAccess(orUseOldStore: true) else { return old }
        // First, so that their space counts as free.
        mover().removeLeftovers()
        let available = environment.capacity.availableForImportantUsage(at: location.storeFolder.deletingLastPathComponent())
        do {
            try mover(available: available).run()
            return group
        } catch {
            // Only says that this run did not create the store in the group, so the files decide.
            log.error("Store stays for this launch: \(String(describing: error), privacy: .public)")
            return answerWithoutChanges(look())
        }
    }

    /// False when the old store can be used instead: a move that cannot be done never blocks (ADR 0025,
    /// decision 6). A marker that stays does no harm then, because there is no store next to it. Without an
    /// old store the app has nothing else to open, so it waits longer.
    private func beginAccess(orUseOldStore hasOldStore: Bool) async throws(StartupError) -> Bool {
        do {
            try await access.begin(
                at: location, timeout: hasOldStore ? environment.moveLockTimeout : environment.openLockTimeout,
                isProtectedDataAvailable: environment.isProtectedDataAvailable
            )
            return true
        } catch {
            switch error {
            case .lock, .markerNotRemoved:
                if hasOldStore { return false }
            case .deviceLocked:
                break
            }
            throw StartupError(diagnosis: error.diagnosis, diagnostics: .empty, storeURL: location.storeURL)
        }
    }

    private func mover(available: Int64? = nil) -> StoreMover {
        StoreMover(source: oldStoreURL, targetFolder: location.storeFolder, ops: ops, available: available)
    }
}
