import Foundation
import Testing
@testable import drinkpulse

/// Plan 14-02 Task 2: "Save a copy to Files" hands the exporter temporary copies only (D-09).
@MainActor
struct StoreCopyExportTests {

    private static func withStore(sidecars: [String], _ body: (URL, URL) throws -> Void) throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let storeURL = directory.appendingPathComponent("Live.sqlite")
            try Data("main bytes".utf8).write(to: storeURL)
            for suffix in sidecars { try Data("bytes \(suffix)".utf8).write(to: URL(fileURLWithPath: storeURL.path + suffix)) }
            let tempRoot = directory.appendingPathComponent("tmp", isDirectory: true)
            try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
            try body(storeURL, tempRoot)
        }
    }

    @Test func items_listOnlyPresentFiles() throws {
        try Self.withStore(sidecars: ["-wal"]) { storeURL, tempRoot in
            let items = StoreCopyExport.items(for: storeURL, tempRoot: tempRoot)
            #expect(items.map(\.sourceURL.lastPathComponent) == ["Live.sqlite", "Live.sqlite-wal"])
        }
    }

    @Test func makeCopy_returnsUrlInsideExportFolder_withSourceBytes() throws {
        try Self.withStore(sidecars: ["-wal", "-shm"]) { storeURL, tempRoot in
            let items = StoreCopyExport.items(for: storeURL, tempRoot: tempRoot)
            for item in items {
                let copy = try item.makeCopy()
                #expect(copy != item.sourceURL)
                #expect(copy.deletingLastPathComponent().standardizedFileURL == item.exportFolder.standardizedFileURL)
                #expect(try Data(contentsOf: copy) == Data(contentsOf: item.sourceURL))
            }
        }
    }

    @Test func items_shareOneExportFolderInsideTempRoot() throws {
        try Self.withStore(sidecars: ["-wal", "-shm"]) { storeURL, tempRoot in
            let folders = Set(StoreCopyExport.items(for: storeURL, tempRoot: tempRoot).map(\.exportFolder))
            #expect(folders.count == 1)
            #expect(folders.first?.deletingLastPathComponent().standardizedFileURL == tempRoot.standardizedFileURL)
            #expect(folders.first?.lastPathComponent.hasPrefix("StoreCopyExport-") == true)
        }
    }

    @Test func cleanUp_removesExportFolder_andKeepsLiveFiles() throws {
        try Self.withStore(sidecars: ["-wal"]) { storeURL, tempRoot in
            let items = StoreCopyExport.items(for: storeURL, tempRoot: tempRoot)
            for item in items { _ = try item.makeCopy() }
            StoreCopyExport.cleanUp(items)
            #expect(!FileManager.default.fileExists(atPath: try #require(items.first).exportFolder.path))
            #expect(FileManager.default.fileExists(atPath: storeURL.path))
        }
    }

}
