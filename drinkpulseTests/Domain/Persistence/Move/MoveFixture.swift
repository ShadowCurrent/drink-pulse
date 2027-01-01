import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Every record of a store with every field. `StoreSnapshot` has no time zone.
struct StoreRecords: Equatable {
    let snapshot: StoreSnapshot
    let timeZones: [UUID: String?]

    @MainActor
    static func take(from context: ModelContext) throws -> StoreRecords {
        let drinks = try context.fetch(FetchDescriptor<ConsumptionEvent>())
        return StoreRecords(
            snapshot: try .take(from: context),
            timeZones: Dictionary(drinks.map { ($0.uuid, $0.timeZoneIdentifier) }, uniquingKeysWith: { first, _ in first })
        )
    }
}

/// The files of one old store, as a killed app leaves them, and the records in them.
@MainActor
struct StoreImage {
    static let drinkCount = 300

    let files: [String: Data]
    let records: StoreRecords

    /// What a move has to bring to the new place.
    var movedFiles: [String: Data] { files.filter { $0.key != "default.store-shm" } }

    private static var cached: StoreImage?

    /// 300 drinks that are only in the `-wal`, with different values, and a state file. Built once, in a
    /// folder of its own. Every value is made up.
    static func withAllDrinksInTheWAL() throws -> StoreImage {
        if let cached { return cached }
        let image = try StoreFailureFixture.withTemporaryDirectory { folder in
            let url = folder.appending(path: "default.store")
            try StoreStateFile.save(
                StoreState(schemaMarker: SchemaMarker(appSchema: "SchemaV7", fileDigest: "made-up")),
                at: StoreStateFile.url(forStore: url), protectionFrom: nil
            )
            let image = try autoreleasepool {
                let container = try StoreFailureFixture.makeSeededContainer(at: url, events: drinkCount)
                try fillInEveryField(container.mainContext)
                // Closing the store would write the drinks into the main file, so it is read while open.
                return try withExtendedLifetime(container) {
                    StoreImage(files: try MoveFixture.files(in: folder), records: try .take(from: container.mainContext))
                }
            }
            #expect(StoreHandles.waitUntilClosed(under: folder))
            return image
        }
        cached = image
        return image
    }

    private static func fillInEveryField(_ context: ModelContext) throws {
        for (index, drink) in try context.fetch(FetchDescriptor<ConsumptionEvent>()).enumerated() {
            drink.volumeMl = 100 + Double(index)
            drink.abv = 0.04 + Double(index) / 10_000
            drink.quantity = 1 + index % 3
            drink.enteredUnit = index.isMultiple(of: 3) ? .imperial : .metric
            drink.category = index.isMultiple(of: 5) ? .wine : .beer
            drink.icon = "icon-\(index)"
            drink.customName = "Drink \(index)"
            drink.notes = "Note \(index)"
            drink.price = Double(index) / 4
            drink.priceCurrency = index.isMultiple(of: 2) ? "EUR" : "GBP"
            drink.healthKitUUID = UUID()
            drink.timeZoneIdentifier = index.isMultiple(of: 2) ? "Asia/Tokyo" : nil
            drink.touch()
        }
        try context.save()
    }
}

/// An app folder with an old store and a group folder without one, in one temporary folder.
@MainActor
struct MoveFixture {
    let root: URL

    var source: URL { root.appending(path: "App/default.store") }
    var group: URL { root.appending(path: "Group", directoryHint: .isDirectory) }
    var targetFolder: URL { group.appending(path: "Store", directoryHint: .isDirectory) }
    var target: URL { targetFolder.appending(path: "default.store") }

    var targetExists: Bool { FileManager.default.fileExists(atPath: targetFolder.path) }

    static func with(_ files: [String: Data], _ body: (MoveFixture) throws -> Void) throws {
        try StoreFailureFixture.withTemporaryDirectory { root in
            let fixture = MoveFixture(root: root)
            let app = fixture.source.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: app, withIntermediateDirectories: true)
            try FileManager.default.createDirectory(at: fixture.group, withIntermediateDirectories: true)
            for (name, data) in files { try data.write(to: app.appending(path: name)) }
            try body(fixture)
        }
    }

    func mover(
        ops: StoreFileOps = .live, available: Int64? = nil, sync: @escaping (URL) throws -> Void = { _ in }
    ) -> StoreMover {
        StoreMover(source: source, targetFolder: targetFolder, ops: ops, available: available, sync: sync)
    }

    /// Runs one move like one launch. Returns its error, if any.
    func launch(_ recorder: MoveRecorder) -> StoreMoveError? {
        do throws(StoreMoveError) {
            try mover(ops: recorder.ops, sync: recorder.sync).run()
            return nil
        } catch {
            return error
        }
    }

    // MARK: - What is on disk

    /// The bytes of all files directly in `folder`. Read them before a container opens the store, because
    /// opening changes the files.
    static func files(in folder: URL) throws -> [String: Data] {
        var result: [String: Data] = [:]
        for name in try FileManager.default.contentsOfDirectory(atPath: folder.path) {
            result[name] = try Data(contentsOf: folder.appending(path: name))
        }
        return result
    }

    func sourceFiles() throws -> [String: Data] { try Self.files(in: source.deletingLastPathComponent()) }
    func targetFiles() throws -> [String: Data] { try Self.files(in: targetFolder) }
    func groupNames() throws -> [String] { try FileManager.default.contentsOfDirectory(atPath: group.path).sorted() }

    /// The records that a new container returns.
    static func records(at url: URL) throws -> StoreRecords {
        let records = try autoreleasepool {
            let container = try ModelContainer(
                for: MigrationFixtures.liveSchema(), configurations: [MigrationFixtures.liveConfiguration(at: url)]
            )
            return try StoreRecords.take(from: container.mainContext)
        }
        #expect(StoreHandles.waitUntilClosed(under: url.deletingLastPathComponent()))
        return records
    }
}
