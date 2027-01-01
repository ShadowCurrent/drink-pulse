import Foundation
import SwiftData
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

struct StoreBootstrap {

    enum RecoveryError: Error {
        /// The Application Support directory could not be resolved, so no snapshot location exists.
        case recoveryLocationUnavailable
    }

    nonisolated static let cloudKitContainerID = "iCloud.com.drinkpulse.app"

    @MainActor
    static func productionConfiguration(schema: Schema) -> ModelConfiguration {
        // Keep `.none`. The default `.automatic` moves the store into the app's App Group container as
        // soon as the app has such an entitlement: the app then opens an empty store there, and the
        // user's history in Application Support looks lost.
        ModelConfiguration(schema: schema, isStoredInMemoryOnly: false, groupContainer: .none)
    }

    /// The plain open: live schema plus `MigrationPlan`, no catch, no file action.
    @MainActor
    static func openContainer(schema: Schema, configuration: ModelConfiguration) throws -> ModelContainer {
        try ModelContainer(for: schema, migrationPlan: MigrationPlan.self, configurations: [configuration])
    }

    /// Opens the store through the safety-net pipeline (`StoreOpenCoordinator`, plan 14-04):
    /// pending-migration backup and journal before the open, probe-decided handling of a failed
    /// open. Throws only `StartupError`. Tests pass temporary roots so nothing is written into
    /// the host app's Application Support.
    @MainActor
    static func makeContainer(
        schema: Schema,
        configuration: ModelConfiguration,
        protectedData: any ProtectedDataProviding = SystemProtectedData(),
        backupRoot: URL = PreMigrationBackup.defaultRoot(),
        recoveryRoot: URL? = nil
    ) throws -> ModelContainer {
        let environment = StoreOpenEnvironment.production(
            schema: schema, configuration: configuration, protectedData: protectedData,
            backupRoot: backupRoot,
            recoveryRoot: recoveryRoot ?? defaultRecoveryRoot() ?? URL.applicationSupportDirectory
                .appendingPathComponent("RecoveredStores", isDirectory: true),
            holdsExclusiveAccess: true
        )
        return try StoreOpenCoordinator(env: environment).open()
    }

    // MARK: - Internal (nonisolated — FileManager only)

    nonisolated static func defaultRecoveryRoot() -> URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("RecoveredStores", isDirectory: true)
    }

    /// Moves the store's file set into a snapshot folder under `recoveryRoot` and returns that
    /// folder. Only the failed-migration rollback calls it (`StoreRollback`, plan 14-04), with a
    /// `folderName` already recorded in the journal; without one a timestamped name is made. It
    /// never deletes an older snapshot folder (REC-11, D-17).
    ///
    /// `moveItem` defaults to `FileManager.moveItem(at:to:)`; tests inject a failing mover to
    /// exercise the rollback paths, which cannot be reproduced reliably with real file permissions.
    @discardableResult
    nonisolated static func recoverStore(
        at storeURL: URL,
        recoveryRoot: URL? = nil,
        folderName: String? = nil,
        moveItem: (URL, URL) throws -> Void = { try FileManager.default.moveItem(at: $0, to: $1) }
    ) throws -> URL {
        let fm = FileManager.default
        guard let recoveryRoot = recoveryRoot ?? defaultRecoveryRoot() else {
            throw RecoveryError.recoveryLocationUnavailable
        }
        try fm.createDirectory(at: recoveryRoot, withIntermediateDirectories: true)

        // Second-resolution timestamps alone collide when two recoveries land in the same
        // second, so every snapshot gets a short random suffix as well.
        let timestamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let destination = recoveryRoot.appendingPathComponent(
            folderName ?? "\(timestamp)-\(UUID().uuidString.prefix(8))", isDirectory: true
        )
        try fm.createDirectory(at: destination, withIntermediateDirectories: true)

        // All-or-nothing, best effort: a main file without its WAL (or a WAL left behind next to
        // a fresh store) is worse than no move, so a failure triggers `rollBack`, which states
        // what is guaranteed afterwards.
        var moved: [(from: URL, to: URL)] = []
        do {
            for source in storeFiles(of: storeURL) {
                guard fm.fileExists(atPath: source.path) else { continue }
                let target = destination.appendingPathComponent(source.lastPathComponent)
                try moveItem(source, target)
                moved.append((from: source, to: target))
            }
        } catch {
            let rolledBack = rollBack(
                moved: moved, storeURL: storeURL, destination: destination, moveItem: moveItem
            )
            // Remove the empty snapshot folder only after a complete rollback, so a failed
            // rollback never deletes the files it could not restore.
            if rolledBack {
                try? fm.removeItem(at: destination)
            }
            log.error("Store move-aside failed — category: recovery, rolled back: \(rolledBack, privacy: .public)")
            throw error
        }

        log.error("Store files moved to RecoveredStores snapshot — category: recovery")
        return destination
    }

    /// Removes every recovered copy with its read marker (Delete All Data). True when nothing
    /// remains, also when there was nothing. Only the folder itself is removed, never its parent.
    nonisolated static func clearRecoveredStores(root: URL?) -> Bool { removeFolder(root) }

    /// Removes the backups made before a migration, which hold the full history too. The state file
    /// still names the last one, but a new backup is made when the folder is missing.
    nonisolated static func clearPreMigrationBackups(root: URL?) -> Bool { removeFolder(root) }

    /// Without a known location nothing was removed, so that counts as a failure.
    private nonisolated static func removeFolder(_ root: URL?) -> Bool {
        guard let root else {
            log.error("Folder of the copies has no known location")
            return false
        }
        do {
            try FileManager.default.removeItem(at: root)
            return true
        } catch CocoaError.fileNoSuchFile {
            return true
        } catch {
            log.error("Folder of the copies not removed: \(String(describing: type(of: error)), privacy: .public)")
            return false
        }
    }

    /// The main store file, its WAL and its shared-memory file, in move order.
    nonisolated static func storeFiles(of storeURL: URL) -> [URL] {
        StoreFileSet(storeURL: storeURL).allURLs
    }

    /// Undoes a partial move-aside after a `moveItem` call threw. Returns whether the rollback was
    /// complete.
    ///
    /// Guarantee, for every failure (pinned by `StoreBootstrapTests+Rollback`): nothing is
    /// deleted, and each store file is either at the live path or in the `destination` snapshot.
    /// - Complete rollback (`true`): every moved file is back at the live path.
    /// - Incomplete rollback (`false`): a restore failed, so every store file still at the live
    ///   path is moved into `destination`. Afterwards the live path holds only files whose move
    ///   into the snapshot failed, and the caller keeps the snapshot folder.
    ///
    /// Best effort: a file whose move keeps failing cannot be handled here and is only logged.
    nonisolated private static func rollBack(
        moved: [(from: URL, to: URL)],
        storeURL: URL,
        destination: URL,
        moveItem: (URL, URL) throws -> Void
    ) -> Bool {
        for entry in moved.reversed() {
            do {
                try moveItem(entry.to, entry.from)
            } catch {
                for source in storeFiles(of: storeURL)
                where FileManager.default.fileExists(atPath: source.path) {
                    do {
                        try moveItem(source, destination.appendingPathComponent(source.lastPathComponent))
                    } catch {
                        log.error("Store rollback could not move a file into the snapshot — category: recovery")
                    }
                }
                return false
            }
        }
        return true
    }
}
