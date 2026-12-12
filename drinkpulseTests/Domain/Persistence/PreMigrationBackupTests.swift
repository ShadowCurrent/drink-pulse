import Foundation
import Testing
@testable import drinkpulse

/// Plan 14-02 Task 2: the verified single-latest pre-migration backup (REC-04, D-18) with
/// restore and the REC-05 identity rule. Real stores are seeded with synthetic events; the
/// copy is verified with a read-only `quick_check` (`StoreProbe.quickCheck`).
@MainActor
struct PreMigrationBackupTests {

    /// A seeded live store and a private backup root inside one temp directory.
    @MainActor struct Env {
        let directory: URL
        let set: StoreFileSet
        let root: URL
        var storeURL: URL { self.set.storeURL }

        func backup(ops: StoreFileOps = .live, verify: @escaping @Sendable (URL) -> Bool = Env.quickCheck) -> PreMigrationBackup {
            PreMigrationBackup(root: root, ops: ops, verifyCopy: verify)
        }

        nonisolated static let quickCheck: @Sendable (URL) -> Bool = { StoreProbe.quickCheck($0) == .ok }

        func folders() -> [String] {
            ((try? FileManager.default.contentsOfDirectory(atPath: root.path)) ?? []).sorted()
        }

        func folder(_ name: String) -> URL { root.appendingPathComponent(name, isDirectory: true) }

        /// Bytes of the backup's main and `-wal`, `-shm` by size (14-01: SQLite rewrites it).
        func folderBytes(_ name: String) throws -> [String: Data] {
            try StoreOpenFailureTests.storeBytes(of: folder(name).appendingPathComponent(storeURL.lastPathComponent))
        }

        func sidecar(_ suffix: String) -> URL { URL(fileURLWithPath: storeURL.path + suffix) }
    }

