import Foundation
import OSLog

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// One recovered copy the user can act on (REC-08).
nonisolated struct RecoveredCopyEntry: Identifiable, Equatable, Sendable {
    /// The folder name. Only for calls back into `RecoveredCopyCatalog`: never shown and never logged.
    let id: String
    /// When the data was set aside, read from the folder name. Nil for any other name.
    let setAsideAt: Date?
    /// When the user last restored, exported or dismissed the copy.
    let handledAt: Date?

    /// From this date `RecoveryRetention` may delete the copy. Nil while it is unhandled.
    var deletedAfter: Date? { handledAt?.addingTimeInterval(RecoveryRetention.snapshotRetention) }
}

nonisolated enum RecoveredCopyError: Error, Equatable {
    /// The id is not in the current listing.
    case notFound
}

/// The recovered copies on disk, one folder per copy under `root`. Listing reads only folder
/// names, manifests and whether the main store file exists; it never opens a store.
nonisolated struct RecoveredCopyCatalog: Sendable {
    let root: URL
    /// The production store name (`StoreBootstrap.productionConfiguration`); a move-aside keeps it.
    var storeFileName = "default.store"
    var ops: StoreFileOps = .live

    /// Newest first; copies without a date last, by name. Evidence of a failed migration is not
    /// user data and is left out; its manifest decides that, never the folder name.
    func entries() -> [RecoveredCopyEntry] {
        guard ops.exists(root) else { return [] }
        let names: [String]
        do {
            names = try ops.listDirectory(root)
        } catch {
            log.error("Recovery root could not be listed")
            return []
        }
        return names.compactMap(entry(named:)).sorted(by: Self.isListedBefore)
    }

    /// The main store file of a listed copy. A path is never built from an id that is not in the
    /// listing, so `..` or an absolute path cannot leave the root.
    func storeURL(for id: String) throws(RecoveredCopyError) -> URL {
        mainStore(in: try listedFolder(id))
    }

    /// Starts the 30 days until `RecoveryRetention` may delete the copy. Every restore, export and
    /// dismissal writes the date again (D-06). Creates the manifest of a folder without one.
    func markHandled(_ id: String, at date: Date) throws {
        let folder = try listedFolder(id)
        var manifest = RecoveryManifest.read(in: folder)
        manifest.handledAt = date
        try manifest.write(to: folder)
    }

    /// Removes the folder of a listed copy for good, and its read marker.
    func delete(_ id: String) throws {
        try ops.remove(listedFolder(id))
        RecoveredReadMarker(root: root).end(id)
    }

    private func listedFolder(_ id: String) throws(RecoveredCopyError) -> URL {
        guard entries().contains(where: { $0.id == id }) else { throw .notFound }
        return folder(named: id)
    }

    private func folder(named name: String) -> URL {
        root.appendingPathComponent(name, isDirectory: true)
    }

    private func mainStore(in folder: URL) -> URL {
        folder.appendingPathComponent(storeFileName)
    }

    private func entry(named name: String) -> RecoveredCopyEntry? {
        guard ops.exists(mainStore(in: folder(named: name))) else { return nil }
        let manifest = RecoveryManifest.read(in: folder(named: name))
        guard manifest.kind != .evidence else { return nil }
        return RecoveredCopyEntry(id: name, setAsideAt: Self.date(fromName: name), handledAt: manifest.handledAt)
    }

    private static func isListedBefore(_ a: RecoveredCopyEntry, _ b: RecoveredCopyEntry) -> Bool {
        let first = a.setAsideAt ?? .distantPast
        let second = b.setAsideAt ?? .distantPast
        return first == second ? a.id < b.id : first > second
    }

    /// `StoreBootstrap.recoverStore` names a folder with the UTC time, its colons replaced by
    /// hyphens, and since plan 14-02 with a random suffix of eight hex digits.
    private static func date(fromName name: String) -> Date? {
        let pattern = /(\d{4}-\d{2}-\d{2}T\d{2})-(\d{2})-(\d{2}Z)(-[0-9A-Fa-f]{8})?/
        guard let match = name.wholeMatch(of: pattern) else { return nil }
        return ISO8601DateFormatter().date(from: "\(match.1):\(match.2):\(match.3)")
    }
}
