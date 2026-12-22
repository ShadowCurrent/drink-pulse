import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Plan 15-03 Task 3: export, dismiss, delete and the actions of a copy that cannot be read.
extension RecoveredDataModelTests {

    struct ExportFailure: Error {}

    private static let savedURL = URL(fileURLWithPath: "/saved")

    /// One started model with an unreadable copy of `files` files, its screen just opened.
    private static func openedUnreadable(files: Int = 2, _ body: (Harness) async throws -> Void) async throws {
        try await Harness.with([Harness.newest: nil]) { harness in
            let store = try harness.fixture.catalog.storeURL(for: Harness.newest)
            for suffix in StoreFileSet.suffixes.prefix(files) where !suffix.isEmpty {
                try Data("placeholder".utf8).write(to: URL(fileURLWithPath: store.path + suffix))
            }
            await harness.model.start()
            harness.model.screenAppeared(Harness.newest, isNew: true, in: harness.context)
            try await body(harness)
        }
    }

    // MARK: - Export of a readable copy

    @Test func export_success_marksHandled_again() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            for _ in 0..<2 {
                harness.now += 86_400
                let export = try #require(harness.model.prepareExport(Harness.newest))
                #expect(export.events.count == 2)
                #expect(harness.copy?.activity == .exporting)
                #expect(harness.manifest().handledAt != harness.now, "Nothing is saved yet")
                harness.model.exportEnded(Harness.newest, leftOut: 0, result: .success(Self.savedURL))
                #expect(harness.manifest().handledAt == harness.now)
                #expect(harness.copy?.status == RecoveredStatus(kind: .success, text: "Backup saved."))
                #expect(harness.copy?.activity == nil)
            }
            #expect(harness.model.handled.count == 1)
            #expect(harness.copy?.preview?.deletedAfter == harness.copy?.entry.deletedAfter)
            #expect(harness.spoken == ["Backup saved.", "Backup saved."])
        }
    }

    @Test func export_saysHowManyDrinksWereLeftOut() async throws {
        let records = MergePlanTests.records([MergePlanTests.drink(1), MergePlanTests.drink(2, volume: .infinity)])
        try await Harness.opened(records) { harness in
            let export = try #require(harness.model.prepareExport(Harness.newest))
            harness.model.exportEnded(Harness.newest, leftOut: export.leftOutCount, result: .success(Self.savedURL))
            #expect(harness.copy?.status?.text == "Backup saved. Left out: 1 (volume or strength is not a valid number)")
        }
    }

    /// Nil is a cancelled exporter. The system may also report it as an error.
    enum EndedExport: CaseIterable, Sendable {
        case cancelled, cancelledAsError, failed

        var result: Result<URL, any Error>? {
            switch self {
            case .cancelled: nil
            case .cancelledAsError: .failure(CocoaError(.userCancelled))
            case .failed: .failure(ExportFailure())
            }
        }
    }

    @Test(arguments: EndedExport.allCases)
    func export_failure_andCancel_changeNothing(_ end: EndedExport) async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            _ = harness.model.prepareExport(Harness.newest)
            harness.model.exportEnded(Harness.newest, leftOut: 0, result: end.result)
            #expect(harness.manifest().handledAt == nil)
            #expect(harness.model.unhandled.count == 1)
            #expect(harness.copy?.preview != nil)
            #expect(harness.copy?.activity == nil)
            let failure = RecoveredStatus(kind: .failure, text: "Couldn't create the backup file. Please try again.")
            #expect(harness.copy?.status == (end == .failed ? failure : nil))
        }
    }

    /// The summary stays, and the status says what the export did.
    @Test func export_fromTheSummary_keepsTheSummary() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            await harness.model.restore(Harness.newest, in: harness.context)?.value
            _ = harness.model.prepareExport(Harness.newest)
            harness.model.exportEnded(Harness.newest, leftOut: 0, result: .success(Self.savedURL))
            #expect(harness.copy?.result?.added == 2)
            #expect(harness.copy?.status?.kind == .success)
        }
    }

    /// An exporter that closed together with its screen reports nothing.
    @Test func export_thatNeverEnded_doesNotBlockTheNextScreen() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            _ = harness.model.prepareExport(Harness.newest)
            harness.model.screenDisappeared(Harness.newest)
            harness.model.screenAppeared(Harness.newest, isNew: true, in: harness.context)
            #expect(harness.copy?.activity == nil)
        }
    }

    // MARK: - Files of an unreadable copy

    @Test func saveFiles_isHandled_onlyWhenEveryFileWasSaved() async throws {
        try await Self.openedUnreadable { harness in
            for saved in 0...2 {
                let items = try #require(harness.model.prepareFileCopy(Harness.newest))
                #expect(items.count == 2)
                let urls = Array(repeating: Self.savedURL, count: saved)
                harness.model.fileCopyEnded(Harness.newest, items: items, result: .success(urls))
                #expect((harness.manifest().handledAt != nil) == (saved == 2))
                #expect(harness.copy?.status == (saved == 2
                    ? RecoveredStatus(kind: .success, text: "Copy saved.")
                    : RecoveredStatus(
                        kind: .failure, text: "The copy wasn't saved. The files are unchanged. Please try again."
                    )))
            }
        }
    }

    @Test(arguments: [0, 1, 2, 3])
    func saveFiles_removesTheTemporaryCopies(end: Int) async throws {
        let results: [Result<[URL], any Error>?] = [
            .success([Self.savedURL, Self.savedURL]), .failure(ExportFailure()), nil,
            .failure(CocoaError(.userCancelled)),
        ]
        try await Self.openedUnreadable { harness in
            let items = try #require(harness.model.prepareFileCopy(Harness.newest))
            #expect(try harness.fixture.names(in: harness.fixture.scratchRoot).count == 1)
            harness.model.fileCopyEnded(Harness.newest, items: items, result: results[end])
            #expect(try harness.fixture.names(in: harness.fixture.scratchRoot).isEmpty)
            #expect(harness.copy?.activity == nil)
            #expect((harness.manifest().handledAt != nil) == (end == 0))
            #expect((harness.copy?.status == nil) == (end >= 2), "A cancelled export says nothing")
        }
    }

    @Test func saveFiles_showsFailure_whenPreparingFails() async throws {
        try await Self.openedUnreadable { harness in
            let store = try harness.fixture.catalog.storeURL(for: Harness.newest)
            try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: store.path)
            #expect(harness.model.prepareFileCopy(Harness.newest) == nil)
            #expect(harness.copy?.status?.kind == .failure)
            #expect(harness.copy?.activity == nil)
            #expect(harness.manifest().handledAt == nil)
            #expect(try harness.fixture.names(in: harness.fixture.scratchRoot).isEmpty)
        }
    }

    // MARK: - Dismiss and delete

    @Test func dismiss_marksHandled() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            #expect(harness.model.dismiss(Harness.newest))
            #expect(harness.manifest().handledAt == harness.now)
            #expect(harness.model.handled.count == 1)
            #expect(harness.savedDrinkCount == 0)
            #expect(harness.spoken == ["Recovered data dismissed. It stays in Settings until it is deleted."])
        }
    }

    @Test func dismiss_failure_keepsTheScreen_andShowsTheText() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            try harness.lockCopy()
            #expect(!harness.model.dismiss(Harness.newest))
            #expect(harness.model.unhandled.count == 1)
            let text = "Couldn't dismiss this copy. Please try again."
            #expect(harness.copy?.status == RecoveredStatus(kind: .failure, text: text))
            #expect(harness.spoken == [text])
        }
    }

    @Test func delete_removesTheFolder_andTheRow() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            #expect(harness.model.delete(Harness.newest))
            #expect(!FileManager.default.fileExists(atPath: harness.fixture.folder(Harness.newest).path))
            #expect(harness.model.unhandled.isEmpty)
            #expect(harness.model.handled.isEmpty)
            #expect(harness.spoken == ["Recovered data deleted."])
            #expect(harness.copy != nil, "The screen that is closing still has its content")
            #expect(harness.model.screenAppeared(Harness.newest, isNew: false, in: harness.context) == false)
            harness.model.screenDisappeared(Harness.newest)
            #expect(harness.copy == nil)
        }
    }

    @Test func delete_failure_keepsTheCopy_andShowsTheText() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            try harness.lockCopy()
            #expect(!harness.model.delete(Harness.newest))
            #expect(harness.model.unhandled.count == 1)
            #expect(harness.fixture.catalog.entries().count == 1)
            let text = "Couldn't delete this copy. Please try again."
            #expect(harness.copy?.status == RecoveredStatus(kind: .failure, text: text))
            #expect(harness.spoken == [text])
        }
    }

    @Test func delete_isDisabled_whileRestoring_orExporting() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            let restore = harness.model.restore(Harness.newest, in: harness.context)
            #expect(!harness.model.delete(Harness.newest))
            #expect(!harness.model.dismiss(Harness.newest))
            #expect(harness.model.prepareExport(Harness.newest) == nil)
            await restore?.value

            _ = harness.model.prepareExport(Harness.newest)
            #expect(!harness.model.delete(Harness.newest))
            #expect(harness.model.restore(Harness.newest, in: harness.context) == nil)
            #expect(harness.fixture.catalog.entries().count == 1)
            harness.model.exportEnded(Harness.newest, leftOut: 0, result: nil)
            #expect(harness.model.delete(Harness.newest))
        }
    }

    // MARK: - Try again

    @Test func retry_readsAgain_andCanBecomeReadable() async throws {
        try await Self.openedUnreadable { harness in
            await harness.model.retry(Harness.newest)
            #expect(harness.copy?.records == nil)
            #expect(harness.copy?.activity == nil)

            harness.setContent(Self.twoDrinks, of: Harness.newest)
            await harness.model.retry(Harness.newest)
            #expect(harness.reads.count == 6)
            #expect(harness.copy?.needsPreview == true)
            harness.model.refreshPreview(Harness.newest, in: harness.context)
            #expect(harness.copy?.preview?.new == 2)
        }
    }

    /// The marker of a read that ended the process blocks every read but this one.
    @Test func retry_readsACopy_whoseLastReadDidNotFinish() async throws {
        try await Harness.with([Harness.newest: Self.twoDrinks]) { harness in
            try RecoveredReadMarker(root: harness.fixture.root).begin(Harness.newest)
            await harness.model.start()
            #expect(harness.copy?.records == nil)
            await harness.model.retry(Harness.newest)
            #expect(harness.copy?.records?.events.count == 2)
        }
    }
}
