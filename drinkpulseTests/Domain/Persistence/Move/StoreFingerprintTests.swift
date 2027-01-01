import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct StoreFingerprintTests {

    private static func withStore(_ body: (URL, URL) throws -> Void) throws {
        try StoreFailureFixture.withTemporaryDirectory { folder in
            try body(folder.appending(path: "default.store"), folder.appending(path: "default.store-wal"))
        }
    }

    @Test func test_read_returnsSizeAndTimeOfBothFiles() throws {
        try Self.withStore { main, wal in
            try Data(repeating: 1, count: 300).write(to: main)
            try Data(repeating: 1, count: 20).write(to: wal)
            let time = Date(timeIntervalSince1970: 1_700_000_000)
            try FileManager.default.setAttributes([.modificationDate: time], ofItemAtPath: main.path)
            let files = try StoreFingerprint.read(main)
            #expect(files.main == StoreFingerprint.File(size: 300, modifiedNs: 1_700_000_000_000_000_000))
            #expect(files.wal?.size == 20)
            #expect(try StoreFingerprint.read(main) == files)
        }
    }

    @Test func test_read_isNil_forAMissingFile() throws {
        try Self.withStore { main, wal in
            #expect(try StoreFingerprint.read(main) == StoreFingerprint())
            try Data("wal".utf8).write(to: wal)
            let files = try StoreFingerprint.read(main)
            #expect(files.main == nil)
            #expect(files.wal?.size == 3)
        }
    }

    /// The same size and other bytes: only the time tells.
    @Test func test_read_changes_whenAFileIsWrittenAgain() throws {
        try Self.withStore { main, _ in
            try Data("one".utf8).write(to: main)
            let before = try StoreFingerprint.read(main)
            let handle = try FileHandle(forWritingTo: main)
            try handle.write(contentsOf: Data("two".utf8))
            try handle.close()
            let after = try StoreFingerprint.read(main)
            #expect(after.main?.size == before.main?.size)
            #expect(after != before)
        }
    }

    /// "Cannot tell" must not look like "not there".
    @Test func test_read_throws_whenTheFolderCannotBeSearched() throws {
        try Self.withStore { main, _ in
            try Data("one".utf8).write(to: main)
            let folder = main.deletingLastPathComponent().path
            try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: folder)
            #expect(throws: POSIXError(.EACCES)) { try StoreFingerprint.read(main) }
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder)
        }
    }

    @Test func test_isRest_acceptsMissingFilesOnly() {
        let main = StoreFingerprint.File(size: 1, modifiedNs: 1)
        let wal = StoreFingerprint.File(size: 2, modifiedNs: 2)
        let whole = StoreFingerprint(main: main, wal: wal)
        for rest in [whole, StoreFingerprint(main: main), StoreFingerprint(wal: wal), StoreFingerprint()] {
            #expect(rest.isRest(of: whole))
        }
        #expect(!StoreFingerprint(main: wal, wal: wal).isRest(of: whole))
        #expect(!StoreFingerprint(main: main, wal: main).isRest(of: whole))
        #expect(!whole.isRest(of: StoreFingerprint(main: main)))
    }
}
