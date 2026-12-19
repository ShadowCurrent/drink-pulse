import Testing
import Foundation
import SwiftData
import SwiftUI
@testable import drinkpulse

/// Screen events of the startup error screen, split from `ContainerLoaderTests` (300-line limit).
extension ContainerLoaderTests {

    // MARK: - Screen events

    @Test func mailHandoffRefused_setsMailUnavailable() async {
        let loader = makeLoader(ScriptedOpen([.unknown]))
        await loader.loadIfNeeded()
        loader.handle(.mailHandoff(accepted: false))
        #expect(loader.screenState.mailUnavailable)
    }

    @Test func copyAddress_writesSupportAddressToPasteboard() async {
        let loader = makeLoader(ScriptedOpen([.unknown]))
        await loader.loadIfNeeded()
        loader.handle(.copyAddress)
        #expect(pasteboard.copies == ["help@example.invalid"])
    }

    @Test func exportFinished_removesTheExportFolder() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("LoaderExport-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = dir.appendingPathComponent("default.store")
        try Data([1, 2, 3]).write(to: store)
        let error = Self.error(.corrupt(.badHeader), storeURL: store)
        let loader = makeLoader(ScriptedOpen([.unknown]))
        let model = loader.screenModel(for: error)
        let item = try #require(model.exportItems.first)
        _ = try item.makeCopy()
        #expect(FileManager.default.fileExists(atPath: item.exportFolder.path))
        loader.handle(.exportFinished)
        #expect(!FileManager.default.fileExists(atPath: item.exportFolder.path))
    }

    /// Review WR-01: a failed "Save a copy" must not look like a success.
    @Test func exportFailed_showsAndAnnouncesTheFailure() async {
        let loader = makeLoader(ScriptedOpen([.unknown]))
        await loader.loadIfNeeded()
        loader.handle(.exportFailed)
        #expect(loader.screenState.exportFailed)
        #expect(announcements.texts == [StartupErrorScreenModel.exportFailedText])
    }

    @Test func exportFinished_afterAFailure_clearsTheMessage() async {
        let loader = makeLoader(ScriptedOpen([.unknown]))
        await loader.loadIfNeeded()
        loader.handle(.exportFailed)
        loader.handle(.exportFinished)
        #expect(!loader.screenState.exportFailed)
    }

    @Test func screenModel_isCachedPerError_forExportItems() async throws {
        let store = FileManager.default.temporaryDirectory.appendingPathComponent("cache-\(UUID().uuidString).store")
        try Data([1]).write(to: store)
        defer { try? FileManager.default.removeItem(at: store) }
        let error = Self.error(.corrupt(.badHeader), storeURL: store)
        let loader = makeLoader(ScriptedOpen([.unknown]))
        let first = loader.screenModel(for: error)
        #expect(!first.exportItems.isEmpty)
        #expect(first == loader.screenModel(for: error))
    }

    @Test func screenModel_nonCorrupt_hasNoExportItems() {
        let loader = makeLoader(ScriptedOpen([.unknown]))
        let error = Self.error(.unknown, storeURL: URL(fileURLWithPath: "/tmp/x.store"))
        #expect(loader.screenModel(for: error).exportItems.isEmpty)
    }
}
