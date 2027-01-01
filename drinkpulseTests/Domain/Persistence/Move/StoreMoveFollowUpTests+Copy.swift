import Foundation
import Testing
@testable import drinkpulse

/// An old store that somebody wrote to after the move. It is never deleted.
extension StoreMoveFollowUpTests {

    private static func changeOldStore(_ fixture: LaunchFixture) throws -> [String: Data] {
        try append("x", to: fixture.app.appending(path: "default.store-wal"))
        return try fixture.oldFiles()
    }

    /// Whether it is confirmed does not matter, and it does not wait three days.
    @Test(arguments: [true, false])
    func test_changedStore_becomesACopy(isConfirmed: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            fixture.followUp()
            if !isConfirmed { try fixture.changeReceipt { $0.comparison = .different; $0.confirmedAt = nil } }
            let changed = try Self.changeOldStore(fixture)
            fixture.setTime(60)
            fixture.followUp()

            #expect(try Self.copyOfStore(fixture) == changed.filter { !$0.key.hasSuffix(".json") })
            #expect(try fixture.oldFiles().isEmpty, "the state file too")
            #expect(fixture.receipt?.oldStoreRemovedAt == fixture.now())
            #expect(fixture.receipt?.copyFolderName == nil)

            let entry = try #require(RecoveredCopyCatalog(root: fixture.recoveryRoot).entries().first)
            #expect(entry.setAsideAt == fixture.now(), "the name of the folder carries the date")
            #expect(entry.handledAt == nil)

            let after = try fixture.snapshot()
            fixture.setTime(LaunchFixture.threeDays * 100)
            for _ in 1...3 { fixture.followUp() }
            #expect(try fixture.snapshot() == after)
        }
    }

    /// An older build ran again after the removal.
    @Test func test_storeThatAppears_becomesACopy() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeDue()
            fixture.followUp()
            #expect(try fixture.oldFiles().isEmpty)
            for (name, data) in try StoreImage.withAllDrinksInTheWAL().files {
                try data.write(to: fixture.app.appending(path: name))
            }
            fixture.setTime(LaunchFixture.threeDays * 100)
            fixture.followUp()
            #expect(try Self.copyOfStore(fixture).count == 3)
            #expect(try fixture.oldFiles().isEmpty)
        }
    }

    @Test func test_storeBesideANewInstallation_becomesACopy() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("store", to: fixture.location.storeURL)
            fixture.followUp()
            try fixture.write("older build", to: fixture.oldStoreURL)
            fixture.followUp()
            #expect(try Self.copyOfStore(fixture) == ["default.store": Data("older build".utf8)])
        }
    }

    @Test(arguments: [true, false])
    func test_storeWithoutItsMainFile_isLeftAlone(wasRemoved: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeDue()
            if wasRemoved { try fixture.changeReceipt { $0.oldStoreRemovedAt = LaunchFixture.movedAt } }
            try FileManager.default.removeItem(at: fixture.oldStoreURL)
            let before = try fixture.oldFiles()
            #expect(before.count == 3)
            for _ in 1...3 { fixture.followUp() }
            #expect(try fixture.oldFiles() == before)
            #expect(!fixture.exists(fixture.recoveryRoot))
        }
    }

    // MARK: - Failures

    @Test func test_failedMove_keepsTheStore_andIsTriedAgain() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            fixture.followUp()
            let changed = try Self.changeOldStore(fixture)
            var ops = StoreFileOps.live
            ops.move = { source, target in
                if source.lastPathComponent == "default.store-wal" { throw Injected() }
                try StoreFileOps.live.move(source, target)
            }
            for _ in 1...2 {
                fixture.followUp(ops: ops)
                #expect(try fixture.oldFiles() == changed)
                #expect(try fixture.names(in: fixture.recoveryRoot).isEmpty)
            }
            fixture.followUp()
            #expect(try Self.copyOfStore(fixture) == changed.filter { !$0.key.hasSuffix(".json") })
            #expect(try fixture.oldFiles().isEmpty)
        }
    }

    @Test func test_storeStays_whenTheIntentIsNotOnDisk() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            fixture.followUp()
            let changed = try Self.changeOldStore(fixture)
            fixture.flush = { _ in throw Injected() }
            for _ in 1...2 { fixture.followUp() }
            #expect(try fixture.oldFiles() == changed)
            #expect(!fixture.exists(fixture.recoveryRoot))
        }
    }

    // MARK: - Stopped half-way

    /// Without the rest of its `-wal` the copy would miss drinks.
    @Test func test_copyThatStopped_getsItsOtherFiles() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            fixture.followUp()
            let changed = try Self.changeOldStore(fixture)
            try Self.stopAfterTheMainFile(fixture)
            #expect(try fixture.oldFiles().count == 3)
            fixture.followUp()
            #expect(try Self.copyOfStore(fixture) == changed.filter { !$0.key.hasSuffix(".json") })
            #expect(try fixture.oldFiles().isEmpty)
        }
    }

    /// An older build started again in between and made a new store, which goes into a copy of its own. The
    /// first copy keeps only the main file: the rest was still at the old place, where the older build replaced
    /// it with its own files. The drinks that were only in that `-wal` are lost, and no later launch can help.
    @Test func test_copyThatStopped_isNotMixedWithANewStore() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            fixture.followUp()
            let changed = try Self.changeOldStore(fixture)
            try Self.stopAfterTheMainFile(fixture)
            // What the older build does with the files that belong to no main file.
            for name in try fixture.oldFiles().keys { try FileManager.default.removeItem(at: fixture.app.appending(path: name)) }
            try fixture.write("older build", to: fixture.oldStoreURL)
            fixture.setTime(60)
            fixture.followUp()
            #expect(try fixture.oldFiles().isEmpty)
            let copies = try fixture.names(in: fixture.recoveryRoot).map {
                try MoveFixture.files(in: fixture.recoveryRoot.appending(path: $0))
            }
            let first = ["default.store": try #require(changed["default.store"])]
            #expect(Set(copies) == [["default.store": Data("older build".utf8)], first])
        }
    }

    /// The user deleted the copy before the receipt said that it is complete.
    @Test func test_copyThatIsGone_isNotAskedForAgain() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.makeMovedStore()
            fixture.followUp()
            try fixture.changeReceipt { $0.copyFolderName = "gone" }
            for name in try fixture.oldFiles().keys { try FileManager.default.removeItem(at: fixture.app.appending(path: name)) }
            fixture.followUp()
            #expect(fixture.receipt?.copyFolderName == nil)
            #expect(fixture.receipt?.oldStoreRemovedAt != nil)
            #expect(!fixture.exists(fixture.recoveryRoot))
        }
    }

    private static func stopAfterTheMainFile(_ fixture: LaunchFixture) throws {
        let plan = MoveRecorder()
        // Only the first move works, as if the process ended there. Later ones fail, the way back included.
        var ops = plan.ops
        ops.move = { source, target in
            if plan.operations.contains(where: { $0.kind == .move }) { throw Injected() }
            try plan.ops.move(source, target)
        }
        fixture.followUp(ops: ops)
    }
}
