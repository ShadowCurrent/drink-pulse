import Foundation
import Testing
@testable import drinkpulse

/// A class, so that `deinit` can delete the folder of each test.
final class StoreReadyMarkerTests {
    private let folder: URL
    private let url: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "store-ready-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appending(path: "store-ready.json")
    }

    deinit {
        // Best effort: a folder left behind in tmp does not affect another test.
        try? FileManager.default.removeItem(at: folder)
    }

    // MARK: - Schema name

    /// The widget cannot see `MigrationPlan`, so the name is written down twice.
    @Test func currentSchemaName_isTheLastSchemaOfTheMigrationPlan() throws {
        let last = try #require(MigrationPlan.schemas.last)
        #expect(StoreSchemaName.current == String(describing: last))
    }

    // MARK: - Writing and reading

    @Test func writeThenRead_returnsTheMarker() throws {
        let marker = StoreReadyMarker(schema: "SchemaV7")
        try marker.write(to: url)
        #expect(StoreReadyMarker.read(at: url) == marker)
        #expect(StoreReadyMarker.read(at: url)?.schema == "SchemaV7")
    }

    @Test func write_replacesTheOldMarker() throws {
        try StoreReadyMarker(schema: "SchemaV6").write(to: url)
        try StoreReadyMarker(schema: "SchemaV7").write(to: url)
        #expect(StoreReadyMarker.read(at: url)?.schema == "SchemaV7")
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["store-ready.json"])
    }

    @Test func write_intoAMissingFolder_throws() {
        #expect(throws: CocoaError.self) {
            try StoreReadyMarker(schema: "SchemaV7").write(to: folder.appending(path: "missing/store-ready.json"))
        }
    }

    /// The format ships to devices, and the app and the widget can have different versions for a moment.
    @Test func read_knowsTheShippedFormat() throws {
        try Data(#"{"formatVersion":1,"schema":"SchemaV7"}"#.utf8).write(to: url)
        #expect(StoreReadyMarker.read(at: url) == StoreReadyMarker(schema: "SchemaV7"))
    }

    // MARK: - No usable marker

    @Test func read_withoutAFile_isNil() {
        #expect(StoreReadyMarker.read(at: url) == nil)
    }

    @Test(arguments: ["", "not json", #"{"formatVersion":1}"#, #"{"schema":"SchemaV7"}"#])
    func read_ofADamagedMarker_isNil(content: String) throws {
        try Data(content.utf8).write(to: url)
        #expect(StoreReadyMarker.read(at: url) == nil)
    }

    @Test func read_ofANewerFormat_isNil() throws {
        try Data(#"{"formatVersion":2,"schema":"SchemaV7"}"#.utf8).write(to: url)
        #expect(StoreReadyMarker.read(at: url) == nil)
    }

    /// A folder in place of the file stands for every read error other than "no such file".
    @Test func read_ofAFileThatCannotBeOpened_isNil() throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
        #expect(StoreReadyMarker.read(at: url) == nil)
    }

    // MARK: - Removing

    @Test func remove_deletesTheMarker() throws {
        try StoreReadyMarker(schema: "SchemaV7").write(to: url)
        try StoreReadyMarker.remove(at: url)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func remove_withoutAFile_isNoError() throws {
        try StoreReadyMarker.remove(at: url)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    /// The caller has to know: a marker that stays would let the widget read while files change.
    @Test func remove_thatFails_throws_andTheMarkerStays() throws {
        try StoreReadyMarker(schema: "SchemaV7").write(to: url)
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: folder.path)
        #expect(throws: CocoaError.self) { try StoreReadyMarker.remove(at: url) }
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
        #expect(FileManager.default.fileExists(atPath: url.path))
    }
}
