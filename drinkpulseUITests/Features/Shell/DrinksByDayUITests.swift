import XCTest

/// The number of the Drinks by Day widget in the real app: real files in folders of the test, and the real
/// reader, whose result the Developer part of Settings shows. The widget itself is checked by hand.
@MainActor
final class DrinksByDayUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testADrinkLoggedInTheAppIsCounted() throws {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_uitest", "YES", "-dp_onboarding_done", "YES", "-dp_uitest_store_move", "seed",
        ]
        app.launch()

        openTab("Settings")
        let refresh = app.buttons["dp_dev_refresh_store_status"]
        for _ in 0..<12 where !(refresh.exists && refresh.isHittable) { app.collectionViews.firstMatch.swipeUp() }
        assertWidgetCount("3 drinks, ", after: refresh)

        logBeer()
        // As a user who looks at the widget next. SwiftData saves when the app leaves the screen, and the widget
        // counts only what is saved.
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 5) || app.state == .runningBackgroundSuspended)
        app.activate()
        // Settings stays where it was: its part of the files is still on the screen.
        openTab("Settings")
        XCTAssertTrue(refresh.waitForExistence(timeout: 5))
        assertWidgetCount("4 drinks, ", after: refresh)
    }

    // MARK: - Helpers

    private func openTab(_ name: String) {
        let tab = app.dpTab(name)
        XCTAssertTrue(tab.waitForExistence(timeout: 15), "\(name) tab should exist")
        tab.tap()
        XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5))
    }

    private func logBeer() {
        openTab("Today")
        app.buttons["Add Drink"].tap()
        let beer = app.buttons["Beer"]
        XCTAssertTrue(beer.waitForExistence(timeout: 10))
        beer.tap()
        let confirm = app.buttons["drinkForm.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.navigationBars["Add Drink"].waitForNonExistence(timeout: 5))
    }

    /// Reads again until the count is there, because the automatic save comes at a moment that nobody tells.
    /// Without the days: shortly after midnight the drinks are on two of them.
    private func assertWidgetCount(_ count: String, after refresh: XCUIElement) {
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", count, count)).firstMatch
        for _ in 0..<15 {
            if row.waitForExistence(timeout: 1) { return }
            refresh.tap()
        }
        XCTFail("The widget should count \(count)")
    }
}
