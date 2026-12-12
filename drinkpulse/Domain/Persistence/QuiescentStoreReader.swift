import Foundation
import SQLite3

/// Read-only probes of a store that no connection writes to: the live store before the first
/// `ModelContainer` of the process exists, the live store right after a successful open, or the
/// app's own backup copy (plan 14-04).
///
/// A plain read-only open of a WAL-mode store fails with `SQLITE_CANTOPEN` (14) when the `-shm`
/// is missing (plan 14-02 finding), and a cleanly closed store has no sidecars. When the `-wal`
/// is absent or empty there is no WAL content to miss, so the connection is opened through the
/// SQLite URI parameter `immutable=1` with `SQLITE_OPEN_URI` (source: sqlite.org "Uniform
/// Resource Identifiers", query parameter `immutable`). With a non-empty `-wal` the plain
/// read-only open is used, so WAL content is always read. Never writes, moves or deletes a file.
nonisolated enum QuiescentStoreReader {

    /// The `Z_METADATA` model-version digest, or nil when it cannot be read.
    static func digest(at url: URL) -> String? {
        do {
            return try StoreMetadataReader.read(at: url, target: target(for: url)).digest
        } catch {
            // Any failure is the same fact for the caller: the version is unreadable (D-04).
            return nil
        }
    }

    static func quickCheck(_ url: URL) -> QuickCheckResult {
        guard FileManager.default.fileExists(atPath: url.path) else { return .notRun }
        let result = StoreMetadataReader.probe(at: url, sql: "PRAGMA quick_check", target: target(for: url))
        return StoreProbe.quickCheckResult(result)
    }

    static func target(for url: URL) -> StoreMetadataReader.OpenTarget {
        let wal = StoreFileSet(storeURL: url).url(suffix: "-wal")
        let walBytes = (try? FileManager.default.attributesOfItem(atPath: wal.path))?[.size] as? NSNumber
        guard walBytes == nil || walBytes?.int64Value == 0 else { return .plain(url) }
        var components = URLComponents()
        components.scheme = "file"
        components.path = url.path
        components.queryItems = [URLQueryItem(name: "immutable", value: "1")]
        guard let uri = components.string else { return .plain(url) }
        return StoreMetadataReader.OpenTarget(name: uri, flags: SQLITE_OPEN_READONLY | SQLITE_OPEN_URI)
    }
}
