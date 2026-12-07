import Testing
import Foundation
import SQLite3
@testable import drinkpulse

// FOUND-01: the store-failure fixture builder produces each category with its file-level
// postcondition and always cleans up after itself. Expected file facts are read straight from
// FileManager here, not through the builder's own helpers, so the tests do not trust the code
// they check.
@MainActor
struct StoreFailureFixtureTests {

    private struct BodyFailure: Error {}

    // MARK: - Tracer

    @Test func garbageFixture_isNotADatabase_andIsRemovedAfterUse() throws {
        var directory: URL?
        try StoreFailureFixture.with(.garbage) { fixture in
            directory = fixture.directory

            let bytes = try Data(contentsOf: fixture.storeURL)
            let expected = Data((0..<4096).map { UInt8($0 % 251) })
            #expect(bytes == expected, "garbage must be the same 4096-byte pattern on every run")

            let probe = StoreMetadataReader.probe(at: fixture.storeURL, sql: "PRAGMA quick_check")
            #expect(probe.openRC == SQLITE_OK)
            #expect(probe.prepareRC == SQLITE_NOTADB)

            guard case .threw = StoreFailureFixture.open(fixture) else {
                Issue.record("garbage fixture opened; the production open must throw")
                return
            }
        }
        let removed = try #require(directory)
        let stillExists = exists(removed)
        #expect(!stillExists)
    }

    // MARK: - Postconditions (D-09)

