import Foundation
import os
import Testing
@testable import drinkpulse

/// Plan 15-01 Task 5: a read that ended the process is not repeated on its own. The marker is a
/// file, because it has to be on disk before the read starts.
@MainActor
struct RecoveredCopyLoaderTests {

    private struct ReadFailure: Error {}

    nonisolated private static let records = RecoveredRecords(events: [], templates: [], profile: nil, hasStoredIdentity: true)

    /// Counts the calls of the injected reader.
    private final class Reads: Sendable {
        private let state = OSAllocatedUnfairLock(initialState: [String]())
        var ids: [String] { state.withLock { $0 } }
        func add(_ id: String) { state.withLock { $0.append(id) } }
    }

    private static func loader(_ fixture: RecoveredCopyFixture, reads: Reads) -> RecoveredCopyLoader {
        RecoveredCopyLoader(marker: RecoveredReadMarker(root: fixture.root)) { id in
            reads.add(id)
            return records
        }
    }

    private static func isReadable(_ content: RecoveredCopyContent) -> Bool {
        if case .readable = content { return true }
        return false
    }

    private static func markerURL(_ fixture: RecoveredCopyFixture) -> URL {
        fixture.root.appendingPathComponent("reading.json")
    }

    /// The file an ended process leaves behind.
    private static func leaveMarker(_ ids: [String], in fixture: RecoveredCopyFixture) throws {
        try JSONEncoder().encode(ids).write(to: markerURL(fixture))
    }

    // MARK: - Load

