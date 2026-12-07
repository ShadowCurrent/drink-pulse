import Foundation
import SQLite3
import Testing
@testable import drinkpulse

/// D-14: the read-only `SQLite3` probe results the Phase 14 classifier and backup rely on
/// (14-CONTEXT D-02), re-pinned as repository tests on the iOS 27.2 simulator. Every connection
/// is `SQLITE_OPEN_READONLY` through `StoreMetadataReader`; no Core Data type is used.
///
/// Corruption evidence is only rc 11, rc 26 and a `quick_check` that is not `ok`. rc 14 means
/// "cannot tell" (for example missing sidecars), never "corrupt". `12-ERROR-SHAPES.md` mirrors
/// these pins; update both together.
@MainActor
struct StoreProbeCharacterizationTests {

    static let countSQL = "SELECT count(*) FROM ZCONSUMPTIONEVENT"
    static let quickCheckSQL = "PRAGMA quick_check"
    static let metadataSQL = "SELECT Z_PLIST FROM Z_METADATA"

    @Test func liveContainer_probeSeesWalRows_andChangesNoFile() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let url = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
            let container = try StoreFailureFixture.makeSeededContainer(at: url, events: StoreFailureFixture.largeEventCount)
            try withExtendedLifetime(container) {
                let before = Self.sizes(of: url)
                let walBytes = before[1] ?? 0
                try #require(walBytes > 0, "the -wal must hold the seeded rows while the container is alive")
                let count = StoreMetadataReader.probe(at: url, sql: Self.countSQL)
                let check = StoreMetadataReader.probe(at: url, sql: Self.quickCheckSQL)
                let after = Self.sizes(of: url)
                #expect(count.firstText == "200", Self.hint("live WAL count"))
                #expect(check.firstText == "ok", Self.hint("live WAL quick_check"))
                #expect(before == after, Self.hint("live WAL file sizes"))
            }
        }
    }

    @Test func mainOnlyCopy_cannotBeOpenedReadOnly_rc14() throws {
        try StoreFailureFixture.with(.mainWithoutWal) { fixture in
            let result = StoreMetadataReader.probe(at: fixture.storeURL, sql: Self.quickCheckSQL)
            #expect(result.openRC == SQLITE_OK, Self.hint("main-only copy"))
            #expect(result.prepareRC == SQLITE_CANTOPEN, Self.hint("main-only copy"))
        }
    }

    @Test func truncatedWithSidecars_isMalformed_rc11() throws {
        try StoreFailureFixture.with(.truncated) { fixture in
            let result = StoreMetadataReader.probe(at: fixture.storeURL, sql: Self.quickCheckSQL)
            #expect(result.openRC == SQLITE_OK, Self.hint("truncated with sidecars"))
            #expect(result.prepareRC == SQLITE_CORRUPT, Self.hint("truncated with sidecars"))
        }
    }

    @Test func truncatedWithoutSidecars_cannotBeOpenedReadOnly_rc14() throws {
        try StoreFailureFixture.with(.truncated) { fixture in
            try StoreFailureFixture.removeSidecars(of: fixture.storeURL)
            let result = StoreMetadataReader.probe(at: fixture.storeURL, sql: Self.quickCheckSQL)
            #expect(result.openRC == SQLITE_OK, Self.hint("truncated without sidecars"))
            #expect(result.prepareRC == SQLITE_CANTOPEN, Self.hint("truncated without sidecars"))
        }
    }

    @Test func garbage_isNotADatabase_rc26() throws {
        try StoreFailureFixture.with(.garbage) { fixture in
            let result = StoreMetadataReader.probe(at: fixture.storeURL, sql: Self.quickCheckSQL)
            #expect(result.openRC == SQLITE_OK, Self.hint("garbage"))
            #expect(result.prepareRC == SQLITE_NOTADB, Self.hint("garbage"))
        }
    }

    @Test func unreadable_failsAtOpen_rc14() throws {
        try StoreFailureFixture.with(.unreadable) { fixture in
            let result = StoreMetadataReader.probe(at: fixture.storeURL, sql: Self.quickCheckSQL)
            #expect(result.openRC == SQLITE_CANTOPEN, Self.hint("unreadable"))
            #expect(result.prepareRC == nil, Self.hint("unreadable"))
        }
    }

    /// An empty file passes `quick_check`, so only a size or table check sees it.
    @Test func empty_passesQuickCheck_butHasNoMetadataTable() throws {
        try StoreFailureFixture.with(.empty) { fixture in
            let check = StoreMetadataReader.probe(at: fixture.storeURL, sql: Self.quickCheckSQL)
            let metadata = StoreMetadataReader.probe(at: fixture.storeURL, sql: Self.metadataSQL)
            #expect(check.firstText == "ok", Self.hint("empty quick_check"))
            #expect(metadata.prepareRC == SQLITE_ERROR, Self.hint("empty Z_METADATA"))
        }
    }

    /// Extra finding (not a ninth category): one damaged data page fails `quick_check`, yet the
    /// production open still opens and fetches every event, so an open is no health proof.
    @Test func damagedPage_failsQuickCheck_butProductionOpenStillSeesAllEvents() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let url = directory.appendingPathComponent(StoreFailureFixture.storeFileName)
            try StoreFailureFixture.seedValidStore(at: url, events: StoreFailureFixture.largeEventCount)
            try Self.overwriteLastFullPage(of: url)
            let check = StoreMetadataReader.probe(at: url, sql: Self.quickCheckSQL)
            #expect(check.prepareRC == SQLITE_OK, Self.hint("damaged page"))
            #expect(check.firstText != nil && check.firstText != "ok", Self.hint("damaged page"))
            let fixture = StoreFailureFixture.Fixture(directory: directory, storeURL: url, category: .truncated, sourceWalBytes: nil)
            StoreErrorShape.expect(
                StoreFailureFixture.open(fixture),
                is: .opens(eventCount: StoreFailureFixture.largeEventCount),
                for: "damaged page"
            )
        }
    }

    // MARK: - Helpers

    static func hint(_ label: String) -> Comment {
        Comment(rawValue: "probe result changed for \(label): review Phase 14 D-02 corruption evidence")
    }

    /// Sizes of the main file, `-wal` and `-shm` (nil when absent).
    static func sizes(of url: URL) -> [Int?] {
        [
            StoreFailureFixture.fileSize(url),
            StoreFailureFixture.fileSize(StoreFailureFixture.sidecarURL(url, suffix: "-wal")),
            StoreFailureFixture.fileSize(StoreFailureFixture.sidecarURL(url, suffix: "-shm")),
        ]
    }

    /// Overwrites the last full page of the main file with 0xFF. The page size is the big-endian
    /// value in header bytes 16-17, where 1 means 65536.
    static func overwriteLastFullPage(of url: URL) throws {
        let reader = try FileHandle(forReadingFrom: url)
        let header = try reader.read(upToCount: 18) ?? Data()
        try reader.close()
        try #require(header.count == 18, "the store must have a full SQLite header")
        let rawPageSize = Int(header[16]) << 8 | Int(header[17])
        let pageSize = rawPageSize == 1 ? 65_536 : rawPageSize
        let fileBytes = try #require(StoreFailureFixture.fileSize(url))
        let fullPages = fileBytes / pageSize
        try #require(fullPages > 1, "the store must have a data page after the header page")
        let writer = try FileHandle(forWritingTo: url)
        try writer.seek(toOffset: UInt64((fullPages - 1) * pageSize))
        try writer.write(contentsOf: Data(repeating: 0xFF, count: pageSize))
        try writer.close()
    }
}
