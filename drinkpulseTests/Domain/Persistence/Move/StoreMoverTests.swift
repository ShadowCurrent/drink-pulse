import Foundation
import Testing
@testable import drinkpulse

/// The move of the store to the App Group (ADR 0025, plan 0059), with real stores of 300 drinks in
/// temporary folders.
@MainActor
struct StoreMoverTests {

    // MARK: - A clean move

    @Test func test_move_keepsEveryDrink_whenAllAreOnlyInTheWAL() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        #expect(image.records.snapshot.events.count == StoreImage.drinkCount)
        try MoveFixture.with(image.files) { fixture in
            let mainAlone = fixture.root.appending(path: "MainAlone/default.store")
            try FileManager.default.createDirectory(
                at: mainAlone.deletingLastPathComponent(), withIntermediateDirectories: true
            )
            try FileManager.default.copyItem(at: fixture.source, to: mainAlone)
            #expect(try fixture.records(at: mainAlone).snapshot.eventCount == 0)

            try fixture.mover().run()

            #expect(try fixture.sourceFiles() == image.files)
            #expect(try fixture.targetFiles() == image.movedFiles)
            #expect(try fixture.groupNames() == ["Store"])
            #expect(try fixture.records(at: fixture.target) == image.records)
            #expect(try fixture.sourceFiles() == image.files)
        }
    }

    /// Before the rename, so that no store is ever at the new place without the class.
    @Test func test_move_setsTheClassOfEveryItem_beforeTheRename() throws {
        try MoveFixture.with(try StoreImage.withAllDrinksInTheWAL().files) { fixture in
            var items: [String] = []
            try StoreMover(
                source: fixture.source, targetFolder: fixture.targetFolder, ops: .live, available: nil, sync: { _ in },
                setClass: {
                    #expect(!fixture.targetExists)
                    items.append($0.lastPathComponent.hasPrefix("Store.incoming-") ? "folder" : $0.lastPathComponent)
                }
            ).run()
            #expect(items.sorted() == ["default.store", "default.store-wal", "default.store.state.json", "folder"])
        }
    }

    @Test func test_move_worksInTheOppositeDirection() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        try MoveFixture.with(image.files) { fixture in
            try fixture.mover().run()
            let appFolder = fixture.root.appending(path: "App/Store", directoryHint: .isDirectory)

            try StoreMover(source: fixture.target, targetFolder: appFolder, ops: .live, available: nil).run()

            #expect(try fixture.targetFiles() == image.movedFiles)
            #expect(try MoveFixture.files(in: appFolder) == image.movedFiles)
            #expect(try fixture.records(at: appFolder.appending(path: "default.store")) == image.records)
        }
    }

    @Test func test_move_copiesTheMainFile_whenThereIsNothingElse() throws {
        let main = ["default.store": Data("main".utf8)]
        try MoveFixture.with(main) { fixture in
            try fixture.mover().run()
            #expect(try fixture.targetFiles() == main)
        }
    }

    @Test func test_move_createsTheParentOfTheTarget_whenItIsMissing() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        try MoveFixture.with(image.files) { fixture in
            try FileManager.default.removeItem(at: fixture.group)
            try fixture.mover().run()
            #expect(try fixture.targetFiles() == image.movedFiles)
        }
    }

    // MARK: - Forcing to disk

    @Test func test_move_flushesAllCopiesBeforeTheRename_andTheParentAfterIt() throws {
        let image = try StoreImage.withAllDrinksInTheWAL()
        try MoveFixture.with(image.files) { fixture in
            let recorder = MoveRecorder()
            #expect(fixture.launch(recorder) == nil)

            let operations = recorder.operations
            let rename = try #require(operations.firstIndex { $0.kind == .move })
            let lastChange = try #require(operations.lastIndex { $0.kind == .copy || $0.kind == .makeDirectory })
            let flushed = operations.indices.filter { operations[$0].kind == .sync }
            let before = flushed.filter { $0 < rename }
            let incoming = try #require(operations.first { $0.kind == .makeDirectory }).url
            let copies = image.movedFiles.keys.map { incoming.appending(path: $0).path }

            #expect(before.allSatisfy { $0 > lastChange })
            #expect(Set(before.map { operations[$0].url.path }) == Set(copies + [incoming.path]))
            #expect(flushed.filter { $0 > rename }.map { operations[$0].url.path } == [fixture.group.path])
        }
    }

    @Test func test_flushToDisk_acceptsFilesAndFolders() throws {
        try MoveFixture.with(["default.store": Data("main".utf8)]) { fixture in
            try StoreMover.flushToDisk(fixture.source)
            try StoreMover.flushToDisk(fixture.group)
        }
    }

    /// The null device has no `F_FULLFSYNC`, but `fsync` works on it.
    @Test func test_flushToDisk_usesFsync_whenTheFullFlushIsNotSupported() throws {
        let descriptor = open("/dev/null", O_RDONLY)
        defer { close(descriptor) }
        try #require(fcntl(descriptor, F_FULLFSYNC) == -1)
        try StoreMover.flushToDisk(URL(filePath: "/dev/null"))
    }

    @Test func test_flushToDisk_throws_whenTheFileIsMissing() {
        #expect(throws: POSIXError(.ENOENT)) {
            try StoreMover.flushToDisk(FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        }
    }

    /// A pipe cannot be flushed at all.
    @Test func test_flushToDisk_throws_whenTheFlushFails() {
        let pipe = Pipe()
        defer { withExtendedLifetime(pipe) {} }
        #expect(throws: POSIXError(.EBADF)) {
            try StoreMover.flushToDisk(URL(filePath: "/dev/fd/\(pipe.fileHandleForReading.fileDescriptor)"))
        }
    }
}
