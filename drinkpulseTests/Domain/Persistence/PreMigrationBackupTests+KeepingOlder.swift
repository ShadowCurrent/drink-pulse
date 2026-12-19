import Foundation
import Testing
@testable import drinkpulse

/// Backups made while the state file is unreadable (14-VERIFICATION, owner decision 2026-12-19):
/// nothing says which folder still matters, so no existing backup is replaced or removed.
extension PreMigrationBackupTests {

    static func change(_ env: Env) throws {
        let handle = try FileHandle(forWritingTo: env.storeURL)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data([1, 2, 3]))
        try handle.close()
    }

    @Test func keepingOlder_sameFolderNameTaken_usesANewFolder_andKeepsTheOld() throws {
        try Self.withEnv { env in
            let backup = env.backup(verify: { _ in true })
            let first = try backup.ensureBackup(of: env.set, fromSchema: "unknown", fromDigest: nil, existing: nil)
            let bytes = try env.folderBytes(first.folderName)
            try Self.change(env)

            let second = try backup.ensureBackup(
                of: env.set, fromSchema: "unknown", fromDigest: nil, existing: nil, keepingOlder: true
            )
            #expect(second.folderName != first.folderName)
            #expect(env.folders() == [first.folderName, second.folderName].sorted())
            #expect(try env.folderBytes(first.folderName) == bytes)
            #expect(backup.isIdentical(second, to: env.set))
        }
    }

    /// Launches that never get past the unreadable state must not fill the disk with copies.
    @Test func keepingOlder_unchangedStore_reusesTheIdenticalBackup() throws {
        try Self.withEnv { env in
            let first = try env.backup().ensureBackup(of: env.set, fromSchema: "SchemaV4", fromDigest: "d", existing: nil)
            let second = try env.backup().ensureBackup(
                of: env.set, fromSchema: "unknown", fromDigest: "d", existing: nil, keepingOlder: true
            )
            #expect(second.folderName == first.folderName)
            #expect(env.folders() == [first.folderName])
        }
    }
}
