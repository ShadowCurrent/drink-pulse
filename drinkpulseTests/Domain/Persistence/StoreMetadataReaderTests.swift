import Testing
import Foundation
import SQLite3
@testable import drinkpulse

// `StoreMetadataReader.read` keeps "no row" (SQLITE_DONE) apart from other step results, so a
// busy or corrupt store is not reported as a missing `Z_METADATA` row.
@MainActor
struct StoreMetadataReaderTests {

    @Test func emptyMetadataTable_throwsNoRow() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let url = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
            var db: OpaquePointer?
            let openRC = sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil)
            let createRC = sqlite3_exec(db, "CREATE TABLE Z_METADATA (Z_PLIST BLOB)", nil, nil, nil)
            sqlite3_close(db)
            #expect(openRC == SQLITE_OK)
            #expect(createRC == SQLITE_OK)

            #expect(throws: StoreMetadataReader.ReadError.noRow) {
                try StoreMetadataReader.read(at: url)
            }
        }
    }

    @Test func missingMetadataTable_throwsPrepareWithResultCode() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let url = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
            var db: OpaquePointer?
            let openRC = sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil)
            let createRC = sqlite3_exec(db, "CREATE TABLE Other (Id INTEGER)", nil, nil, nil)
            sqlite3_close(db)
            #expect(openRC == SQLITE_OK)
            #expect(createRC == SQLITE_OK)

            #expect(throws: StoreMetadataReader.ReadError.prepare(SQLITE_ERROR)) {
                try StoreMetadataReader.read(at: url)
            }
        }
    }
}
