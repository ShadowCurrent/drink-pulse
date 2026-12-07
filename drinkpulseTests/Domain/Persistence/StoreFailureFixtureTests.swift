import Testing
import Foundation
import SQLite3
@testable import drinkpulse

// FOUND-01: the store-failure fixture builder produces each category with its file-level
// postcondition and always cleans up after itself.
@MainActor
struct StoreFailureFixtureTests {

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
}