    static func withEnv(_ body: (Env) throws -> Void) throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let storeURL = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
            try StoreFailureFixture.seedValidStore(at: storeURL, events: 5)
            try body(Env(
                directory: directory, set: StoreFileSet(storeURL: storeURL),
                root: directory.appendingPathComponent("PreMigrationBackups", isDirectory: true)
            ))
        }
    }

    static func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    // MARK: - Create

    @Test func backup_copiesEveryPresentFile_intoFromSchemaFolder() throws {
        try Self.withEnv { env in
            let present = env.set.presentFiles(using: .live).map(\.lastPathComponent)
            let record = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            #expect(record == BackupRecord(folderName: "SchemaV5", fromSchema: "SchemaV5", fromDigest: "d1"))
            #expect(env.folders() == ["SchemaV5"])
            let copied = try FileManager.default.contentsOfDirectory(atPath: env.folder("SchemaV5").path)
            #expect(Set(present).isSubset(of: Set(copied)))
            #expect(try env.folderBytes("SchemaV5") == StoreOpenFailureTests.storeBytes(of: env.storeURL))
        }
    }

    @Test func backup_withoutShm_copiesMainAndWalOnly_andVerifies() throws {
        try Self.withEnv { env in
            try Data("synthetic wal".utf8).write(to: env.sidecar("-wal"))
            try? FileManager.default.removeItem(at: env.sidecar("-shm"))
            let copied = CountingOps()
            _ = try env.backup(ops: copied.ops, verify: { _ in true })
                .ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            #expect(copied.copiedNames == [env.storeURL.lastPathComponent, env.sidecar("-wal").lastPathComponent])
        }
    }

    /// The verifier gets the copied main file inside `.incoming`, never the live file. A
    /// read-only `quick_check` cannot open a WAL store copied without its `-shm` (measured in
    /// this plan), so the production verifier (plan 14-04) must handle a sidecar-less copy.
    @Test func backup_withoutAnySidecar_verifiesTheCopiedMainFile() throws {
        try Self.withEnv { env in
            try StoreFailureFixture.removeSidecars(of: env.storeURL)
            let verified = VerifiedURLs()
            _ = try env.backup(verify: { verified.append($0); return true })
                .ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            let url = try #require(verified.urls.first)
            #expect(verified.urls.count == 1)
            #expect(url.lastPathComponent == env.storeURL.lastPathComponent)
            #expect(url.deletingLastPathComponent().lastPathComponent.hasPrefix(".incoming-"))
        }
    }

    @Test func backup_missingMainFile_throwsSourceMissing() throws {
        try Self.withEnv { env in
            try FileManager.default.removeItem(at: env.storeURL)
            #expect(throws: BackupError.sourceMissing) {
                try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            }
            #expect(env.folders().isEmpty)
        }
    }

    // MARK: - Reuse and swap

    @Test func secondBackup_sameSchemaAndDigest_reusesFolder_withZeroCopies() throws {
        try Self.withEnv { env in
            let first = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            let counting = CountingOps()
            let second = try env.backup(ops: counting.ops)
                .ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: first)
            #expect(second == first)
            #expect(counting.copiedNames.isEmpty)
            #expect(env.folders() == ["SchemaV5"])
        }
    }

    @Test func secondBackup_nilDigest_copiesAgain() throws {
        try Self.withEnv { env in
            let first = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: nil, existing: nil)
            let counting = CountingOps()
            _ = try env.backup(ops: counting.ops)
                .ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: nil, existing: first)
            #expect(!counting.copiedNames.isEmpty)
            #expect(env.folders() == ["SchemaV5"])
        }
    }

    @Test func newBackup_otherSchema_replacesOldFolder() throws {
        try Self.withEnv { env in
            let old = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV4", fromDigest: "d0", existing: nil)
            _ = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: old)
            #expect(env.folders() == ["SchemaV5"])
        }
    }

    // MARK: - Restore

    @Test func restore_copiesBackupToFreeLivePaths_andVerifies() throws {
        try Self.withEnv { env in
            let record = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            let before = try StoreOpenFailureTests.storeBytes(of: env.storeURL)
            for url in env.set.allURLs { try? FileManager.default.removeItem(at: url) }
            try env.backup().restore(record, to: env.set)
            #expect(try StoreOpenFailureTests.storeBytes(of: env.storeURL).keys == before.keys)
            #expect(try StoreOpenFailureTests.storeBytes(of: env.storeURL)[""] == before[""])
        }
    }

    @Test func restore_occupiedLivePath_throwsDestinationOccupied_andLeavesLiveFile() throws {
        try Self.withEnv { env in
            let record = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            let before = try StoreOpenFailureTests.storeBytes(of: env.storeURL)
            #expect(throws: BackupError.destinationOccupied) { try env.backup().restore(record, to: env.set) }
            #expect(try StoreOpenFailureTests.storeBytes(of: env.storeURL) == before)
        }
    }

    // MARK: - isIdentical (REC-05 evidence rule)

    @Test func isIdentical_untouchedLiveSet_isTrue() throws {
        try Self.withEnv { env in
            let record = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            #expect(env.backup().isIdentical(record, to: env.set))
        }
    }

    @Test func isIdentical_oneChangedByteInMain_isFalse() throws {
        try Self.withEnv { env in
            let record = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            var bytes = try Data(contentsOf: env.storeURL)
            bytes[bytes.count - 1] ^= 0xFF
            try bytes.write(to: env.storeURL)
            #expect(!env.backup().isIdentical(record, to: env.set))
        }
    }

    @Test func isIdentical_liveHasWalBackupLacks_isFalse() throws {
        try Self.withEnv { env in
            try StoreFailureFixture.removeSidecars(of: env.storeURL)
            let record = try env.backup(verify: { _ in true })
                .ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            try Data("synthetic wal".utf8).write(to: env.sidecar("-wal"))
            #expect(!env.backup().isIdentical(record, to: env.set))
        }
    }

    @Test func isIdentical_liveLacksWalBackupHas_isFalse() throws {
        try Self.withEnv { env in
            try Data("synthetic wal".utf8).write(to: env.sidecar("-wal"))
            let record = try env.backup(verify: { _ in true })
                .ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            try FileManager.default.removeItem(at: env.sidecar("-wal"))
            #expect(!env.backup().isIdentical(record, to: env.set))
        }
    }
}

/// `StoreFileOps.live` that records the file name of every copy source.
final class CountingOps: @unchecked Sendable {
    private let lock = NSLock()
    private var names: [String] = []

    var copiedNames: [String] { lock.withLock { names } }

    var ops: StoreFileOps {
        var ops = StoreFileOps.live
        let live = StoreFileOps.live
        ops.copy = { [self] source, destination in
            lock.withLock { names.append(source.lastPathComponent) }
            try live.copy(source, destination)
        }
        return ops
    }
}

/// Records every URL handed to `verifyCopy`.
final class VerifiedURLs: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [URL] = []
    var urls: [URL] { lock.withLock { stored } }
    func append(_ url: URL) { lock.withLock { stored.append(url) } }
}
