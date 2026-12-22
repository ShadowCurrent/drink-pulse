import Foundation
import OSLog
import Synchronization

private nonisolated let log = Logger(subsystem: "com.drinkpulse.app", category: "persistence")

/// The copies whose read has started and not finished: a JSON array of folder names in
/// `reading.json`, directly under the recovery root. A stored enum value this app does not know
/// ends the process inside the read, and without this file it would do so at every launch.
///
/// It is a file and not a `UserDefaults` value, because a `UserDefaults` change reaches the disk
/// asynchronously and the entry is needed exactly when the process ends. Losing the file is
/// harmless: a missing or unreadable one means that no read was interrupted.
///
/// Apple sources (Xcode DocumentationSearch, 2026-12-22): `NSData.WritingOptions.atomic`;
/// Synchronization `Mutex.withLock(_:)`.
nonisolated struct RecoveredReadMarker: Sendable {
    static let fileName = "reading.json"

    /// A read runs in the background and a delete on the main actor. Every change reads the file,
    /// changes the list and writes it, so one lock covers all three steps for the whole process.
    private static let lock = Mutex<Void>(())

    let root: URL

    private var url: URL { root.appendingPathComponent(Self.fileName) }

    func interruptedReads() -> Set<String> {
        Self.lock.withLock { _ in storedIDs() }
    }

    /// Throws when the entry is not on disk afterwards; the caller must not read the copy then.
    func begin(_ id: String) throws {
        try Self.lock.withLock { _ in try store(storedIDs().union([id])) }
    }

    /// A failure leaves the entry: the copy shows as unreadable until the user tries again.
    func end(_ id: String) {
        Self.lock.withLock { _ in
            do { try store(storedIDs().subtracting([id])) } catch { log.error("Recovered read marker could not be cleared") }
        }
    }

    /// Names without a folder are dropped: the copy was deleted or pruned.
    private func storedIDs() -> Set<String> {
        // A missing file is the normal case and an undecodable one has nothing to keep.
        guard let data = try? Data(contentsOf: url),
              let ids = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return Set(ids.filter { FileManager.default.fileExists(atPath: root.appendingPathComponent($0).path) })
    }

    /// Removes the file with the last entry. An empty list would still make
    /// `StoreOpenCoordinator.losesTrackOfCopies` count the root as holding copies.
    private func store(_ ids: Set<String>) throws {
        if !ids.isEmpty {
            try JSONEncoder().encode(ids.sorted()).write(to: url, options: .atomic)
        } else if FileManager.default.fileExists(atPath: url.path) {
            try FileManager.default.removeItem(at: url)
        }
    }
}
