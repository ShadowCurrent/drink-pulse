import Foundation
import Testing

/// The eight store-failure categories every Phase 12 characterization test and the Phase 14
/// classifier tests are built on (Phase 12 CONTEXT D-09). Declaration order is the order of
/// `allCases`; no case depends on another case having run.
enum StoreFailureCategory: String, CaseIterable, Sendable, CustomTestStringConvertible {
    case garbage, empty, truncated, unreadable, readOnlyDirectory, unknownModelVersion, storeNewerThanApp, mainWithoutWal

    var testDescription: String { rawValue }
}

/// Builds one real on-disk store fixture per failure category, in its own UUID-named temp
/// directory, and removes it afterwards. Every value written is synthetic; the builder never
/// touches the app container, Application Support or the recovered-stores folder.
///
/// Usage: `try StoreFailureFixture.with(.truncated) { fixture in ... }`. The closure form is
/// deliberate: a struct has no `deinit`, and permissions (0o000 files, 0o555 directories) must
/// be restored before the directory can be removed, even when the body throws.
@MainActor
enum StoreFailureFixture {

    /// File name of the store inside every fixture directory.
    static let storeFileName = "Fixture.sqlite"

    struct Fixture: Sendable {
        /// The fixture's own temp directory (`store-failure-<UUID>`).
        let directory: URL
        /// The main store file inside `directory`.
        let storeURL: URL
        let category: StoreFailureCategory
        /// Size of the source `-wal` measured at copy time (`mainWithoutWal` only).
        let sourceWalBytes: Int?
    }

    enum BuildError: Error, Equatable {
        case recipeMissing(StoreFailureCategory)
        /// The seeding container's `-wal` was already empty when the main file was copied,
        /// so a main-only copy would hold every row and prove nothing (RESEARCH Pitfall 1).
        case walCheckpointedBeforeCopy
        /// A released seeding container still left rows in the `-wal` after the bounded wait.
        case walNotCheckpointedAfterRelease
        case seedFailed
    }

    /// Builds the fixture for `category`, runs `body`, then restores permissions and removes the
    /// fixture directory whether `body` returns or throws.
    static func with<T>(_ category: StoreFailureCategory, _ body: (Fixture) throws -> T) throws -> T {
        try withTemporaryDirectory { directory in
            let fixture = try make(category, in: directory)
            return try body(fixture)
        }
    }

    /// Creates a fresh `store-failure-<UUID>` directory under the temp folder, runs `body`, then
    /// cleans it up. Plan 12-03 uses it to build variants with the public recipe helpers.
    static func withTemporaryDirectory<T>(_ body: (URL) throws -> T) throws -> T {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("store-failure-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { restorePermissionsThenRemove(directory) }
        return try body(directory)
    }

    /// Sets the root and every directory below it to 0o755 and every file to 0o644, then removes
    /// the root. A missing root is not an error, so calling this twice is safe.
    static func restorePermissionsThenRemove(_ directory: URL) {
        let fm = FileManager.default
        guard fm.fileExists(atPath: directory.path) else { return }
        // Each `try?` below is ignorable: a failed chmod or remove only leaves synthetic data in
        // the simulator temp folder, which the OS reclaims; the tests assert removal themselves.
        try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: directory.path)
        if let enumerator = fm.enumerator(at: directory, includingPropertiesForKeys: [.isDirectoryKey]) {
            for case let item as URL in enumerator {
                let isDirectory = (try? item.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false
                try? fm.setAttributes([.posixPermissions: isDirectory ? 0o755 : 0o644], ofItemAtPath: item.path)
            }
        }
        try? fm.removeItem(at: directory)
    }
}
