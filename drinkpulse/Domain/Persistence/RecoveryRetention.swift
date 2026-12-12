import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// Which recovery folders may be deleted automatically (REC-11, D-16, D-17, research
/// Pattern 7). Evidence goes only after a successful open on a different build; a snapshot
/// only 30 days after the user handled it. Nothing else is ever deleted.
nonisolated enum RecoveryRetention {
    static let snapshotRetention: TimeInterval = 30 * 86_400

    static func deletableFolderNames(
        _ folders: [(name: String, manifest: RecoveryManifest)], now: Date, currentBuild: BuildIdentity
    ) -> [String] {
        folders.filter { isDeletable($0.manifest, now: now, currentBuild: currentBuild) }.map(\.name)
    }

    /// Removes the deletable folders under `root`. Call only after a successful open.
    static func prune(root: URL, now: Date, currentBuild: BuildIdentity, ops: StoreFileOps = .live) {
        guard let names = try? ops.listDirectory(root) else { return } // No root: nothing to prune.
        let folders = names.map { (name: $0, manifest: RecoveryManifest.read(in: root.appendingPathComponent($0))) }
        for name in deletableFolderNames(folders, now: now, currentBuild: currentBuild) {
            do { try ops.remove(root.appendingPathComponent(name)) } catch { log.error("Recovery folder prune failed") }
        }
    }

    private static func isDeletable(_ manifest: RecoveryManifest, now: Date, currentBuild: BuildIdentity) -> Bool {
        switch manifest.kind {
        case .evidence:
            guard let created = manifest.createdBuild else { return false }
            return created != currentBuild
        case .snapshot:
            guard let handledAt = manifest.handledAt else { return false }
            return now >= handledAt.addingTimeInterval(snapshotRetention)
        }
    }
}
