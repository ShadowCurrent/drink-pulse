import Foundation
import Testing
@testable import drinkpulse

/// Whatever stays has to show in the answer, and one failure does not stop the rest.
extension OldStoreRemovalTests {

    private static func failing(toRemove name: String) -> StoreFileOps {
        var ops = StoreFileOps.live
        ops.remove = { url in
            if url.lastPathComponent == name { throw Injected() }
            try StoreFileOps.live.remove(url)
        }
        return ops
    }

    /// The next launch finishes it, and does not take the rest for a store that somebody changed.
    @Test(arguments: oldNames)
    func test_oldFileThatStays_isReported(name: String) async throws {
        try await LaunchFixture.with { fixture in
            try Progress.confirmed.prepare(fixture)
            try fixture.write("half", to: fixture.incoming.appending(path: "default.store"))
            #expect(!fixture.removal(live: fixture.location.storeURL, ops: Self.failing(toRemove: name)).run())
            #expect(try fixture.oldFiles().keys.sorted() == [name])
            #expect(!fixture.exists(fixture.incoming))
            #expect(fixture.receipt?.oldStoreRemovedAt == nil)

            fixture.followUp()
            #expect(try fixture.oldFiles().isEmpty)
            #expect(!fixture.exists(fixture.recoveryRoot))
            #expect(fixture.receipt?.oldStoreRemovedAt != nil)
        }
    }

    @Test(arguments: [true, false])
    func test_leftoverThatStays_isReported(isLiveInGroup: Bool) async throws {
        try await LaunchFixture.with { fixture in
            try Progress.confirmed.prepare(fixture)
            try fixture.write("half", to: fixture.incoming.appending(path: "default.store-wal"))
            let live = isLiveInGroup ? fixture.location.storeURL : fixture.location.oldStoreURL
            let ops = Self.failing(toRemove: fixture.incoming.lastPathComponent)
            #expect(!fixture.removal(live: live, ops: ops).run())
            #expect(try fixture.oldFiles().isEmpty == isLiveInGroup)
        }
    }

    /// Nobody can tell then what is left.
    @Test(arguments: ["App", "Group"])
    func test_folderThatCannotBeListed_isReported(name: String) async throws {
        try await LaunchFixture.with { fixture in
            try Progress.confirmed.prepare(fixture)
            var ops = StoreFileOps.live
            ops.listDirectory = { url in
                if url.lastPathComponent == name { throw Injected() }
                return try StoreFileOps.live.listDirectory(url)
            }
            #expect(!fixture.removal(live: fixture.location.storeURL, ops: ops).run())
            #expect(try fixture.oldFiles().isEmpty, "each step runs all the same")
        }
    }

    /// iOS makes this folder only when an app asks for it.
    @Test func test_missingAppFolder_isNoFailure() async throws {
        try await LaunchFixture.with { fixture in
            try fixture.write("store", to: fixture.location.storeURL)
            try FileManager.default.removeItem(at: fixture.app)
            #expect(fixture.removal(live: fixture.location.storeURL).run())
        }
    }

    // MARK: - The receipt

    @Test func test_receiptNotWritten_removesTheFilesAllTheSame() async throws {
        try await LaunchFixture.with { fixture in
            try Progress.confirmed.prepare(fixture)
            let receipt = fixture.receipt
            fixture.write = { _, _ in throw Injected() }
            #expect(fixture.removal(live: fixture.location.storeURL).run())
            #expect(try fixture.oldFiles().isEmpty)
            #expect(fixture.receipt == receipt)
        }
    }

    @Test func test_receiptNotReadable_staysAsItIs_andTheFilesGo() async throws {
        try await LaunchFixture.with { fixture in
            try Progress.confirmed.prepare(fixture)
            try fixture.write("damaged", to: fixture.location.receiptURL)
            #expect(fixture.removal(live: fixture.location.storeURL).run())
            #expect(try fixture.oldFiles().isEmpty)
            #expect(try Data(contentsOf: fixture.location.receiptURL) == Data("damaged".utf8))
        }
    }

    /// After a loss of power the files could be back, and the receipt must not deny them.
    @Test func test_removalNotOnDisk_isNotInTheReceipt() async throws {
        try await LaunchFixture.with { fixture in
            try Progress.confirmed.prepare(fixture)
            fixture.flush = { _ in throw Injected() }
            #expect(fixture.removal(live: fixture.location.storeURL).run())
            #expect(try fixture.oldFiles().isEmpty)
            #expect(fixture.receipt?.oldStoreRemovedAt == nil)
            #expect(fixture.receipt?.removalStartedAt != nil)
        }
    }
}
