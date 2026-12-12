import Foundation
import SQLite3

/// Result of `PRAGMA quick_check` on a read-only connection.
nonisolated enum QuickCheckResult: Equatable, Sendable {
    case ok
    /// A first row other than `ok`.
    case failed
    /// Prepare failed with `SQLITE_CORRUPT` (11) or `SQLITE_NOTADB` (26): corruption evidence.
    case malformed(rc: Int32)
    /// Any other failure, including `SQLITE_CANTOPEN` (14) for a WAL store without its
    /// sidecars. Never corruption evidence on its own (D-02).
    case cannotRun(rc: Int32)
    case notRun
}

/// Result of reading the `Z_METADATA` model-version digest.
nonisolated enum MetadataProbe: Equatable, Sendable {
    case digest(String)
    case unreadable
    case notRun
}

/// What the read-only probes saw on the store file after a failed open (Phase 14, D-02).
/// `sizeBytes` stays inside this type; diagnostics get flags and buckets only (D-13).
nonisolated struct StoreProbeReport: Equatable, Sendable {
    var fileExists: Bool
    var readable: Bool
    var sizeBytes: Int64
    var headerMagicOK: Bool?
    var pageSize: Int?
    var quickCheck: QuickCheckResult
    var metadata: MetadataProbe
    var protectedDataBefore: Bool = true
    var protectedDataAfter: Bool = true

    /// A report for a store the probes did not look at (protected data unavailable).
    static func notProbed(protectedDataBefore: Bool, protectedDataAfter: Bool) -> StoreProbeReport {
        StoreProbeReport(
            fileExists: true, readable: true, sizeBytes: 0, headerMagicOK: nil, pageSize: nil,
            quickCheck: .notRun, metadata: .notRun,
            protectedDataBefore: protectedDataBefore, protectedDataAfter: protectedDataAfter
        )
    }
}

/// Read-only probes of a store file. Opens SQLite with `SQLITE_OPEN_READONLY` only (through
/// `StoreMetadataReader`), reads at most the 100-byte header through `FileHandle`, and never
/// writes, moves or deletes a file. Uses no Core Data type (D-01).
nonisolated enum StoreProbe {

    /// SQLite file header: 16-byte magic string, page size at bytes 16-17 big-endian.
    static let headerMagic = Data("SQLite format 3\u{0}".utf8)

    static func run(storeURL: URL) -> StoreProbeReport {
        let fm = FileManager.default
        let exists = fm.fileExists(atPath: storeURL.path)
        let readable = exists && fm.isReadableFile(atPath: storeURL.path)
        let size = (try? fm.attributesOfItem(atPath: storeURL.path)[.size] as? NSNumber)?.int64Value ?? 0
        guard exists, readable else {
            return StoreProbeReport(
                fileExists: exists, readable: readable, sizeBytes: size, headerMagicOK: nil,
                pageSize: nil, quickCheck: .notRun, metadata: .notRun
            )
        }
        let header = readHeader(storeURL)
        return StoreProbeReport(
            fileExists: true, readable: true, sizeBytes: size,
            headerMagicOK: header.magicOK, pageSize: header.pageSize,
            quickCheck: quickCheck(storeURL), metadata: metadata(storeURL)
        )
    }

    /// Magic check and page size from the first 100 bytes. Both nil for an empty file.
    static func readHeader(_ url: URL) -> (magicOK: Bool?, pageSize: Int?) {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return (nil, nil) }
        defer { try? handle.close() } // Ignorable: a read-only handle has nothing to flush.
        guard let data = try? handle.read(upToCount: 100), !data.isEmpty else { return (nil, nil) }
        let magicOK = data.count >= headerMagic.count && data.prefix(headerMagic.count) == headerMagic
        guard magicOK, data.count >= 18 else { return (magicOK, nil) }
        let raw = Int(data[data.startIndex + 16]) << 8 | Int(data[data.startIndex + 17])
        return (true, raw == 1 ? 65_536 : raw)
    }

    static func quickCheck(_ url: URL) -> QuickCheckResult {
        quickCheckResult(StoreMetadataReader.probe(at: url, sql: "PRAGMA quick_check"))
    }

    /// Maps one `PRAGMA quick_check` probe to a result (shared with `QuiescentStoreReader`).
    static func quickCheckResult(_ result: StoreMetadataReader.ProbeResult) -> QuickCheckResult {
        guard result.openRC == SQLITE_OK else { return .cannotRun(rc: result.openRC) }
        guard let prepareRC = result.prepareRC else { return .cannotRun(rc: result.openRC) }
        switch prepareRC {
        case SQLITE_OK:
            return result.firstText == "ok" ? .ok : .failed
        case SQLITE_CORRUPT, SQLITE_NOTADB:
            return .malformed(rc: prepareRC)
        default:
            return .cannotRun(rc: prepareRC)
        }
    }

    static func metadata(_ url: URL) -> MetadataProbe {
        do {
            return .digest(try StoreMetadataReader.read(at: url).digest)
        } catch {
            // Any read failure is the same fact for the classifier: the version is unreadable.
            return .unreadable
        }
    }
}
