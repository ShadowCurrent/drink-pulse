import XCTest

/// Insights follows every change of the drinks at once, also a change made on another tab after
/// Insights was opened. The seeded log is one beer of 500 ml and 5 % today (2.0 std).
///
/// The timeouts are short on purpose: before the fix a later save could refresh the screen after
/// about ten seconds.
@MainActor
final class InsightsLiveUpdateUITests: XCTestCase {
    private static let timeout: TimeInterval = 4
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_drinkAddedOnInsights_updatesTotalAndGuidelines() throws {
        launchOnInsights()
        assertAmount("2.0")
        openBeerForm()
        confirmForm()
        assertAmount("4.0")
    }

    func test_drinkEditedInHistory_updatesInsights() throws {
        launchOnInsights()
        assertAmount("2.0")
        openBeerInHistory()
        let amount = app.pickerWheels.element(boundBy: 2)
        XCTAssertTrue(amount.waitForExistence(timeout: 5), "Edit Drink should show the amount wheel")
        amount.adjust(toPickerWheelValue: "3×")
        confirmForm()
        openTab("Insights")
        assertAmount("6.0")
        XCTAssertTrue(metric("Heavy Days: 1").waitForExistence(timeout: Self.timeout),
                      "60 g in a day is a heavy day")
    }

    func test_drinkDeletedInHistory_updatesInsights() throws {
        launchOnInsights()
        openBeerForm()
        confirmForm()
        assertAmount("4.0")
        openBeerInHistory()
        let delete = app.buttons["editDrink.delete"]
        for _ in 0..<5 where !(delete.exists && delete.isHittable) { app.swipeUp() }
        delete.tap()
        let confirm = app.buttons["confirmDeleteButton"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "Delete should ask first")
        confirm.tap()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForNonExistence(timeout: 5))
        openTab("Insights")
        assertAmount("2.0")
    }

    /// All Time ends at the current moment, so the screen has to take a new one for a new drink.
    func test_pricedDrinkAdded_isInAllTimeSpend() throws {
        launchOnInsights()
        app.segmentedControls.firstMatch.buttons["All"].tap()
        XCTAssertTrue(metric("Spend: –").waitForExistence(timeout: 5), "The seeded beer has no price")
        openBeerForm()
        let price = app.textFields["Price (optional)"]
        for _ in 0..<4 where !(price.exists && price.isHittable) { app.swipeUp() }
        price.tap()
        price.typeText("5")
        confirmForm()
        XCTAssertTrue(metric("Spend: $5.00").waitForExistence(timeout: Self.timeout),
                      "The price of the new drink should count at once")
    }

    func test_calories_areTheSameOnTodayAndInsights() throws {
        launchOnInsights()
        XCTAssertTrue(metric("Alcohol Calories: 138 kcal").waitForExistence(timeout: 5))
        openTab(UITestTabs.today)
        let tile = app.descendants(matching: .any)["today.tile.calories"]
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        XCTAssertTrue("\(tile.label) \(tile.value as? String ?? "")".contains("138 kcal"),
                      "Today should show the calories of Insights, got '\(tile.label)'")
    }

    // MARK: - Helpers

    private func launchOnInsights() {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
        ]
        app.launch()
        openTab("Insights")
        XCTAssertTrue(app.segmentedControls.firstMatch.waitForExistence(timeout: 10))
    }

    private func openTab(_ title: String) {
        let tab = app.dpTab(title)
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "The \(title) tab should be visible")
        tab.tap()
    }

    private func openBeerForm() {
        app.buttons["addDrink.button"].tap()
        let beer = app.buttons["Beer"]
        XCTAssertTrue(beer.waitForExistence(timeout: 10), "Add Drink should list Beer")
        beer.tap()
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5))
    }

    private func openBeerInHistory() {
        openTab("History")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS '500 ml'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "History should list the beer")
        row.tap()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForExistence(timeout: 5))
    }

    private func confirmForm() {
        let confirm = app.buttons["drinkForm.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 5), "The form should close after saving")
    }

    /// The total at the top and the row of the user's guideline both show `amount`.
    private func assertAmount(_ amount: String, line: UInt = #line) {
        XCTAssertTrue(app.staticTexts["\(amount) std"].waitForExistence(timeout: Self.timeout),
                      "The total should be \(amount) std", line: line)
        let guideline = app.descendants(matching: .any).matching(NSPredicate(
            format: "label == 'WHO, your guideline' AND value BEGINSWITH %@", "\(amount) of"
        )).firstMatch
        XCTAssertTrue(guideline.waitForExistence(timeout: Self.timeout),
                      "The WHO row should be at \(amount) std", line: line)
    }

    private func metric(_ label: String) -> XCUIElement {
        app.descendants(matching: .any)[label].firstMatch
    }
}
