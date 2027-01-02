import Foundation
import SwiftData

/// Allows at most one file-restructuring rollback per process (research Pitfall 3: a failed
/// `ModelContainer` may leave handles open). Production uses `shared`; tests pass their own.
final class RollbackGate {
    static let shared = RollbackGate()
    var didRollBack = false
    /// True once this process tried to open a container (ADR 0021).
    var didAttemptOpen = false
    /// True once this process opened the store in the App Group (ADR 0025).
    var didOpenInGroup = false
    /// What the opens of this process found before they repaired it; nil before the first one in the App
    /// Group. Only the Developer part of Settings shows it.
    var wrongClasses: [FileProtection.WrongClass]?
}

/// Everything `StoreOpenCoordinator` touches, injected so tests run against temporary roots
/// and scripted seams (plan 14-04). `production(...)` wires the real system.
struct StoreOpenEnvironment {
    var storeURL: URL
    /// Name of the app's current schema, derived from `MigrationPlan.schemas.last`.
    var currentAppSchema: String
    var build: BuildIdentity
    var backup: PreMigrationBackup
    var recoveryRoot: URL
    var ops: StoreFileOps
    var capacity: any StorageCapacityProviding
    var isProtectedDataAvailable: () -> Bool
    /// Read-only probes after a failed open (classification, corruption evidence).
    var probe: (URL) -> StoreProbeReport
    /// The live store's `Z_METADATA` digest when no other connection writes to it.
    var readDigest: (URL) -> String?
    /// The digest a store migrated to the current schema carries; nil when unknown.
    var currentSchemaDigest: () -> String?
    var open: () throws -> ModelContainer
    var writeState: (Data, URL) throws -> Void
    var now: () -> Date
    var rollbackGate: RollbackGate
    /// True when the plan's last stage is `.custom`. Its `didMigrate` runs after the store
    /// metadata already names the new schema (measured on iOS 27.2, plan 14-05), so a throw there
    /// leaves a store that looks migrated; the completed-migration guard must not apply then.
    var lastStageIsCustom = false
    /// True while no widget can read the store: the app holds the exclusive lock, or the store is at the
    /// old place. Without it no backup, restore or rollback starts (ADR 0025).
    var holdsExclusiveAccess: Bool

    var fileSet: StoreFileSet { StoreFileSet(storeURL: storeURL) }
    var stateURL: URL { StoreStateFile.url(forStore: storeURL) }

    static func currentSchemaName() -> String {
        MigrationPlan.schemas.last.map { String(describing: $0) } ?? "unknown"
    }

    static func production(
        schema: Schema,
        configuration: ModelConfiguration,
        protectedData: any ProtectedDataProviding,
        backupRoot: URL,
        recoveryRoot: URL,
        holdsExclusiveAccess: Bool
    ) -> StoreOpenEnvironment {
        StoreOpenEnvironment(
            storeURL: configuration.url,
            currentAppSchema: currentSchemaName(),
            build: BuildIdentity.current(),
            backup: PreMigrationBackup(
                root: backupRoot, ops: .live, verifyCopy: { QuiescentStoreReader.quickCheck($0) == .ok }
            ),
            recoveryRoot: recoveryRoot,
            ops: .live,
            capacity: SystemStorageCapacity(),
            isProtectedDataAvailable: { protectedData.isAvailable },
            probe: { StoreProbe.run(storeURL: $0) },
            readDigest: { QuiescentStoreReader.digest(at: $0) },
            currentSchemaDigest: { CurrentSchemaDigest.read(schema: schema) },
            open: { try StoreBootstrap.openContainer(schema: schema, configuration: configuration) },
            writeState: { data, url in try data.write(to: url, options: .atomic) },
            now: { Date() },
            rollbackGate: .shared,
            lastStageIsCustom: MigrationPlan.lastStageIsCustom,
            holdsExclusiveAccess: holdsExclusiveAccess
        )
    }
}
