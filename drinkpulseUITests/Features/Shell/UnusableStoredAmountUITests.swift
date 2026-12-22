import XCTest

/// One stored drink of today with an amount that no `Int` can hold (quick 261222-iza): every tab
/// opens, and the drink can be deleted.
/// XCTest because of FB25692723 (AGENTS.md, "Framework for UI tests").
@MainActor
final class UnusableStoredAmountUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_infiniteAmount_everyTabOpens_andTheDrinkCanBeDeleted() throws {
        launchAndVisitTabs(dataset: "infiniteamount")
    }

    func test_hugeAmount_everyTabOpens_andTheDrinkCanBeDeleted() throws {
        launchAndVisitTabs(dataset: "hugeamount")
    }

    /// Quick 261222-o5y: a stored ABV precision of 0 crashed both forms.
    func test_zeroABVPrecision_formsOpen_andSettingsShowTheDefault() throws {
        app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_unit", "metric",
                                "-dp_uitest_dataset", "zeroprecision"]
        app.launch()
        let add = app.buttons["Add Drink"]
        XCTAssertTrue(add.waitForExistence(timeout: 10), "Today should open")

        app.dpTab("Settings").tap()
        let step = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Strength Step'")).firstMatch
        for _ in 0..<4 where !step.exists { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(step.waitForExistence(timeout: 5), "Settings should show the strength step")
        XCTAssertTrue("\(step.label) \(step.value ?? "")".contains("0.5"), "The default step should be selected")

        app.dpTab("History").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS '500 ml'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "History should list the drink")
        row.tap()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForExistence(timeout: 5), "Edit Drink should open")
        app.navigationBars["Edit Drink"].buttons.firstMatch.tap()

        app.dpTab(UITestTabs.today).tap()
        add.tap()
        let beer = app.buttons["Beer"]
        XCTAssertTrue(beer.waitForExistence(timeout: 10), "The drink types should open")
        beer.tap()
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5), "Add Drink step 2 should open")
    }

    private func launchAndVisitTabs(dataset: String) {
        app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_unit", "imperial",
                                "-dp_uitest_dataset", dataset]
        app.launch()
        XCTAssertTrue(app.dpTab(UITestTabs.today).waitForExistence(timeout: 10), "Today should open")

        app.dpTab("Insights").tap()
        let card = app.buttons["insights.yourDrinks"]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "Insights should open")
        for _ in 0..<3 where !card.isHittable { app.swipeUp(velocity: .slow) }
        card.tap()
        XCTAssertTrue(app.navigationBars["Your Drinks"].waitForExistence(timeout: 5), "Your Drinks should open")
        for _ in 0..<4 { app.swipeUp() }
        app.navigationBars["Your Drinks"].buttons["BackButton"].tap()

        app.dpTab("History").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Old Import'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "History should list the drink")
        row.tap()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForExistence(timeout: 5), "The drink should open")

        let delete = app.buttons["editDrink.delete"]
        for _ in 0..<6 where !(delete.exists && delete.isHittable) {
            // Starts low: a swipe from the centre lands on the serving wheels.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)).press(
                forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)))
        }
        delete.tap()
        let confirm = app.buttons["confirmDeleteButton"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "Delete should ask first")
        confirm.tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 5), "The drink should be gone")
    }
}
