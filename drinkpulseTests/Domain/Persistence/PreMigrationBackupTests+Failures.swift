import Foundation
import Testing
@testable import drinkpulse

/// Scripted failures at every backup step (edge REC-04/ordering): the previous backup stays
/// byte-identical, no `.incoming` folder is left behind and a typed `BackupError` is thrown.
extension PreMigrationBackupTests {

    private struct Injected: Error {}

    enum Step: String, CaseIterable, Sendable {
        case copy, size, verify, rename
    }

    private static func failingOps(at step: Step) -> StoreFileOps {
        var ops = StoreFileOps.live
        let live = StoreFileOps.live
        switch step {
        case .copy:
            ops.copy = { _, _ in throw Injected() }
        case .size:
            ops.size = { url in
                url.path.contains(".incoming") ? (live.size(url) ?? 0) + 1 : live.size(url)
            }
        case .rename:
            ops.move = { _, _ in throw Injected() }
        case .verify:
            break
        }
        return ops
    }

    private static func expectedError(_ step: Step) -> BackupError {
        switch step {
        case .copy: .copyFailed(outOfSpace: false)
        case .size: .sizeMismatch
        case .verify: .verifyFailed
        case .rename: .swapFailed
        }
    }

    @Test(arguments: Step.allCases)
    func failureAtStep_keepsPreviousBackupByteIdentical(step: Step) throws {
        try Self.withEnv { env in
            let old = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV4", fromDigest: "d0", existing: nil)
            let oldBytes = try env.folderBytes("SchemaV4")
            let backup = env.backup(ops: Self.failingOps(at: step), verify: { step == .verify ? false : Env.quickCheck($0) })

            #expect(throws: Self.expectedError(step)) {
                try backup.ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: old)
            }
            #expect(env.folders() == ["SchemaV4"])
            #expect(try env.folderBytes("SchemaV4") == oldBytes)
        }
    }

    @Test func renameOfIncomingFails_afterOldMovedAside_restoresOldFolder() throws {
        try Self.withEnv { env in
            let old = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d0", existing: nil)
            let oldBytes = try env.folderBytes("SchemaV5")
            var ops = StoreFileOps.live
            let live = StoreFileOps.live
            ops.move = { source, destination in
                if source.lastPathComponent.hasPrefix(".incoming") { throw Injected() }
                try live.move(source, destination)
            }
            #expect(throws: BackupError.swapFailed) {
                try env.backup(ops: ops).ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: old)
            }
            #expect(env.folders() == ["SchemaV5"])
            #expect(try env.folderBytes("SchemaV5") == oldBytes)
        }
    }

    @Test func copyOutOfSpace_surfacesAsCopyFailedOutOfSpace() throws {
        try Self.withEnv { env in
            var ops = StoreFileOps.live
            ops.copy = { _, _ in
                throw NSError(domain: NSCocoaErrorDomain, code: NSFileWriteOutOfSpaceError)
            }
            #expect(throws: BackupError.copyFailed(outOfSpace: true)) {
                try env.backup(ops: ops).ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            }
            #expect(env.folders().isEmpty)
        }
    }

    @Test func restoreCopyFailsMidway_removesEveryRestoredFile() throws {
        try Self.withEnv { env in
            let record = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV5", fromDigest: "d1", existing: nil)
            for url in env.set.allURLs { try? FileManager.default.removeItem(at: url) }
            var ops = StoreFileOps.live
            let live = StoreFileOps.live
            ops.copy = { source, destination in
                if source.lastPathComponent.hasSuffix("-wal") { throw Injected() }
                try live.copy(source, destination)
            }
            #expect(throws: BackupError.copyFailed(outOfSpace: false)) {
                try env.backup(ops: ops).restore(record, to: env.set)
            }
            #expect(env.set.allURLs.allSatisfy { !Self.exists($0) })
        }
    }
}
