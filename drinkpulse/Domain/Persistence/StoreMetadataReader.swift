import Foundation
import SQLite3

/// Read-only `SQLite3` access to a SwiftData store (Phase 12 CONTEXT D-01, Phase 14 D-01): no
/// Core Data type is used, also not as a test oracle.
///
/// Every connection is opened with `SQLITE_OPEN_READONLY` and closed in `defer`. The probes'
/// own target is the plain path, so they see WAL content (14-CONTEXT D-02); only
/// `QuiescentStoreReader` passes a URI target, and only when the store has no WAL content.
/// Measured on the iOS 27.2 simulator: these reads leave the main, `-wal` and `-shm` sizes
/// unchanged. Thrown values carry only SQLite result codes, never `sqlite3_errmsg` text or a
/// path.
///
/// Production read-only probe reader (Phase 14, D-01): `StoreProbe` uses it after a failed
/// open. Its tests (`StoreMetadataReaderTests`, `StoreProbeCharacterizationTests`) stay in
/// drinkpulseTests.
nonisolated enum StoreMetadataReader {

    /// Result codes of one read-only open, prepare and single step, plus column 0 of the first
    /// row as text when the step returned a row.
    struct ProbeResult: Equatable, Sendable {
        let openRC: Int32
        let prepareRC: Int32?
        let stepRC: Int32?
        let firstText: String?
    }

    /// The `Z_METADATA` plist fields the store fingerprint and the Phase 14 classifier read.
    struct Metadata: Equatable, Sendable {
        /// `NSStoreModelVersionIdentifiers`.
        let identifiers: [String]
        /// `NSStoreModelVersionHashes`: entity name to lowercase hex of the 32-byte hash.
        let entityHashes: [String: String]
        /// `NSStoreModelVersionHashesDigest`.
        let digest: String
        /// `NSStoreModelVersionHashesVersion`.
        let hashesVersion: Int
        /// `NSPersistenceFrameworkVersion`.
        let frameworkVersion: Int
    }

    /// How a connection is opened: the file name handed to `sqlite3_open_v2` and the flags,
    /// which always include `SQLITE_OPEN_READONLY`.
    struct OpenTarget: Equatable, Sendable {
        let name: String
        let flags: Int32

        static func plain(_ url: URL) -> OpenTarget {
            OpenTarget(name: url.path, flags: SQLITE_OPEN_READONLY)
        }
    }

    enum ReadError: Error, Equatable {
        case open(Int32)
        case prepare(Int32)
        case noRow
        /// `sqlite3_step` ended with a code other than `SQLITE_ROW` or `SQLITE_DONE`, for example
        /// `SQLITE_BUSY` or `SQLITE_CORRUPT`.
        case step(Int32)
        case badPlist
    }

    /// Opens `url` read-only, prepares `sql` and steps once. Never throws: every outcome is a
    /// result code, so callers can pin the exact code per fixture. Without `busyTimeoutMs` it
    /// reports SQLITE_BUSY at once.
    static func probe(
        at url: URL, sql: String, target: OpenTarget? = nil, busyTimeoutMs: Int32? = nil
    ) -> ProbeResult {
        let target = target ?? .plain(url)
        var db: OpaquePointer?
        let openRC = sqlite3_open_v2(target.name, &db, target.flags | SQLITE_OPEN_READONLY, nil)
        defer { sqlite3_close(db) }
        guard openRC == SQLITE_OK else {
            return ProbeResult(openRC: openRC, prepareRC: nil, stepRC: nil, firstText: nil)
        }
        if let busyTimeoutMs { sqlite3_busy_timeout(db, busyTimeoutMs) }
        var statement: OpaquePointer?
        let prepareRC = sqlite3_prepare_v2(db, sql, -1, &statement, nil)
        defer { sqlite3_finalize(statement) }
        guard prepareRC == SQLITE_OK else {
            return ProbeResult(openRC: openRC, prepareRC: prepareRC, stepRC: nil, firstText: nil)
        }
        let stepRC = sqlite3_step(statement)
        var firstText: String?
        if stepRC == SQLITE_ROW, let text = sqlite3_column_text(statement, 0) {
            firstText = String(cString: text)
        }
        return ProbeResult(openRC: openRC, prepareRC: prepareRC, stepRC: stepRC, firstText: firstText)
    }

    /// Reads and decodes the `Z_METADATA` plist of the store at `url`.
    static func read(at url: URL, target: OpenTarget? = nil) throws -> Metadata {
        let target = target ?? .plain(url)
        var db: OpaquePointer?
        let openRC = sqlite3_open_v2(target.name, &db, target.flags | SQLITE_OPEN_READONLY, nil)
        defer { sqlite3_close(db) }
        guard openRC == SQLITE_OK else { throw ReadError.open(openRC) }
        // A live container may hold the file; wait briefly instead of reporting SQLITE_BUSY.
        sqlite3_busy_timeout(db, 1000)

        var statement: OpaquePointer?
        let prepareRC = sqlite3_prepare_v2(db, "SELECT Z_PLIST FROM Z_METADATA", -1, &statement, nil)
        defer { sqlite3_finalize(statement) }
        guard prepareRC == SQLITE_OK else { throw ReadError.prepare(prepareRC) }

        let stepRC = sqlite3_step(statement)
        guard stepRC != SQLITE_DONE else { throw ReadError.noRow }
        guard stepRC == SQLITE_ROW else { throw ReadError.step(stepRC) }
        let byteCount = Int(sqlite3_column_bytes(statement, 0))
        guard byteCount > 0, let blob = sqlite3_column_blob(statement, 0) else { throw ReadError.badPlist }
        return try decode(Data(bytes: blob, count: byteCount))
    }

    private static func decode(_ data: Data) throws -> Metadata {
        let object: Any
        do {
            object = try PropertyListSerialization.propertyList(from: data, options: [], format: nil)
        } catch {
            throw ReadError.badPlist
        }
        guard let plist = object as? [String: Any],
              let identifiers = plist["NSStoreModelVersionIdentifiers"] as? [String],
              let hashes = plist["NSStoreModelVersionHashes"] as? [String: Data],
              let digest = plist["NSStoreModelVersionHashesDigest"] as? String,
              let hashesVersion = plist["NSStoreModelVersionHashesVersion"] as? Int,
              let frameworkVersion = plist["NSPersistenceFrameworkVersion"] as? Int
        else { throw ReadError.badPlist }
        return Metadata(
            identifiers: identifiers,
            entityHashes: hashes.mapValues { hash in hash.map { String(format: "%02x", $0) }.joined() },
            digest: digest,
            hashesVersion: hashesVersion,
            frameworkVersion: frameworkVersion
        )
    }
}