    @Test func load_doesNotReadACopy_whoseLastReadDidNotFinish() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            try Self.leaveMarker(["copy"], in: fixture)
            let reads = Reads()
            #expect(!Self.isReadable(Self.loader(fixture, reads: reads).load("copy")))
            #expect(reads.ids.isEmpty)
            #expect(fixture.catalog.entries().map(\.id) == ["copy"])
        }
    }

    @Test func load_readsAgain_whenRetrying_andClearsTheMarker() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            try Self.leaveMarker(["copy"], in: fixture)
            let reads = Reads()
            let loader = Self.loader(fixture, reads: reads)
            #expect(Self.isReadable(loader.load("copy", retrying: true)))
            #expect(Self.isReadable(loader.load("copy")))
            #expect(reads.ids == ["copy", "copy"])
            #expect(try fixture.names(in: fixture.root) == ["copy"])
        }
    }

    @Test func load_keepsTheOtherCopiesReadable_whenOneIsMarked() async throws {
        try await RecoveredCopyFixture.with { fixture in
            for name in ["a", "b"] { try fixture.addPlaceholder(name) }
            try Self.leaveMarker(["a"], in: fixture)
            let reads = Reads()
            let loader = Self.loader(fixture, reads: reads)
            #expect(Self.isReadable(loader.load("b")))
            #expect(!Self.isReadable(loader.load("a")))
            #expect(reads.ids == ["b"])
        }
    }

    @Test func load_marksTheCopy_beforeTheReaderRuns() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            let onDisk = OSAllocatedUnfairLock<Data?>(initialState: nil)
            let url = Self.markerURL(fixture)
            let loader = RecoveredCopyLoader(marker: RecoveredReadMarker(root: fixture.root)) { _ in
                onDisk.withLock { $0 = FileManager.default.contents(atPath: url.path) }
                return Self.records
            }
            _ = loader.load("copy")
            let data = try #require(onDisk.withLock { $0 })
            #expect(try JSONDecoder().decode([String].self, from: data) == ["copy"])
        }
    }

    @Test(arguments: [false, true])
    func load_clearsTheMarker_afterSuccess_andAfterAThrownError(throwing: Bool) async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            let reads = Reads()
            let marker = RecoveredReadMarker(root: fixture.root)
            let loader = RecoveredCopyLoader(marker: marker) { id in
                reads.add(id)
                #expect(marker.interruptedReads() == ["copy"])
                if throwing { throw ReadFailure() }
                return Self.records
            }
            #expect(Self.isReadable(loader.load("copy")) != throwing)
            #expect(marker.interruptedReads().isEmpty)
            _ = loader.load("copy")
            #expect(reads.ids.count == 2)
        }
    }

    /// Without the marker a crash in the read would repeat at every launch.
    @Test func load_returnsUnreadable_withoutReading_whenTheMarkerCannotBeWritten() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            try StoreFailureFixture.setReadOnly(fixture.root)
            let reads = Reads()
            #expect(!Self.isReadable(Self.loader(fixture, reads: reads).load("copy")))
            #expect(reads.ids.isEmpty)
        }
    }

    /// The real reader behind the loader: a good copy, and one that is no store.
    @Test func load_readsRealCopies() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addCopy("good", seed: .v4)
            try fixture.addPlaceholder("bad")
            let catalog = fixture.catalog
            let scratchRoot = fixture.scratchRoot
            let loader = RecoveredCopyLoader(marker: RecoveredReadMarker(root: fixture.root)) { id in
                try RecoveredCopyReader.read(storeURL: catalog.storeURL(for: id), scratchRoot: scratchRoot, available: nil)
            }
            guard case .readable(let records) = loader.load("good") else {
                Issue.record("The good copy was not readable")
                return
            }
            #expect(records.events.count == 2)
            #expect(!Self.isReadable(loader.load("bad")))
            #expect(!Self.isReadable(loader.load("missing")))
            #expect(try fixture.names(in: fixture.root) == ["bad", "good"])
        }
    }

    // MARK: - Marker

    @Test func marker_dropsIdsOfMissingFolders() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            try Self.leaveMarker(["copy", "gone"], in: fixture)
            #expect(RecoveredReadMarker(root: fixture.root).interruptedReads() == ["copy"])
        }
    }

    @Test func marker_readsGarbageAsNoInterruptedRead() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            try Data("{ nope".utf8).write(to: Self.markerURL(fixture))
            let marker = RecoveredReadMarker(root: fixture.root)
            #expect(marker.interruptedReads().isEmpty)
            try marker.begin("copy")
            #expect(marker.interruptedReads() == ["copy"])
        }
    }

    /// A leftover file would make `StoreOpenCoordinator` count the root as holding copies.
    @Test func marker_removesItsFile_whenNoReadIsOpen() async throws {
        try await RecoveredCopyFixture.with { fixture in
            for name in ["a", "b"] { try fixture.addPlaceholder(name) }
            let marker = RecoveredReadMarker(root: fixture.root)
            try marker.begin("a")
            try marker.begin("b")
            marker.end("a")
            #expect(marker.interruptedReads() == ["b"])
            marker.end("b")
            #expect(try fixture.names(in: fixture.root) == ["a", "b"])
        }
    }

    /// A false positive the user clears with Try Again; never a lost copy.
    @Test func marker_keepsTheEntry_whenTheFileCannotBeChanged() async throws {
        try await RecoveredCopyFixture.with { fixture in
            try fixture.addPlaceholder("copy")
            let marker = RecoveredReadMarker(root: fixture.root)
            try marker.begin("copy")
            try StoreFailureFixture.setReadOnly(fixture.root)
            marker.end("copy")
            #expect(marker.interruptedReads() == ["copy"])
        }
    }

    @Test func marker_keepsEveryEntry_whenChangedFromSeveralTasks() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let names = (0..<40).map { "copy-\($0)" }
            for name in names { try fixture.addPlaceholder(name) }
            let marker = RecoveredReadMarker(root: fixture.root)
            try await withThrowingTaskGroup(of: Void.self) { group in
                for name in names { group.addTask { try marker.begin(name) } }
                try await group.waitForAll()
            }
            #expect(marker.interruptedReads() == Set(names))
            await withTaskGroup(of: Void.self) { group in
                for name in names.prefix(20) { group.addTask { marker.end(name) } }
            }
            #expect(marker.interruptedReads() == Set(names.suffix(20)))
        }
    }

    // MARK: - Sweep

    @Test func sweep_removesScratchAndExportFolders_andNothingElse() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let root = fixture.scratchRoot
            let kept = ["RecoveredStoreScratch", "schema-digest-1a2b3c4d", "MyRecoveredStoreScratch-1", "photos"]
            for name in kept + ["RecoveredStoreScratch-1a2b3c4d", "StoreCopyExport-1a2b3c4d", "photos/StoreCopyExport-1"] {
                try FileManager.default.createDirectory(at: root.appendingPathComponent(name), withIntermediateDirectories: true)
            }
            try Data("x".utf8).write(to: root.appendingPathComponent("RecoveredStoreScratch-1a2b3c4d/default.store"))

            #expect(RecoveredScratch.sweep(tempRoot: root))

            #expect(try fixture.names(in: root) == kept.sorted())
            #expect(try fixture.names(in: root.appendingPathComponent("photos")) == ["StoreCopyExport-1"])
        }
    }

    @Test func sweep_goesOn_whenOneFolderCannotBeRemoved() async throws {
        try await RecoveredCopyFixture.with { fixture in
            let root = fixture.scratchRoot
            for name in ["RecoveredStoreScratch-1", "RecoveredStoreScratch-2", "StoreCopyExport-3"] {
                try FileManager.default.createDirectory(at: root.appendingPathComponent(name), withIntermediateDirectories: true)
            }
            var ops = StoreFileOps.live
            ops.remove = { url in
                if url.lastPathComponent.hasSuffix("-1") { throw CocoaError(.fileWriteNoPermission) }
                try StoreFileOps.live.remove(url)
            }
            #expect(!RecoveredScratch.sweep(tempRoot: root, ops: ops), "The caller learns that something may remain")
            #expect(try fixture.names(in: root) == ["RecoveredStoreScratch-1"])

            ops.listDirectory = { _ in throw CocoaError(.fileReadNoPermission) }
            #expect(!RecoveredScratch.sweep(tempRoot: root, ops: ops), "The caller learns that something may remain")
            #expect(try fixture.names(in: root) == ["RecoveredStoreScratch-1"])
        }
    }
}
