import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct StoreWidgetReloadServiceTests {
    private let reloader = FakeWidgetReloader()

    private func makeService() -> StoreWidgetReloadService { StoreWidgetReloadService(reloader: reloader) }

    /// Lets waiting work of the main actor run. No time passes that a suspended app would not have.
    private func nextTurns() async {
        for _ in 0..<20 { await Task.yield() }
    }

    @Test func background_withoutASave_doesNotReload() async {
        let service = makeService()
        service.didEnterBackground()
        await nextTurns()
        #expect(reloader.reloads == 0)
    }

    @Test func background_afterASave_reloadsOnce() async {
        let service = makeService()
        service.storeDidSave(isInBackground: false)
        service.storeDidSave(isInBackground: false)
        await nextTurns()
        #expect(reloader.reloads == 0)
        service.didEnterBackground()
        await nextTurns()
        #expect(reloader.reloads == 1)
        service.didEnterBackground()
        await nextTurns()
        #expect(reloader.reloads == 1, "the change is used up")
    }

    /// As the automatic save, which comes after the scene has left the screen. The system may suspend the app soon
    /// after it, so the reload waits for no delay. It is still not inside the save.
    @Test func aSaveOnlyInTheBackground_reloadsInTheNextTurn() async {
        let service = makeService()
        service.didEnterBackground()
        service.storeDidSave(isInBackground: true)
        #expect(reloader.reloads == 0)
        await nextTurns()
        #expect(reloader.reloads == 1)
    }

    /// Outside the foreground WidgetKit counts reloads against the budget of the widget.
    @Test func savesInOneTurn_inTheBackground_reloadOnce_andALaterOneAgain() async {
        let service = makeService()
        service.storeDidSave(isInBackground: false)
        service.didEnterBackground()
        for _ in 0..<4 { service.storeDidSave(isInBackground: true) }
        await nextTurns()
        #expect(reloader.reloads == 1)
        service.storeDidSave(isInBackground: true)
        await nextTurns()
        #expect(reloader.reloads == 2)
    }

    @Test func reload_isAtOnce_andReplacesAWaitingOne() async {
        let service = makeService()
        service.storeDidSave(isInBackground: true)
        service.reload()
        #expect(reloader.reloads == 1)
        await nextTurns()
        #expect(reloader.reloads == 1)
        service.didEnterBackground()
        await nextTurns()
        #expect(reloader.reloads == 1)
    }

    /// As in a UI test.
    @Test func withoutAReloader_nothingHappens() async {
        let service = StoreWidgetReloadService(reloader: nil)
        service.storeDidSave(isInBackground: true)
        service.reload()
        service.didEnterBackground()
        await nextTurns()
        #expect(reloader.reloads == 0)
    }

    /// The widget on the Home Screen belongs to this name.
    @Test func theKinds_areFixed() {
        #expect(DrinksByDayEntryPlan.widgetKind == "DrinksByDayWidget")
        #expect(WidgetSummary.widgetKind == "TodayWidget")
    }
}
