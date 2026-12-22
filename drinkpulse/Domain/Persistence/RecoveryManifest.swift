import Foundation

/// `manifest.json` inside a recovery folder (REC-11, D-16, D-17). The format ships to devices
/// and Phase 15 reads it: keep `formatVersion` and decode tolerantly.
nonisolated struct RecoveryManifest: Codable, Equatable, Sendable {
    enum Kind: String, Codable, Sendable {
        /// Failed-migration files kept for diagnosis; not user data.
        case evidence
        /// A data-bearing copy the user still has to handle.
        case snapshot
    }

    static let fileName = "manifest.json"

    var formatVersion = 1
    var kind: Kind
    var createdBuild: BuildIdentity?
    var handledAt: Date?

    /// A missing or undecodable manifest reads as an unhandled snapshot. Reading never writes, so
    /// a folder from before v1.5 has no manifest until the user handles the copy.
    static func read(in folder: URL) -> RecoveryManifest {
        let url = folder.appendingPathComponent(fileName)
        guard let data = try? Data(contentsOf: url),
              let manifest = try? JSONDecoder().decode(RecoveryManifest.self, from: data) else {
            return RecoveryManifest(kind: .snapshot, createdBuild: nil, handledAt: nil)
        }
        return manifest
    }

    /// Atomic write. Two callers: the rollback for a new evidence folder (`StoreRollback`), and
    /// `RecoveredCopyCatalog.markHandled` each time the user handles a copy.
    func write(to folder: URL) throws {
        try JSONEncoder().encode(self).write(to: folder.appendingPathComponent(Self.fileName), options: .atomic)
    }
}
