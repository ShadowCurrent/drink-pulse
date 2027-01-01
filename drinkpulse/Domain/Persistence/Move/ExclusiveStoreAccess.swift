import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// The exclusive lock of one open of the app (ADR 0025). Taken once and kept until `release()`, so that
/// one hold covers the move and the migration after it.
final class ExclusiveStoreAccess {
    enum Failure: Error, Equatable {
        case lock(StoreLockError)
        /// The iPhone was locked during the wait.
        case deviceLocked
        /// The widget would go on to trust files that are about to change.
        case markerNotRemoved

        func startupError(storeURL: URL) -> StartupError {
            switch self {
            case .lock(.busy): StartupError(diagnosis: .storeBusy, diagnostics: .empty, storeURL: storeURL)
            case .deviceLocked: StartupError(diagnosis: .locked, diagnostics: .empty, storeURL: storeURL)
            case .lock: StartupError(blockedAt: .lockFailed, storeURL: storeURL)
            case .markerNotRemoved: StartupError(blockedAt: .markerNotRemoved, storeURL: storeURL)
            }
        }
    }

    /// How long the last try of this process waited for the lock, also one that failed. Only the Developer
    /// part of Settings shows it.
    private(set) static var lastWait: Duration?

    private var lock: StoreLock?

    /// The lock is taken and the marker is gone.
    var isHeld: Bool { lock != nil }

    /// Waits for the lock and then removes the marker. An error means that no file in the group may
    /// change; a lock taken by this call is free again then. A hold from before stays until `release()`.
    func begin(
        at location: StoreLocation, timeout: Duration, isProtectedDataAvailable: () -> Bool
    ) async throws(Failure) {
        let wasHeld = isHeld
        if !wasHeld {
            let start = ContinuousClock.now
            defer { Self.lastWait = start.duration(to: .now) }
            do {
                lock = try await StoreLock.acquire(.exclusive, at: location.lockURL, creating: true, timeout: timeout)
            } catch {
                log.error("Store lock not acquired: \(String(describing: error), privacy: .public)")
                throw .lock(error)
            }
        }
        do {
            try prepare(location, isProtectedDataAvailable: isProtectedDataAvailable)
        } catch {
            if !wasHeld { release() }
            throw error
        }
    }

    private func prepare(_ location: StoreLocation, isProtectedDataAvailable: () -> Bool) throws(Failure) {
        guard isProtectedDataAvailable() else { throw .deviceLocked }
        do {
            try StoreReadyMarker.remove(at: location.markerURL)
        } catch {
            log.error("Store ready marker not removed: \(String(describing: type(of: error)), privacy: .public)")
            throw .markerNotRemoved
        }
    }

    func release() {
        lock?.release()
        lock = nil
    }
}
