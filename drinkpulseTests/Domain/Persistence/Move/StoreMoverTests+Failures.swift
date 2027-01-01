import Foundation
import Testing
@testable import drinkpulse

/// A move that cannot be done: a typed error, the source as it was, and nothing left in the group.
extension StoreMoverTests {

    private struct Injected: Error {}

    private nonisolated static let outOfSpace = CocoaError(.fileWriteOutOfSpace)

    private func expectFailure(
        _ expected: StoreMoveError, in fixture: MoveFixture, leaving files: [String: Data], group: [String] = [],
        ops: StoreFileOps = .live, available: Int64? = nil, sync: @escaping (URL) throws -> Void = { _ in }
    ) throws {
        #expect(throws: expected) { try fixture.mover(ops: ops, available: available, sync: sync).run() }
        #expect(try fixture.sourceFiles() == files)
        #expect(try fixture.groupNames() == group)
    }

    // MARK: - Compare

    @Test(arguments: ["default.store", "default.store-wal", "default.store.state.json"])
    func test_move_failsAndKeepsTheSource_whenACopyDiffers(name: String) throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        try MoveFixture.with(image.files) { fixture in
            var ops = StoreFileOps.live
            ops.copy = { source, copy in
                try StoreFileOps.live.copy(source, copy)
                guard copy.lastPathComponent == name else { return }
                var data = try Data(contentsOf: copy)
                data[data.count - 1] ^= 1
                try data.write(to: copy)
            }
            try expectFailure(.different, in: fixture, leaving: image.files, ops: ops)
        }
    }

    enum Change: CaseIterable { case mainIsWritten, mainVanishes, walAppears, walVanishes }

    /// Somebody else uses the old store during the copy. The change comes after the last copy. When the
    /// main file is gone, the copy may be the last one, so it stays.
    @Test(arguments: Change.allCases)
    func test_move_fails_whenTheSourceChangesDuringTheCopy(change: Change) throws {
        var files = try StoreImage.withAllDrinksInTheWAL().files
        if change == .walAppears { files["default.store-wal"] = nil }
        try MoveFixture.with(files) { fixture in
            let main = fixture.source
            let wal = StoreFileSet(storeURL: main).url(suffix: "-wal")
            var ops = StoreFileOps.live
            ops.copy = { source, copy in
                try StoreFileOps.live.copy(source, copy)
                guard copy.lastPathComponent.hasSuffix(".state.json") else { return }
                switch change {
                case .mainIsWritten: try Data("written".utf8).write(to: main)
                case .mainVanishes: try StoreFileOps.live.remove(main)
                case .walAppears: try Data("new".utf8).write(to: wal)
                case .walVanishes: try StoreFileOps.live.remove(wal)
                }
            }
            let copied = files.filter { $0.key != "default.store-shm" }
            switch change {
            case .mainIsWritten: files["default.store"] = Data("written".utf8)
            case .mainVanishes: files["default.store"] = nil
            case .walAppears: files["default.store-wal"] = Data("new".utf8)
            case .walVanishes: files["default.store-wal"] = nil
            }
            #expect(throws: StoreMoveError.different) { try fixture.mover(ops: ops).run() }
            #expect(try fixture.sourceFiles() == files)
            guard change == .mainVanishes else {
                #expect(try fixture.groupNames() == [])
                return
            }
            let name = try #require(try fixture.groupNames().first)
            #expect(name.hasPrefix("Store.incoming-"))
            #expect(try MoveFixture.files(in: fixture.group.appending(path: name)) == copied)
        }
    }

    // MARK: - Space

    @Test func test_move_failsAndKeepsTheSource_whenTheDiskIsFull() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        try MoveFixture.with(image.files) { fixture in
            var ops = StoreFileOps.live
            ops.copy = { source, copy in
                guard copy.lastPathComponent.hasSuffix("-wal") else { return try StoreFileOps.live.copy(source, copy) }
                try Data("half".utf8).write(to: copy)
                throw Self.outOfSpace
            }
            try expectFailure(.outOfSpace, in: fixture, leaving: image.files, ops: ops)

            ops = .live
            ops.makeDirectory = { _ in throw Self.outOfSpace }
            try expectFailure(.outOfSpace, in: fixture, leaving: image.files, ops: ops)

            try expectFailure(.outOfSpace, in: fixture, leaving: image.files, sync: { _ in throw POSIXError(.ENOSPC) })
        }
    }

    @Test(arguments: [(1_000, 50_000_000), (25_000_001, 50_000_002), (Int64.max / 2 + 1, Int64.max)])
    func test_move_needsTwiceTheStoreSizeAndAtLeast50MB(storeBytes: Int64, needed: Int64) throws {
        let files = ["default.store": Data("main".utf8)]
        try MoveFixture.with(files) { fixture in
            let recorder = MoveRecorder()
            var ops = recorder.ops
            ops.size = { _ in storeBytes }
            try expectFailure(.outOfSpace, in: fixture, leaving: files, ops: ops, available: needed - 1)
            #expect(!recorder.operations.contains { $0.kind == .makeDirectory })

            try fixture.mover(ops: ops, available: needed).run()
            #expect(try fixture.targetFiles() == files)
        }
    }

    // MARK: - Nothing to move, or already there

    @Test(arguments: [[:], ["default.store": Data("new".utf8)]])
    func test_move_failsAndKeepsTheSource_whenTheTargetExists(existing: [String: Data]) throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        try MoveFixture.with(image.files) { fixture in
            try FileManager.default.createDirectory(at: fixture.targetFolder, withIntermediateDirectories: true)
            for (name, data) in existing { try data.write(to: fixture.targetFolder.appending(path: name)) }

            try expectFailure(.targetExists, in: fixture, leaving: image.files, group: ["Store"])
            #expect(try fixture.targetFiles() == existing)
        }
    }

    /// Without its main file the old place has no store. An incoming folder could then be the last copy,
    /// so it stays.
    @Test func test_move_createsAndRemovesNothing_whenTheSourceIsMissing() throws {
        let files = ["default.store-wal": Data("wal".utf8)]
        try MoveFixture.with(files) { fixture in
            try FileManager.default.createDirectory(
                at: fixture.group.appending(path: "Store.incoming-1"), withIntermediateDirectories: true
            )
            try expectFailure(.sourceMissing, in: fixture, leaving: files, group: ["Store.incoming-1"])
        }
    }

    // MARK: - A failing step

    @Test func test_move_failsAndKeepsTheSource_whenAFileOperationFails() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        try MoveFixture.with(image.files) { fixture in
            var ops = StoreFileOps.live
            ops.makeDirectory = { _ in throw Injected() }
            try expectFailure(.copyFailed, in: fixture, leaving: image.files, ops: ops)

            ops = .live
            ops.copy = { _, _ in throw Injected() }
            try expectFailure(.copyFailed, in: fixture, leaving: image.files, ops: ops)

            ops = .live
            ops.move = { _, _ in throw Injected() }
            try expectFailure(.renameFailed, in: fixture, leaving: image.files, ops: ops)

            try expectFailure(.copyFailed, in: fixture, leaving: image.files, sync: { _ in throw Injected() })
        }
    }

    /// The rename is the switch. An error after it must not send the app back to the old store.
    @Test func test_move_succeeds_whenAnErrorComesAfterTheRename() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        try MoveFixture.with(image.files) { fixture in
            var ops = StoreFileOps.live
            ops.move = { source, target in
                try StoreFileOps.live.move(source, target)
                throw Injected()
            }
            let parent = fixture.group.path
            try fixture.mover(ops: ops, sync: { if $0.path == parent { throw Injected() } }).run()

            #expect(try fixture.sourceFiles() == image.files)
            #expect(try fixture.targetFiles() == image.movedFiles)
            #expect(try fixture.groupNames() == ["Store"])
        }
    }

    // MARK: - Leftovers

    @Test func test_removeLeftovers_removesOnlyIncomingFoldersOfTheTarget() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        try MoveFixture.with(image.files) { fixture in
            try fixture.mover().run()
            let others = ["Store.incoming", "Store-2", "Store.old-1", "MyStore.incoming-1", ".incoming-1", "Library"]
            for name in others + ["Store.incoming-1", "Store.incoming-ab12cd34"] {
                let folder = fixture.group.appending(path: name)
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                try Data("file".utf8).write(to: folder.appending(path: "default.store"))
            }
            fixture.mover().removeLeftovers()

            #expect(try fixture.groupNames() == (others + ["Store"]).sorted())
            #expect(try fixture.targetFiles() == image.movedFiles)
            #expect(try fixture.sourceFiles() == image.files)
        }
    }

    /// Neither place has a main file, so an incoming folder could be the last copy. An empty target folder
    /// does not change that.
    @Test(arguments: [false, true])
    func test_removeLeftovers_removesNothing_whenThereIsNoStore(withEmptyTarget: Bool) throws {
        try MoveFixture.with([:]) { fixture in
            let names = ["Store.incoming-1"] + (withEmptyTarget ? ["Store"] : [])
            for name in names {
                try FileManager.default.createDirectory(
                    at: fixture.group.appending(path: name), withIntermediateDirectories: true
                )
            }
            fixture.mover().removeLeftovers()
            #expect(try fixture.groupNames() == names.sorted())
        }
    }

    /// The old store may be gone once the new one is confirmed.
    @Test func test_removeLeftovers_removesThem_whenOnlyTheTargetExists() throws {
        try MoveFixture.with(["default.store": Data("main".utf8)]) { fixture in
            try fixture.mover().run()
            try FileManager.default.removeItem(at: fixture.source)
            try FileManager.default.createDirectory(
                at: fixture.group.appending(path: "Store.incoming-1"), withIntermediateDirectories: true
            )
            fixture.mover().removeLeftovers()
            #expect(try fixture.groupNames() == ["Store"])
        }
    }

    @Test func test_move_goesOn_whenALeftoverCannotBeRemoved() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        try MoveFixture.with(image.files) { fixture in
            try FileManager.default.createDirectory(
                at: fixture.group.appending(path: "Store.incoming-1"), withIntermediateDirectories: true
            )
            var ops = StoreFileOps.live
            ops.remove = { _ in throw Injected() }
            try fixture.mover(ops: ops).run()

            #expect(try fixture.targetFiles() == image.movedFiles)
            #expect(try fixture.groupNames() == ["Store", "Store.incoming-1"])
        }
    }
}
