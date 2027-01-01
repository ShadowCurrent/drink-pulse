import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Failures, scheduling, and what SwiftData has to post for it.
extension WidgetSummaryServiceTests {
    // MARK: - Failures

    @Test func refresh_failedWrite_doesNotReload_andTriesAgain() throws {
        let service = makeService(file: file)
        refresh(service)
        try logDrink()
        try setFolder(0o500)
        refresh(service)
        #expect(todayText == "0.0 g")
        #expect(reloader.reloads == 1)
        try setFolder(0o700)
        refresh(service)
        #expect(todayText == "20.0 g")
        #expect(reloader.reloads == 2)
    }

    /// The backup flag cannot be set on a read-only file, so this write ends without a file. The old
    /// summary is then not "unchanged", although it was the last one that was written.
    @Test func refresh_failedWriteThatLeftNoFile_writesTheOldSummaryAgain() throws {
        let service = makeService(file: file)
        refresh(service)
        try FileManager.default.setAttributes([.posixPermissions: 0o400], ofItemAtPath: file.url.path)
        let event = try logDrink()
        refresh(service)
        #expect(file.read() == .missing)
        #expect(reloader.reloads == 1)
        context.delete(event)
        try context.save()
        refresh(service)
        #expect(todayText == "0.0 g")
        #expect(reloader.reloads == 2)
    }

    /// A store that SQLite cannot read any more.
    @Test func refresh_failedFetch_keepsTheOldFile_andTriesAgain() throws {
        let service = makeService(file: file)
        refresh(service)
        let before = file.read()

        let store = folder.appending(path: "broken.store")
        let broken = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(url: store)
        )
        for suffix in ["", "-wal", "-shm"] {
            let url = URL(filePath: store.path + suffix)
            try Data(repeating: 0x2A, count: 65_536).write(to: url, options: [])
        }
        #expect(throws: (any Error).self) {
            try broken.mainContext.fetch(FetchDescriptor<ConsumptionEvent>())
        }
        refresh(service, in: broken.mainContext)
        #expect(file.read() == before)
        #expect(reloader.reloads == 1)

        try logDrink()
        refresh(service)
        #expect(todayText == "20.0 g")
        #expect(reloader.reloads == 2)
    }

    @Test func refresh_withoutAnAppGroup_doesNothing() async throws {
        let service = makeService(file: nil)
        refresh(service)
        schedule(service)
        onboardingDone = false
        refresh(service)
        schedule(service)
        try await waitForScheduled()
        #expect(reloader.reloads == 0)
    }

    // MARK: - Scheduling

    @Test func scheduleRefresh_threeTimes_writesOnce() async throws {
        let service = makeService(file: file)
        for grams in [5.0, 10, 5] {
            try logDrink(grams: grams)
            schedule(service)
        }
        #expect(file.read() == .missing)
        try await waitForScheduled()
        #expect(todayText == "20.0 g")
        #expect(reloader.reloads == 1)
        #expect(calculations == 1)
    }

    /// Otherwise it would overwrite a newer state with the one of the time of the call.
    @Test func scheduleRefresh_readsEverythingWhenItRuns() async throws {
        let service = makeService(file: file)
        onboardingDone = false
        schedule(service)
        onboardingDone = true
        now = TestZone.date(Self.zone, 2026, 12, 17, 12)
        try logDrink()
        try await waitForScheduled()
        #expect(written?.days.first?.start == TestZone.date(Self.zone, 2026, 12, 17, 0))
        #expect(todayText == "20.0 g")
    }

    @Test func refresh_cancelsAScheduledOne() async throws {
        let service = makeService(file: file)
        schedule(service)
        refresh(service)
        try logDrink() // a scheduled refresh that still ran would write this one
        try await waitForScheduled()
        #expect(todayText == "0.0 g")
        #expect(reloader.reloads == 1)
    }

    // MARK: - SwiftData

    /// Pins the Apple behaviour that the refresh relies on. No `await`, so no autosave comes in between.
    @Test func didSave_isPosted_forASaveAndForADeleteOfTheMainContext() throws {
        var posts = 0
        let observer = NotificationCenter.default.publisher(for: ModelContext.didSave, object: context)
            .sink { _ in posts += 1 }
        defer { observer.cancel() }
        let event = try logDrink()
        #expect(posts == 1)
        event.quantity = 2
        try context.save()
        #expect(posts == 2)
        context.delete(event)
        try context.save()
        #expect(posts == 3)
    }
}
