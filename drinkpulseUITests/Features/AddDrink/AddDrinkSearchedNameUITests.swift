import XCTest

/// Logging a drink under the phrase that the Add Drink search did not find (plan 0056). The
/// `historysearch` dataset has "Żywiec", "Tyskie" and "Tyskie Klasyczne".
///
/// XCTest, not Swift Testing: FB25692723 (see "UI tests" in AGENTS.md).
@MainActor
final class AddDrinkSearchedNameUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Nothing matches

    func test_noMatch_logsTheDrinkUnderThePhrase_andTheNextSearchFindsIt() throws {
        let phrase = "Zubr 5% *Vol*"
        launchAndOpenAddDrink()
        app.searchDrinks(for: phrase)
        XCTAssertTrue(logAsHeader.waitForExistence(timeout: 5), "All types are offered for the phrase")
        XCTAssertEqual(logAsHeader.label, "Log “\(phrase)” as")
        XCTAssertFalse(app.descendants(matching: .any)["addDrink.searchEmpty"].exists)

        openType("beer", title: "Beer")
        XCTAssertEqual(customName, phrase)
        let volume = app.pickerWheels.element(boundBy: 0).value as? String ?? ""
        XCTAssertTrue(volume.contains("500 ml"), "The volume of a plain Beer, got '\(volume)'")
        XCTAssertEqual(app.pickerWheels.element(boundBy: 1).value as? String, "5.0%", "The strength of a plain Beer")
        save()
        assertHistoryShows(phrase)

        openAddDrink()
        app.searchDrinks(for: "zubr")
        XCTAssertTrue(historyRow(containing: phrase).waitForExistence(timeout: 5),
                      "The next search finds the drink under its phrase")
    }

    func test_newPhraseAfterGoingBack_wins() throws {
        launchAndOpenAddDrink()
        app.searchDrinks(for: "zubr")
        openType("beer", title: "Beer")
        XCTAssertEqual(customName, "zubr")
        goBack(from: "Beer")

        app.clearDrinkSearch("zubr")
        app.searchDrinks(for: "lech")
        openType("beer", title: "Beer")
        XCTAssertEqual(customName, "lech")
    }

    func test_correctedName_followsToAnotherType_withTheSamePhrase() throws {
        launchAndOpenAddDrink()
        app.searchDrinks(for: "zubr")
        openType("beer", title: "Beer")
        app.clearCustomName("zubr")
        app.typeCustomName("Zubr Ciemny")
        goBack(from: "Beer")

        openType("wine", title: "Wine")
        XCTAssertEqual(customName, "Zubr Ciemny")
    }

    func test_closingAfterAnUntouchedPhrase_doesNotAsk() throws {
        launchAndOpenAddDrink()
        app.searchDrinks(for: "zubr")
        openType("beer", title: "Beer")
        XCTAssertEqual(customName, "zubr")
        goBack(from: "Beer")

        // During a search the system's own button takes the place of the sheet's: it ends the search.
        app.addDrinkCancelButton.tapWhenHittable()
        XCTAssertTrue(app.staticTexts["addDrink.section.recent"].waitForExistence(timeout: 5))
        app.addDrinkCancelButton.tapWhenHittable()
        XCTAssertTrue(listBar.waitForNonExistence(timeout: 5), "Nothing to lose, so the sheet closes at once")
        XCTAssertFalse(app.discardChangesButton.exists)
    }

    // MARK: - Something matches

    func test_partialMatch_addRow_opensTheTypeChoice_andSaves() throws {
        launchAndOpenAddDrink()
        app.searchDrinks(for: "Tysk")
        XCTAssertTrue(historyRow(containing: "Tyskie").waitForExistence(timeout: 5), "Past drinks stay listed")
        scrollTo(addRow)
        XCTAssertEqual(addRow.label, "Add “Tysk”…")
        XCTAssertFalse(logAsHeader.exists, "The types are one tap away")
        addRow.tapWhenHittable()

        let typeBar = app.navigationBars["Drink Type"]
        XCTAssertTrue(typeBar.waitForExistence(timeout: 5), "The row opens the type choice")
        XCTAssertTrue(logAsHeader.waitForExistence(timeout: 5))
        XCTAssertEqual(logAsHeader.label, "Log “Tysk” as")
        openType("wine", title: "Wine")
        XCTAssertEqual(customName, "Tysk")
        save()
        assertHistoryShows("Tysk")
    }

    func test_typeChoice_swipeDown_isBlockedOnlyWithChanges() throws {
        launchAndOpenAddDrink()
        app.searchDrinks(for: "Tysk")
        XCTAssertTrue(historyRow(containing: "Tyskie").waitForExistence(timeout: 5))
        scrollTo(addRow)
        addRow.tapWhenHittable()
        openType("beer", title: "Beer")
        app.clearCustomName("Tysk")
        app.typeCustomName("Tysk Jasny")
        goBack(from: "Beer", to: "Drink Type")

        app.swipeSheetDown(on: "Drink Type")
        XCTAssertFalse(app.navigationBars["Drink Type"].waitForNonExistence(timeout: 2),
                       "With a corrected name a swipe down does not close the sheet")

        openType("beer", title: "Beer")
        app.clearCustomName("Tysk Jasny")
        app.typeCustomName("Tysk")
        goBack(from: "Beer", to: "Drink Type")
        app.swipeSheetDown(on: "Drink Type")
        XCTAssertTrue(app.navigationBars["Drink Type"].waitForNonExistence(timeout: 5),
                      "With only the phrase the same swipe closes the sheet")
    }

    func test_exactMatch_hidesTheAddRow() throws {
        launchAndOpenAddDrink()
        app.searchDrinks(for: "tyskie")
        XCTAssertTrue(historyRow(containing: "Tyskie Klasyczne").waitForExistence(timeout: 5))
        assertNoOfferDownToTheEnd()

        app.clearDrinkSearch("tyskie")
        app.searchDrinks(for: "beer")
        XCTAssertTrue(typeRow("beer").waitForExistence(timeout: 5))
        assertNoOfferDownToTheEnd()
    }

    func test_blankSearch_leavesTheListAsItIs() throws {
        launchAndOpenAddDrink()
        app.searchDrinks(for: "  ")
        XCTAssertTrue(app.staticTexts["addDrink.section.recent"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["addDrink.section.beerCider"].exists)
        assertNoOfferDownToTheEnd()
    }

    // MARK: - Helpers

    private var listBar: XCUIElement { app.navigationBars["Add Drink"] }
    private var logAsHeader: XCUIElement { app.staticTexts["addDrink.section.logAs"] }
    private var addRow: XCUIElement { app.buttons["addDrink.addNamed"] }
    private var customName: String? { app.textFields["Custom Name"].value as? String }

    private func typeRow(_ id: String) -> XCUIElement { app.buttons["addDrink.type.\(id)"] }

    private func historyRow(containing name: String) -> XCUIElement {
        app.buttons.matching(identifier: "addDrink.historyRow")
            .matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
    }

    private func launchAndOpenAddDrink() {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_unit", "metric",
            "-dp_uitest_dataset", "historysearch",
        ]
        app.launch()
        openAddDrink()
    }

    private func openAddDrink() {
        app.buttons["Add Drink"].tapWhenHittable(timeout: 10)
        XCTAssertTrue(listBar.waitForExistence(timeout: 10))
    }

    /// The row may sit under the keyboard or below the fold.
    private func scrollTo(_ element: XCUIElement) {
        for _ in 0..<6 where !(element.exists && element.isHittable) { app.swipeUp() }
    }

    private func openType(_ id: String, title: String) {
        XCTAssertTrue(typeRow("beer").waitForExistence(timeout: 5))
        scrollTo(typeRow(id))
        typeRow(id).tapWhenHittable()
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["Custom Name"].waitForExistence(timeout: 5))
    }

    private func goBack(from title: String, to previous: String = "Add Drink") {
        app.navigationBars[title].buttons["BackButton"].tapWhenHittable()
        XCTAssertTrue(app.navigationBars[title].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars[previous].waitForExistence(timeout: 5))
    }

    private func save() {
        let confirm = app.buttons["drinkForm.confirm"]
        confirm.tapWhenHittable()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 5), "Saving closes the sheet")
    }

    /// The history row's name is the start of its label, up to the comma.
    private func assertHistoryShows(_ name: String) {
        app.tabBars.buttons["History"].tapWhenHittable()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name + ",")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "History lists the drink under the phrase")
    }

    /// The offer comes after the results, so the list is scrolled before its absence counts.
    private func assertNoOfferDownToTheEnd() {
        for _ in 0..<4 {
            XCTAssertFalse(addRow.exists, "No Add row")
            XCTAssertFalse(logAsHeader.exists, "No type choice")
            app.swipeUp()
        }
    }
}
