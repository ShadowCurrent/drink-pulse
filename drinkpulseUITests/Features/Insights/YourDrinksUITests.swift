import XCTest

/// Your Drinks in Insights (plan 0053): the card, the pushed screen, and figures that follow the log.
/// The `yourdrinks` dataset has 3 Lager and 2 Red Wine today and 4 Whiskey 400 days ago.
@MainActor
final class YourDrinksUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_card_listsTopDrinks_andOpensTheScreen() throws {
        launchAndOpenInsights()
        XCTAssertTrue(card.waitForExistence(timeout: 10), "Insights should show the Your Drinks card")
        let label = card.label
        let lager = try XCTUnwrap(label.range(of: "Lager"), "'\(label)' should name Lager")
        let wine = try XCTUnwrap(label.range(of: "Red Wine"), "'\(label)' should name Red Wine")
        XCTAssertTrue(lager.lowerBound < wine.lowerBound, "The drink with more logs comes first, got '\(label)'")

        openScreen()
        assertTotals("5 drinks on 1 day")
        XCTAssertTrue(reveal("Lager, 5.0%").exists)
        XCTAssertEqual(reveal("Lager, 5.0%").value as? String, "logged 3 times")
        assertNoRawStringKeys()
        XCTAssertTrue(reveal("Alcohol-Free Time").exists)
        assertNoRawStringKeys()
        // 1500 ml of Lager and 300 ml of Red Wine.
        XCTAssertTrue(reveal(containing: "1.8 liters").exists, "In Your Glass should add up the volumes")
    }

    func test_periodSwitch_changesCardAndScreen() throws {
        launchAndOpenInsights()
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        XCTAssertFalse(card.label.contains("Whiskey"), "The old drink is outside this week")
        app.segmentedControls.firstMatch.buttons.element(boundBy: 3).tap()
        let changed = expectation(for: NSPredicate(format: "label CONTAINS 'Whiskey'"), evaluatedWith: card)
        wait(for: [changed], timeout: 5)

        openScreen()
        assertTotals("9 drinks on 2 days")
        XCTAssertTrue(reveal("Typical Day").exists)
        XCTAssertFalse(text("Types by Month").exists, "No finished month has drinks, so there is no average")
    }

    func test_allTime_withFinishedMonths_comparesThem() throws {
        launchAndOpenInsights(dataset: "yourdrinkshistory")
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        app.segmentedControls.firstMatch.buttons.element(boundBy: 3).tap()
        openScreen()
        XCTAssertTrue(reveal("Types by Month").exists)
        XCTAssertTrue(reveal("Lightest and Heaviest Month").exists)
    }

    func test_week_hidesPartsThatNeedALongerPeriod_monthShowsThem() throws {
        launchAndOpenInsights()
        openScreen()
        XCTAssertTrue(reveal("In Your Glass").exists, "The last card should be reachable")
        XCTAssertFalse(text("Typical Day").exists, "A week is too short for a typical day")
        XCTAssertFalse(text("Types by Month").exists)

        app.navigationBars["Your Drinks"].buttons["BackButton"].tap()
        app.segmentedControls.firstMatch.buttons["Month"].tap()
        openScreen()
        XCTAssertTrue(reveal("Typical Day").exists, "A month shows how you drink")
    }

    func test_loggingADrink_raisesTheTotal() throws {
        launchAndOpenInsights()
        app.buttons["Add Drink"].firstMatch.tap()
        let beer = app.buttons["Beer"]
        XCTAssertTrue(beer.waitForExistence(timeout: 5))
        beer.tap()
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5))
        app.buttons["drinkForm.confirm"].tap()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 5))
        openScreen()
        assertTotals("6 drinks on 1 day")
    }

    /// Insights is already loaded when the drink changes in History.
    func test_editingTheAmountInHistory_changesTheTotal() throws {
        launchAndOpenInsights()
        openScreen()
        assertTotals("5 drinks on 1 day")
        app.navigationBars["Your Drinks"].buttons["BackButton"].tap()

        app.dpTab("History").tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Lager'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "The seeded Lager should be listed")
        row.tap()
        let amount = app.pickerWheels.element(boundBy: 2)
        XCTAssertTrue(amount.waitForExistence(timeout: 5))
        amount.adjust(toPickerWheelValue: "1×")
        app.buttons["drinkForm.confirm"].tap()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForNonExistence(timeout: 5))

        app.dpTab("Insights").tap()
        openScreen()
        assertTotals("3 drinks on 1 day")
    }

    /// Plan 0054: 1 Lager 3 days ago and 2 Lager Zero yesterday, then one more 0 % beer today.
    func test_alcoholFreeDrinks_areCountedApart_andKeepTheStreak() throws {
        launchAndOpenInsights(dataset: "alcoholfreedrinks")
        app.segmentedControls.firstMatch.buttons.element(boundBy: 3).tap()
        assertCard(contains: "2 alcohol-free drinks on 1 day")

        app.buttons["Add Drink"].firstMatch.tap()
        let beer = app.buttons["Beer"]
        XCTAssertTrue(beer.waitForExistence(timeout: 5))
        beer.tap()
        let zero = app.buttons["drinkForm.zero"]
        XCTAssertTrue(zero.waitForExistence(timeout: 5))
        zero.tap()
        app.buttons["drinkForm.confirm"].tap()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 5))
        assertCard(contains: "3 alcohol-free drinks on 2 days")

        openScreen()
        assertTotals("1 drink on 1 day")
        XCTAssertTrue(reveal(containing: "On 2 days. Most logged: Lager Zero.").exists)
        assertNoRawStringKeys()

        app.navigationBars["Your Drinks"].buttons["BackButton"].tap()
        app.dpTab(UITestTabs.today).tap()
        let streak = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH 'Alcohol-Free Streak'")).firstMatch
        XCTAssertTrue(scroll(to: streak).exists)
        XCTAssertTrue(streak.label.contains("2 days"), "A 0 % drink keeps the streak, got '\(streak.label)'")
    }

    /// One row per name and strength, whatever the volume; the card tells rows with one name apart.
    func test_sameName_isOneRowPerStrength() throws {
        launchAndOpenInsights(dataset: "samenamedrinks")
        assertCard(contains: "Lager · 5.0%, logged 3 times")
        assertCard(contains: "Lager · 6.0%, logged once")

        openScreen()
        XCTAssertEqual(reveal("Lager, 5.0%").value as? String, "logged 3 times")
        XCTAssertEqual(reveal("Lager, 6.0%").value as? String, "logged once")
    }

    /// A beer named "beer" is an unnamed beer; a wine named "Beer" is not.
    func test_nameOfTheCategory_isOneRowPerCategory() throws {
        launchAndOpenInsights(dataset: "categorynames")
        assertCard(contains: "Beer · 5.0%, logged 5 times")
        assertCard(contains: "Beer, Wine · 5.0%, logged 2 times")
        assertCard(contains: "Wine, logged once")

        openScreen()
        XCTAssertEqual(reveal("Beer, 5.0%").value as? String, "logged 5 times")
        XCTAssertEqual(reveal("Beer, Wine, 5.0%").value as? String, "logged 2 times")
        XCTAssertEqual(reveal("Wine, 5.0%").value as? String, "logged once")
    }

    // MARK: - Helpers

    private func assertCard(contains text: String, line: UInt = #line) {
        let changed = expectation(for: NSPredicate(format: "label CONTAINS %@", text), evaluatedWith: card)
        XCTAssertEqual(XCTWaiter().wait(for: [changed], timeout: 10), .completed, "Got '\(card.label)'", line: line)
    }

    private var card: XCUIElement { app.buttons["insights.yourDrinks"] }

    private func launchAndOpenInsights(dataset: String = "yourdrinks") {
        app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_unit", "metric",
                                "-dp_uitest_dataset", dataset]
        app.launch()
        let tab = app.dpTab("Insights")
        XCTAssertTrue(tab.waitForExistence(timeout: 10))
        tab.tap()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 5))
    }

    private func openScreen() {
        XCTAssertTrue(card.waitForExistence(timeout: 10), "Insights should show the Your Drinks card")
        for _ in 0..<3 where !card.isHittable { app.swipeUp(velocity: .slow) }
        card.tap()
        XCTAssertTrue(app.navigationBars["Your Drinks"].waitForExistence(timeout: 5), "The card opens the screen")
    }

    private func assertTotals(_ totals: String, line: UInt = #line) {
        let heading = app.descendants(matching: .any)["yourDrinks.heading"]
        XCTAssertTrue(heading.waitForExistence(timeout: 5), line: line)
        XCTAssertTrue(heading.label.contains(totals), "'\(heading.label)' should say '\(totals)'", line: line)
    }

    /// A wrong String Catalog key is shown as the key itself.
    private func assertNoRawStringKeys(line: UInt = #line) {
        let raw = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'yourDrinks.'")).allElementsBoundByIndex
        XCTAssertEqual(raw.map(\.label), [], line: line)
    }

    private func text(_ label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    private func reveal(_ label: String) -> XCUIElement { scroll(to: text(label)) }

    private func reveal(containing part: String) -> XCUIElement {
        scroll(to: app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", part)).firstMatch)
    }

    private func scroll(to element: XCUIElement) -> XCUIElement {
        for _ in 0..<8 where !element.exists { app.swipeUp() }
        return element
    }
}
