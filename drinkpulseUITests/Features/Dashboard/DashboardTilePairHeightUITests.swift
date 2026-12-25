import XCTest

/// The two tiles of a side-by-side `TilePair` on Today must have the same height, even when only
/// one of them shows a detail line (the alcohol-free streak at 0 shows "Today counts once it's over").
@MainActor
final class DashboardTilePairHeightUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_streakTilePair_hasEqualHeights_whenOnlyOneTileShowsDetail() throws {
        launch(extraArguments: ["-dp_uitest_dataset", "alcoholfreetoday"])

        let streak = tile("today.tile.streak")
        let month = tile("today.tile.soberThisMonth")
        scrollToFind(streak)
        XCTAssertTrue(streak.waitForExistence(timeout: 5), "Streak tile missing")
        XCTAssertTrue(month.waitForExistence(timeout: 5), "Month tile missing")
        XCTAssertTrue(streak.label.contains("Today counts once it's over"),
                      "Streak tile should show the extra detail line, got '\(streak.label)'")
        XCTAssertFalse(month.label.contains("Today counts once it's over"),
                       "Month tile should have no detail line, got '\(month.label)'")

        assertEqualHeights(streak, month)
    }

    /// Same mechanism, no detail line on either tile: the cards must still match. Before the fix
    /// this was off by about 1.3 pt (the flame and wineglass symbols have different heights, so
    /// the label rows differ); it also guards future pairs with unequal content.
    func test_caloriesAndDrinksPair_haveEqualHeights() throws {
        launch(extraArguments: [])

        let calories = tile("today.tile.calories")
        let drinks = tile("today.tile.drinks")
        scrollToFind(calories)
        XCTAssertTrue(calories.waitForExistence(timeout: 5), "Calories tile missing")
        XCTAssertTrue(drinks.waitForExistence(timeout: 5), "Drinks tile missing")

        assertEqualHeights(calories, drinks)
    }

    private func launch(extraArguments: [String]) {
        app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES"] + extraArguments
        app.launch()
        XCTAssertTrue(app.navigationBars[UITestTabs.today].waitForExistence(timeout: 10),
                      "Today navigation bar should appear after launch")
    }

    private func tile(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    private func assertEqualHeights(_ first: XCUIElement, _ second: XCUIElement) {
        XCTAssertEqual(first.frame.height, second.frame.height, accuracy: 1.0,
                       "\(first.identifier) height \(first.frame.height) != "
                       + "\(second.identifier) height \(second.frame.height)")
    }

    private func scrollToFind(_ element: XCUIElement) {
        var attempts = 0
        while !element.isHittable, attempts < 4 {
            app.swipeUp()
            attempts += 1
        }
    }
}
