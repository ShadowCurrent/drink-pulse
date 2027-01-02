import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct StoreWidgetReloadServiceTests {
    private let reloader = FakeWidgetReloader()

    private func makeService(delay: Duration = .milliseconds(20)) -> StoreWidgetReloadService {
        StoreWidgetReloadService(reloader: reloader, delay: delay)
    }

    private func settle() async throws { try await Task.sleep(for: .milliseconds(300)) }

    @Test func background_withoutASave_doesNotReload() async throws {
        let service = makeService()
        service.didEnterBackground()
        try await settle()
        #expect(reloader.reloads == 0)
    }

    @Test func background_afterASave_reloadsOnce() async throws {
        let service = makeService()
        service.storeDidSave(isInBackground: false)
        service.storeDidSave(isInBackground: false)
        try await settle()
        #expect(reloader.reloads == 0)
        service.didEnterBackground()
        try await settle()
        #expect(reloader.reloads == 1)
        service.didEnterBackground()
        try await settle()
        #expect(reloader.reloads == 1, "the change is used up")
    }

    /// As the automatic save, which comes after the scene has left the screen.
    @Test func aSaveOnlyInTheBackground_reloadsOnce() async throws {
        let service = makeService()
        service.didEnterBackground()
        service.storeDidSave(isInBackground: true)
        #expect(reloader.reloads == 0)
        try await settle()
        #expect(reloader.reloads == 1)
    }

    /// Outside the foreground WidgetKit counts reloads against the budget of the widget.
    @Test func savesCloseTogether_inTheBackground_reloadOnce_afterTheLast() async throws {
        let service = makeService(delay: .seconds(1))
        service.storeDidSave(isInBackground: false)
        service.didEnterBackground()
        for _ in 0..<4 {
            try await Task.sleep(for: .milliseconds(300))
            service.storeDidSave(isInBackground: true)
        }
        #expect(reloader.reloads == 0, "the last save came after the first delay")
        try await Task.sleep(for: .seconds(2))
        #expect(reloader.reloads == 1)
    }

    @Test func reload_isAtOnce_andReplacesAWaitingOne() async throws {
        let service = makeService()
        service.storeDidSave(isInBackground: true)
        service.reload()
        #expect(reloader.reloads == 1)
        try await settle()
        #expect(reloader.reloads == 1)
        service.didEnterBackground()
        try await settle()
        #expect(reloader.reloads == 1)
    }

    /// As in a UI test.
    @Test func withoutAReloader_nothingHappens() async throws {
        let service = StoreWidgetReloadService(reloader: nil, delay: .milliseconds(1))
        service.storeDidSave(isInBackground: true)
        service.reload()
        service.didEnterBackground()
        try await settle()
        #expect(reloader.reloads == 0)
    }

    /// The widget on the Home Screen belongs to this name.
    @Test func theKinds_areFixed() {
        #expect(DrinksByDayEntryPlan.widgetKind == "DrinksByDayWidget")
        #expect(WidgetSummary.widgetKind == "TodayWidget")
    }
}
