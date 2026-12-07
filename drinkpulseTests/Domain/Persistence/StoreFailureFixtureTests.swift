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
        #expect(!FileManager.default.fileExists(atPath: removed.path))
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
        #expect(!FileManager.default.fileExists(atPath: removed.path),
                "fixture directory for \(category) must be removed, permissions included")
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
        #expect(!FileManager.default.fileExists(atPath: removed.path))
    }

    @Test func twoFixturesOfOneCategory_useDistinctDirectories() throws {
        let first = try StoreFailureFixture.with(.empty) { $0.directory }
        let second = try StoreFailureFixture.with(.empty) { $0.directory }
        #expect(first != second)
        #expect(!FileManager.default.fileExists(atPath: first.path))
        #expect(!FileManager.default.fileExists(atPath: second.path))
    }

    @Test func restorePermissionsThenRemove_isIdempotent() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("store-failure-\(UUID().uuidString)")
        let locked = root.appendingPathComponent("locked", isDirectory: true)
        try fm.createDirectory(at: locked, withIntermediateDirectories: true)
        let file = root.appendingPathComponent("unreadable.bin")
        #expect(fm.createFile(atPath: file.path, contents: Data([1, 2, 3])))
        try fm.setAttributes([.posixPermissions: 0o000], ofItemAtPath: file.path)
        try fm.setAttributes([.posixPermissions: 0o555], ofItemAtPath: locked.path)
        try fm.setAttributes([.posixPermissions: 0o555], ofItemAtPath: root.path)

        StoreFailureFixture.restorePermissionsThenRemove(root)
        StoreFailureFixture.restorePermissionsThenRemove(root)

        #expect(!fm.fileExists(atPath: root.path))
    }

    // MARK: - Helpers

    private func expectPostcondition(of fixture: StoreFailureFixture.Fixture) throws {
        let store = fixture.storeURL
        switch fixture.category {
        case .garbage:
            #expect(size(store) == 4096)
            expectNoSidecars(of: store)
        case .empty:
            #expect(size(store) == 0)
            expectNoSidecars(of: store)
        case .truncated:
            #expect(size(store) == 100)
            #expect(size(sidecar(store, "-shm")) != nil, "-shm must stay so the read-only probe reaches rc 11")
            #expect(size(sidecar(store, "-wal")) == 0)
        case .unreadable:
            #expect(permissions(store) == 0o000)
            #expect(!FileManager.default.isReadableFile(atPath: store.path))
        case .readOnlyDirectory:
            #expect(permissions(fixture.directory) == 0o555)
            #expect(size(store) != nil)
            expectNoSidecars(of: store)
            #expect(!FileManager.default.isWritableFile(atPath: fixture.directory.path))
        case .unknownModelVersion:
            #expect(try StoreMetadataReader.read(at: store).identifiers == ["5.0.0"])
        case .storeNewerThanApp:
            let newer = try StoreMetadataReader.read(at: store).digest
            let current = try StoreFailureFixture.withTemporaryDirectory { directory in
                let url = directory.appendingPathComponent("Current.sqlite")
                try StoreFailureFixture.seedValidStore(at: url, events: 1)
                return try StoreMetadataReader.read(at: url).digest
            }
            #expect(newer != current, "a SchemaV99 store must not carry the V5 digest")
        case .mainWithoutWal:
            #expect((fixture.sourceWalBytes ?? 0) > 0, "the source -wal must hold data at copy time")
            #expect(size(store) != nil)
            expectNoSidecars(of: store)
        }
    }

    private func expectNoSidecars(of store: URL, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(size(sidecar(store, "-wal")) == nil, "no -wal expected", sourceLocation: sourceLocation)
        #expect(size(sidecar(store, "-shm")) == nil, "no -shm expected", sourceLocation: sourceLocation)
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
