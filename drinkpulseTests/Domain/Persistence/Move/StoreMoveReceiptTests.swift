import Foundation
import Testing
@testable import drinkpulse

/// A class, so that `deinit` can delete the folder of each test.
final class StoreMoveReceiptTests {
    private let folder: URL
    private var url: URL { folder.appending(path: StoreLocation.receiptName) }

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "store-receipt-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    deinit {
        // Best effort: a folder left behind in tmp does not affect another test.
        try? FileManager.default.removeItem(at: folder)
    }

    private static func atomically(_ data: Data, _ url: URL) throws { try data.write(to: url, options: .atomic) }

    private static let full = StoreMoveReceipt(
        origin: .moved, movedAt: Date(timeIntervalSinceReferenceDate: 800_000_000.25),
        counts: StoreRecordCounts(drinks: 3, templates: 2, profiles: 1),
        oldFiles: StoreFingerprint(
            main: .init(size: 4_096, modifiedNs: 1_700_000_000_123_456_789), wal: .init(size: 512, modifiedNs: 2)
        ),
        comparison: .equal, confirmedAt: Date(timeIntervalSinceReferenceDate: 800_000_001), launchesSinceConfirmed: 2,
        removalStartedAt: Date(timeIntervalSinceReferenceDate: 800_300_000), copyFolderName: "made-up",
        oldStoreRemovedAt: Date(timeIntervalSinceReferenceDate: 800_300_001)
    )

    /// Version 1 as it ships. It may never change: receipts on devices look like this.
    private static let fullJSON = """
        {"formatVersion":1,"origin":"moved","movedAt":800000000.25,
        "counts":{"drinks":3,"templates":2,"profiles":1},
        "oldFiles":{"main":{"size":4096,"modifiedNs":1700000000123456789},"wal":{"size":512,"modifiedNs":2}},
        "comparison":"equal","confirmedAt":800000001,"launchesSinceConfirmed":2,
        "removalStartedAt":800300000,"copyFolderName":"made-up","oldStoreRemovedAt":800300001}
        """
    private static let createdJSON = #"{"formatVersion":1,"origin":"created","movedAt":5,"launchesSinceConfirmed":0}"#

    private static func object(_ data: Data) throws -> NSDictionary {
        try #require(try JSONSerialization.jsonObject(with: data) as? NSDictionary)
    }

    // MARK: - The format

    @Test func test_version1_isWrittenAsShipped() throws {
        try Self.full.save(to: url, write: Self.atomically)
        #expect(try Self.object(Data(contentsOf: url)) == Self.object(Data(Self.fullJSON.utf8)))

        let created = StoreMoveReceipt(origin: .created, movedAt: Date(timeIntervalSinceReferenceDate: 5))
        try created.save(to: url, write: Self.atomically)
        #expect(try Self.object(Data(contentsOf: url)) == Self.object(Data(Self.createdJSON.utf8)))
    }

    @Test func test_version1_isReadAsShipped() throws {
        try Data(Self.fullJSON.utf8).write(to: url)
        #expect(StoreMoveReceipt.load(at: url) == .loaded(Self.full))
        try Data(Self.createdJSON.utf8).write(to: url)
        let created = StoreMoveReceipt(origin: .created, movedAt: Date(timeIntervalSinceReferenceDate: 5))
        #expect(StoreMoveReceipt.load(at: url) == .loaded(created))
    }

    @Test(arguments: [("different", StoreMoveReceipt.Comparison.different), ("unreadable", .unreadable)])
    func test_comparison_isReadAsShipped(name: String, comparison: StoreMoveReceipt.Comparison) throws {
        try Data(Self.fullJSON.replacing("equal", with: name).utf8).write(to: url)
        var expected = Self.full
        expected.comparison = comparison
        #expect(StoreMoveReceipt.load(at: url) == .loaded(expected))
    }

    /// A later build of the same version may add fields.
    @Test func test_unknownField_isIgnored() throws {
        try Data(Self.createdJSON.replacing("{", with: #"{"later":[1],"#).utf8).write(to: url)
        let created = StoreMoveReceipt(origin: .created, movedAt: Date(timeIntervalSinceReferenceDate: 5))
        #expect(StoreMoveReceipt.load(at: url) == .loaded(created))
    }

    // MARK: - No usable receipt

    @Test func test_load_isMissing_withoutAFile() {
        #expect(StoreMoveReceipt.load(at: url) == .missing)
    }

    @Test(arguments: [
        "", "receipt", "{}", #"{"formatVersion":1,"origin":"created"}"#,
        createdJSON.replacing("created", with: "something"),
        createdJSON.replacing(#""formatVersion":1"#, with: #""formatVersion":2"#)
    ])
    func test_load_isUnreadable_whenDamagedOrNewer(content: String) throws {
        try Data(content.utf8).write(to: url)
        #expect(StoreMoveReceipt.load(at: url) == .unreadable)
    }

    /// A folder in place of the file stands for every read error other than "no such file".
    @Test func test_load_isUnreadable_whenTheFileCannotBeOpened() throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
        #expect(StoreMoveReceipt.load(at: url) == .unreadable)
    }

    @Test func test_save_throws_whenTheWriteFails() {
        struct Injected: Error {}
        #expect(throws: Injected.self) { try Self.full.save(to: url) { _, _ in throw Injected() } }
    }

    // MARK: - What belongs to the old place

    @Test func test_expectedOldFiles_isNothing_withoutAnOldStoreOrAfterItsRemoval() {
        var receipt = Self.full
        #expect(receipt.expectedOldFiles == StoreFingerprint())
        receipt.oldStoreRemovedAt = nil
        #expect(receipt.expectedOldFiles == Self.full.oldFiles)
        receipt.oldFiles = nil
        #expect(receipt.expectedOldFiles == StoreFingerprint())
    }
}
