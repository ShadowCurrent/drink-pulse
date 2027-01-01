import Foundation
import Testing
@testable import drinkpulse

/// The removal of a confirmed old store.
extension StoreMoveFollowUpTests {

    @Test func test_dueStore_isRemovedWithEverythingBesideIt() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeDue()
            let new = try MoveFixture.files(in: fixture.location.storeFolder)
            #expect(try fixture.oldFiles().count == 4)
            fixture.followUp()
            #expect(try fixture.oldFiles().isEmpty)
            #expect(!fixture.exists(fixture.recoveryRoot))
            #expect(try MoveFixture.files(in: fixture.location.storeFolder)["default.store"] == new["default.store"])
            let receipt = try #require(fixture.receipt)
            #expect(receipt.oldStoreRemovedAt == fixture.now())
            #expect(receipt.removalStartedAt == nil)
            #expect(receipt.launchesSinceConfirmed == 2)

            let after = try fixture.snapshot()
            fixture.setTime(LaunchFixture.threeDays * 10)
            fixture.followUp()
            #expect(try fixture.snapshot() == after, "nothing is left to do or to count")
        }
    }

    @Test func test_store_stays_untilBothConditionsAreMet() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            fixture.followUp()
            fixture.setTime(LaunchFixture.threeDays * 10)
            fixture.followUp()
            #expect(try fixture.oldFiles().count == 4, "one launch")
            fixture.setTime(LaunchFixture.threeDays - 1)
            fixture.followUp()
            #expect(try fixture.oldFiles().count == 4, "one second too early")
            fixture.setTime(-LaunchFixture.threeDays * 10)
            fixture.followUp()
            #expect(try fixture.oldFiles().count == 4, "a clock set back")
            fixture.setTime(LaunchFixture.threeDays)
            fixture.followUp()
            #expect(try fixture.oldFiles().isEmpty)
        }
    }

    /// The intent is on disk before the first deletion, and the deletions before the end of it. The main file
    /// goes last: while it is there, an older build still finds a store.
    @Test func test_removal_isInTheRightOrder() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeDue()
            let recorder = MoveRecorder()
            fixture.write = recorder.write
            fixture.flush = recorder.sync
            fixture.followUp(ops: recorder.ops)
            #expect(recorder.operations.map(\.description) == [
                "write store-move.json", // the launch
                "write store-move.json", "sync store-move.json", "sync App", // the intent
                "remove default.store-wal", "remove default.store-shm", "remove default.store.state.json",
                "remove default.store",
                "sync App", "write store-move.json"
            ])
        }
    }

    @Test(arguments: ["write", "flush"])
    func test_nothingIsDeleted_whenTheIntentIsNotOnDisk(failing: String) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeDue()
            let before = try fixture.oldFiles()
            var writes = 0
            if failing == "write" {
                fixture.write = { data, url in
                    writes += 1
                    if writes > 1 { throw Injected() }
                    try data.write(to: url, options: .atomic)
                }
            } else {
                fixture.flush = { _ in throw Injected() }
            }
            for _ in 1...2 {
                writes = 0
                fixture.followUp()
                #expect(try fixture.oldFiles() == before)
            }
            fixture.write = { try $0.write(to: $1, options: .atomic) }
            fixture.flush = { _ in }
            fixture.followUp()
            #expect(try fixture.oldFiles().isEmpty)
        }
    }

    /// The launch is not counted then, so nothing is decided with a number that is not on disk.
    @Test func test_nothingIsDeleted_whenTheLaunchIsNotSaved() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeDue()
            fixture.write = { _, _ in throw Injected() }
            fixture.followUp()
            #expect(try fixture.oldFiles().count == 4)
            #expect(fixture.receipt?.launchesSinceConfirmed == 1)
        }
    }

    /// The last look is after the intent is on disk.
    @Test(arguments: ["default.store", "default.store-wal"])
    func test_nothingIsDeleted_whenAFileChangesRightBefore(name: String) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeDue()
            let url = fixture.app.appending(path: name)
            fixture.flush = { _ in try Self.append("x", to: url) }
            fixture.followUp()
            #expect(try fixture.oldFiles().count == 4)
            #expect(fixture.receipt?.oldStoreRemovedAt == nil)
            let changed = try fixture.oldFiles()

            fixture.flush = { _ in }
            fixture.followUp()
            #expect(try fixture.oldFiles().isEmpty)
            #expect(try Self.copyOfStore(fixture) == changed.filter { !$0.key.hasSuffix(".json") })
        }
    }

    /// Nobody can tell whether it changed, so nothing happens.
    @Test func test_nothingIsDeleted_whenTheOldFilesCannotBeExamined() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeDue()
            let folder = fixture.root.appending(path: "Locked", directoryHint: .isDirectory)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: folder.path)
            fixture.followUp(oldStoreURL: folder.appending(path: "default.store"))
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
            #expect(try fixture.oldFiles().count == 4)
            #expect(fixture.receipt?.removalStartedAt == nil)
        }
    }

    // MARK: - Stopped half-way

    @Test(arguments: ["default.store-wal", "default.store-shm", "default.store.state.json", "default.store"])
    func test_fileThatStays_isRemovedByTheNextLaunch(name: String) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeDue()
            var ops = StoreFileOps.live
            ops.remove = { url in
                if url.lastPathComponent == name { throw Injected() }
                try StoreFileOps.live.remove(url)
            }
            fixture.followUp(ops: ops)
            #expect(fixture.exists(fixture.oldStoreURL), "the main file goes last")
            #expect(fixture.receipt?.removalStartedAt != nil)
            #expect(fixture.receipt?.oldStoreRemovedAt == nil)

            fixture.followUp()
            #expect(try fixture.oldFiles().isEmpty)
            #expect(fixture.receipt?.oldStoreRemovedAt != nil)
            #expect(!fixture.exists(fixture.recoveryRoot))
        }
    }

    /// An older build ran between the two launches, and wrote to what was left.
    @Test func test_removalThatStopped_keepsAStoreThatSomebodyWroteTo() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeDue()
            var ops = StoreFileOps.live
            ops.remove = { url in
                if url.lastPathComponent == "default.store" { throw Injected() }
                try StoreFileOps.live.remove(url)
            }
            fixture.followUp(ops: ops)
            try Self.append("x", to: fixture.oldStoreURL)
            let changed = try fixture.oldFiles()
            fixture.followUp()
            #expect(try fixture.oldFiles().isEmpty)
            #expect(try Self.copyOfStore(fixture) == changed)
        }
    }

    // MARK: - Helpers

    static func append(_ text: String, to url: URL) throws {
        let handle = try FileHandle(forWritingTo: url)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(text.utf8))
        try handle.close()
    }

    static func copyOfStore(_ fixture: LaunchFixture) throws -> [String: Data] {
        let files = try fixture.copyFiles()
        #expect(files.keys.allSatisfy { $0.hasPrefix("default.store") && !$0.hasSuffix(".json") })
        return files
    }
}