    @Test func allCases_areTheEightCategoriesInDeclarationOrder() {
        #expect(StoreFailureCategory.allCases.map(\.rawValue) == [
            "garbage", "empty", "truncated", "unreadable", "readOnlyDirectory",
            "unknownModelVersion", "storeNewerThanApp", "mainWithoutWal",
        ])
    }

    @Test(arguments: StoreFailureCategory.allCases)
    func fixture_meetsItsPostcondition(category: StoreFailureCategory) throws {
        var directory: URL?
        try StoreFailureFixture.with(category) { fixture in
            directory = fixture.directory
            #expect(fixture.category == category)
            let name = fixture.directory.lastPathComponent
            #expect(name.hasPrefix("store-failure-"))
            #expect(UUID(uuidString: String(name.dropFirst("store-failure-".count))) != nil,
                    "every fixture needs its own UUID directory so parallel cases never share a path")
            try expectPostcondition(of: fixture)
        }
        let removed = try #require(directory)
        let stillExists = exists(removed)
        #expect(!stillExists, "fixture directory for \(category) must be removed, permissions included")
    }

    // MARK: - Cleanup and idempotency

    @Test func cleanup_runsWhenBodyThrows() throws {
        var directory: URL?
        do {
            try StoreFailureFixture.with(.readOnlyDirectory) { fixture in
                directory = fixture.directory
                throw BodyFailure()
            }
            Issue.record("the body's error must propagate out of with(_:_:)")
        } catch is BodyFailure {
            // Expected: the body's own error comes back unchanged.
        }
        let removed = try #require(directory)
        let stillExists = exists(removed)
        #expect(!stillExists)
    }

    @Test func twoFixturesOfOneCategory_useDistinctDirectories() throws {
        let first = try StoreFailureFixture.with(.empty) { $0.directory }
        let second = try StoreFailureFixture.with(.empty) { $0.directory }
        let sameDirectory = first == second
        let firstExists = exists(first)
        let secondExists = exists(second)
        #expect(!sameDirectory)
        #expect(!firstExists)
        #expect(!secondExists)
    }

    @Test func restorePermissionsThenRemove_isIdempotent() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("store-failure-\(UUID().uuidString)")
        let locked = root.appendingPathComponent("locked", isDirectory: true)
        try fm.createDirectory(at: locked, withIntermediateDirectories: true)
        let file = root.appendingPathComponent("unreadable.bin")
        let created = fm.createFile(atPath: file.path, contents: Data([1, 2, 3]))
        #expect(created)
        try fm.setAttributes([.posixPermissions: 0o000], ofItemAtPath: file.path)
        try fm.setAttributes([.posixPermissions: 0o555], ofItemAtPath: locked.path)
        try fm.setAttributes([.posixPermissions: 0o555], ofItemAtPath: root.path)

        StoreFailureFixture.restorePermissionsThenRemove(root)
        StoreFailureFixture.restorePermissionsThenRemove(root)

        let rootExists = fm.fileExists(atPath: root.path)
        #expect(!rootExists)
    }

    // MARK: - Helpers

    // Every `#expect` below receives a scalar computed beforehand: the macro prints its operands
    // (and call arguments) on failure, and a URL operand would put the temp path, with the macOS
    // user name, into the issue and the `.xcresult`.
    private func expectPostcondition(of fixture: StoreFailureFixture.Fixture) throws {
        let store = fixture.storeURL
        switch fixture.category {
        case .garbage:
            let storeBytes = size(store)
            #expect(storeBytes == 4096)
            expectNoSidecars(of: store)
        case .empty:
            let storeBytes = size(store)
            #expect(storeBytes == 0)
            expectNoSidecars(of: store)
        case .truncated:
            let storeBytes = size(store)
            let shmBytes = size(sidecar(store, "-shm"))
            let walBytes = size(sidecar(store, "-wal"))
            #expect(storeBytes == 100)
            #expect(shmBytes != nil, "-shm must stay so the read-only probe reaches rc 11")
            #expect(walBytes == 0)
        case .unreadable:
            let mode = permissions(store)
            let readable = FileManager.default.isReadableFile(atPath: store.path)
            #expect(mode == 0o000)
            #expect(!readable)
        case .readOnlyDirectory:
            let directoryMode = permissions(fixture.directory)
            let storeBytes = size(store)
            let writable = FileManager.default.isWritableFile(atPath: fixture.directory.path)
            #expect(directoryMode == 0o555)
            #expect(storeBytes != nil)
            expectNoSidecars(of: store)
            #expect(!writable)
        case .unknownModelVersion:
            let identifiers = try StoreMetadataReader.read(at: store).identifiers
            #expect(identifiers == ["5.0.0"])
        case .storeNewerThanApp:
            let newer = try StoreMetadataReader.read(at: store).digest
            let current = try StoreFailureFixture.withTemporaryDirectory { directory in
                let url = directory.appendingPathComponent("Current.sqlite")
                try StoreFailureFixture.seedValidStore(at: url, events: 1)
                return try StoreMetadataReader.read(at: url).digest
            }
            #expect(newer != current, "a SchemaV99 store must not carry the V5 digest")
        case .mainWithoutWal:
            let storeBytes = size(store)
            #expect((fixture.sourceWalBytes ?? 0) > 0, "the source -wal must hold data at copy time")
            #expect(storeBytes != nil)
            expectNoSidecars(of: store)
        }
    }

    private func expectNoSidecars(of store: URL, sourceLocation: SourceLocation = #_sourceLocation) {
        let walBytes = size(sidecar(store, "-wal"))
        let shmBytes = size(sidecar(store, "-shm"))
        #expect(walBytes == nil, "no -wal expected", sourceLocation: sourceLocation)
        #expect(shmBytes == nil, "no -shm expected", sourceLocation: sourceLocation)
    }

    private func exists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    private func sidecar(_ store: URL, _ suffix: String) -> URL {
        store.deletingLastPathComponent().appendingPathComponent(store.lastPathComponent + suffix)
    }

    /// File size in bytes, or nil when the item does not exist.
    private func size(_ url: URL) -> Int? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return (try? FileManager.default.attributesOfItem(atPath: url.path))?[.size] as? Int
    }

    private func permissions(_ url: URL) -> Int? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.posixPermissions] as? Int
    }
}
