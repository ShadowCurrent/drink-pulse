import Foundation

/// The persistent store state kept in one atomic JSON file next to the store (REC-06,
/// research Pattern 6). The format ships to devices: keep `formatVersion`, decode
/// tolerantly, and treat a newer format as unreadable (pending-unknown, never destructive).
nonisolated struct StoreState: Codable, Equatable, Sendable {
    static let currentFormatVersion = 1

    var formatVersion: Int = StoreState.currentFormatVersion
    var schemaMarker: SchemaMarker?
    var journal: MigrationJournal?
    var failure: FailureMarker?
    var lastBackup: BackupRecord?

    /// Why the next open must be treated as a pending migration (D-04).
    enum PendingReason: Equatable, Sendable {
        case noMarker, schemaChanged, metadataUnreadable, digestChanged, stateUnreadable
    }

    /// Pending-migration check without hardcoded digests (research Pattern 5).
    /// - Parameters:
    ///   - currentAppSchema: the app's current schema name, supplied by the caller
    ///     (derived from `MigrationPlan.schemas.last`), never hardcoded here.
    ///   - fileDigest: the store's `Z_METADATA` digest; `nil` means the read failed.
    /// - Returns: `nil` when no migration is pending.
    static func pendingReason(
        load: StoreStateFile.LoadResult,
        storeExists: Bool,
        currentAppSchema: String,
        fileDigest: String?
    ) -> PendingReason? {
        guard storeExists else { return nil }
        let state: StoreState
        switch load {
        case .unreadable: return .stateUnreadable
        case .fresh: return .noMarker
        case .loaded(let loaded): state = loaded
        }
        guard let marker = state.schemaMarker else { return .noMarker }
        guard marker.appSchema == currentAppSchema else { return .schemaChanged }
        guard let fileDigest else { return .metadataUnreadable }
        guard fileDigest == marker.fileDigest else { return .digestChanged }
        return nil
    }
}

/// The schema the store was last opened with, and the file digest read after that open.
nonisolated struct SchemaMarker: Codable, Equatable, Sendable {
    var appSchema: String
    var fileDigest: String?
}

/// Written before a migrating open and cleared together with the new marker on success
/// (research Pattern 6, Pitfall 1).
nonisolated struct MigrationJournal: Codable, Equatable, Sendable {
    var phase: JournalPhase
    var fromSchema: String
    var fromDigest: String?
    var build: BuildIdentity
    var backupFolderName: String
    /// True while a rollback cleans up after a killed process and not after a failed migration
    /// (ADR 0021): the finished rollback leaves no failure marker and the launch goes on.
    /// Optional, so a state file of an older build still decodes.
    var processWasKilled: Bool?
}

nonisolated enum JournalPhase: Codable, Equatable, Sendable {
    case opening
    case rollingBack(evidenceFolderName: String)
}

/// A recorded open failure that blocks retries on the same build (D-07, REC-05).
nonisolated struct FailureMarker: Codable, Equatable, Sendable {
    var kind: FailureKind
    var build: BuildIdentity
    var evidenceFolderName: String?
    var outOfSpaceRetriesUsed: Int
}

nonisolated enum FailureKind: String, Codable, Equatable, Sendable {
    case migrationFailed, outOfSpace
}

/// The single verified pre-migration backup (D-18).
nonisolated struct BackupRecord: Codable, Equatable, Sendable {
    var folderName: String
    var fromSchema: String
    var fromDigest: String?
}
