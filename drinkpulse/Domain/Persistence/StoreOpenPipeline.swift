import Foundation
import OSLog
import SwiftData

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// One open of the store by the app (ADR 0025): the placement, the lock, the coordinator, the marker for
/// the widget and the follow-up of the move, in this order. No way out of `open()` keeps the lock.
struct StoreOpenPipeline {
    /// Nil without an App Group.
    var location: StoreLocation?
    var oldStoreURL: URL
    var placement: StorePlacement.Environment
    /// The coordinator's environment for a store URL, and whether the app has exclusive access to it.
    var makeEnvironment: (_ storeURL: URL, _ holdsExclusiveAccess: Bool) -> StoreOpenEnvironment
    /// Forces a file or a folder to disk.
    var flush: (URL) throws -> Void = StoreMover.flushToDisk

    func open() async throws(StartupError) -> ModelContainer {
        let access = ExclusiveStoreAccess()
        defer { access.release() }
        let place = try await StorePlacement.resolve(
            location, oldStoreURL: oldStoreURL, access: access, environment: placement
        )
        switch (place, location) {
        case (.old(let url), _):
            log.notice("Store place: app container")
            return try coordinator(url, holdsExclusiveAccess: true).open()
        case (.group, let location?):
            log.notice("Store place: App Group")
            return try await openInGroup(location, access: access)
        case (.lost, _), (.group, nil):
            log.fault("Store open blocked — a store existed, and it is not where it should be")
            throw StartupError(diagnosis: .unknown, diagnostics: .empty, storeURL: location?.storeURL)
        }
    }

    // MARK: - In the App Group

    private func openInGroup(
        _ location: StoreLocation, access: ExclusiveStoreAccess
    ) async throws(StartupError) -> ModelContainer {
        let isNew = !placement.ops.exists(location.storeURL)
        if !access.isHeld, isNew || coordinator(location.storeURL, holdsExclusiveAccess: false).needsExclusiveAccess() {
            do {
                try await access.begin(
                    at: location, timeout: placement.openLockTimeout,
                    isProtectedDataAvailable: placement.isProtectedDataAvailable
                )
            } catch {
                throw StartupError(diagnosis: error.diagnosis, diagnostics: .empty, storeURL: location.storeURL)
            }
        }
        if isNew { try makeStoreFolder(location) }
        let coordinator = coordinator(location.storeURL, holdsExclusiveAccess: access.isHeld)
        let followUp = StoreMoveFollowUp(
            location: location, oldStoreURL: oldStoreURL, recoveryRoot: coordinator.env.recoveryRoot,
            ops: coordinator.env.ops, now: coordinator.env.now, write: coordinator.env.writeState, flush: flush
        )
        let isUnusedCopy = followUp.beforeOpen()
        let container = try coordinator.open()
        writeMarker(at: location.markerURL)
        // Once per process, because it counts launches.
        if !placement.rollbackGate.didOpenInGroup {
            placement.rollbackGate.didOpenInGroup = true
            followUp.afterOpen(isNew: isNew, isUnusedCopy: isUnusedCopy)
        }
        return container
    }

    private func coordinator(_ storeURL: URL, holdsExclusiveAccess: Bool) -> StoreOpenCoordinator {
        var environment = makeEnvironment(storeURL, holdsExclusiveAccess)
        // One gate for both: the placement asks whether the coordinator already tried to open.
        environment.rollbackGate = placement.rollbackGate
        return StoreOpenCoordinator(env: environment)
    }

    private func makeStoreFolder(_ location: StoreLocation) throws(StartupError) {
        do {
            try placement.ops.makeDirectory(location.storeFolder)
        } catch {
            log.error("Store folder not created: \(String(describing: type(of: error)), privacy: .public)")
            throw StartupError(diagnosis: .unknown, diagnostics: .empty, storeURL: location.storeURL)
        }
    }

    /// Only logs a failure: the store is open, and without a marker the widget asks to open the app.
    private func writeMarker(at url: URL) {
        let marker = StoreReadyMarker(schema: StoreSchemaName.current)
        guard StoreReadyMarker.read(at: url) != marker else { return }
        do {
            try marker.write(to: url)
        } catch {
            log.error("Store ready marker not written: \(String(describing: type(of: error)), privacy: .public)")
        }
    }
}

// MARK: - Production

extension StoreOpenPipeline {

    /// The app's own containers. Backups and recovered copies stay in Application Support, where no widget
    /// reads them.
    static func production(schema: Schema, protectedData: any ProtectedDataProviding) -> StoreOpenPipeline {
        let appSupport = URL.applicationSupportDirectory
        let location = StoreLocation.production()
        return StoreOpenPipeline(
            location: location,
            oldStoreURL: location?.oldStoreURL ?? appSupport.appending(path: "default.store", directoryHint: .notDirectory),
            placement: StorePlacement.Environment(
                isProtectedDataAvailable: { protectedData.isAvailable }, rollbackGate: .shared, ops: .live,
                capacity: SystemStorageCapacity(), moveLockTimeout: .seconds(2), openLockTimeout: .seconds(5)
            ),
            makeEnvironment: { url, holdsExclusiveAccess in
                StoreOpenEnvironment.production(
                    schema: schema, configuration: StoreBootstrap.productionConfiguration(schema: schema, url: url),
                    protectedData: protectedData, backupRoot: PreMigrationBackup.defaultRoot(),
                    recoveryRoot: StoreBootstrap.defaultRecoveryRoot()
                        ?? appSupport.appending(path: "RecoveredStores", directoryHint: .isDirectory),
                    holdsExclusiveAccess: holdsExclusiveAccess
                )
            }
        )
    }
}
