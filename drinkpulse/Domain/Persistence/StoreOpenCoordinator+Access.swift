import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// The lock between the app and the widget (ADR 0025), as far as the coordinator has to know it. The
/// caller takes the lock. The coordinator only refuses to start a migration, a backup, a restore or a
/// rollback without it, so that no later change can forget it.
extension StoreOpenCoordinator {

    /// True when the next `open()` may change the store files: with a journal, a failure marker, a pending
    /// migration or an unreadable state file. Only reads.
    func needsExclusiveAccess() -> Bool {
        let load = StoreStateFile.load(at: env.stateURL)
        switch load {
        case .unreadable:
            return true
        case .loaded(let state) where state.journal != nil || state.failure != nil:
            return true
        case .loaded, .fresh:
            guard env.ops.exists(env.storeURL) else { return false }
            return StoreState.pendingReason(
                load: load, storeExists: true, currentAppSchema: env.currentAppSchema,
                fileDigest: env.readDigest(env.storeURL)
            ) != nil
        }
    }

    func requireExclusiveAccess(state: StoreState) throws(StartupError) {
        guard env.holdsExclusiveAccess else { throw accessMissing(state: state) }
    }

    func accessMissing(state: StoreState) -> StartupError {
        log.error("Store files not changed — no exclusive access")
        return failure(.storeBusy, state: state)
    }
}
