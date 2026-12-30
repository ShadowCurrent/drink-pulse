import XCTest

/// Hidden types, templates and their two layouts in Add Drink step 1 (plan 0057). The dataset `templates`
/// has House Lager (beer) and Cellar Red (wine), the hidden Zubr (beer), and two drinks of today: one
/// equal to House Lager and an unnamed cider.
///
/// XCTest, not Swift Testing: FB25692723 (see "UI tests" in AGENTS.md).
@MainActor
final class DrinkListStep1UITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Layouts

    func test_ownSection_standsBetweenRecentAndTypes_withoutTheHiddenTemplate() throws {
        openAddDrink()
        XCTAssertTrue(header("templates").waitForExistence(timeout: 5))
        XCTAssertEqual(header("templates").label, "My Templates")
        XCTAssertLessThan(header("recent").frame.minY, header("templates").frame.minY)
        XCTAssertLessThan(header("templates").frame.minY, header("beerCider").frame.minY)

        assertLabels(of: templateRows, contain: [["Cellar Red", "175", "13.5%"], ["House Lager", "500", "5.0%"]])
        assertLabels(of: recentRows, contain: [["Cider", "500", "4.5%"]])
    }

    func test_templateRow_opensStep2_withItsServingAndName() throws {
        openAddDrink()
        templateRows.matching(labelContains("Cellar Red")).firstMatch.tapWhenHittable()
        XCTAssertTrue(app.navigationBars["Wine"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.textFields["Custom Name"].value as? String, "Cellar Red")
        let volume = app.pickerWheels.element(boundBy: 0).value as? String ?? ""
        XCTAssertTrue(volume.contains("175 ml"), "The volume of the template, got '\(volume)'")
        XCTAssertEqual(app.pickerWheels.element(boundBy: 1).value as? String, "13.5%")
    }

    func test_byCategory_houseLagerFollowsBeer_alsoWhenBeerIsHidden() throws {
        openAddDrink(["-dp_uitest_template_layout", "byCategory"])
        XCTAssertTrue(typeRow("beer").waitForExistence(timeout: 5))
        XCTAssertFalse(header("templates").exists, "The templates stand with their types")
        assertLabels(of: typeAndTemplateRows, contain: [["Beer"], ["House Lager", "500", "5.0%"], ["Cider"]])
        // A type row is read as its name alone, a template row with its serving.
        XCTAssertEqual(typeRow("beer").label, "Beer")

        app.terminate()
        openAddDrink(["-dp_uitest_template_layout", "byCategory", "-dp_uitest_hidden_types", "beer"])
        XCTAssertTrue(typeRow("cider").waitForExistence(timeout: 5))
        XCTAssertFalse(typeRow("beer").exists)
        XCTAssertTrue(header("beerCider").exists)
        assertLabels(of: typeAndTemplateRows, contain: [["House Lager", "500", "5.0%"], ["Cider"], ["Wine"]])
    }

    // MARK: - Hidden

    func test_hiddenTypes_areGone_butTheSearchFindsThem() throws {
        openAddDrink(["-dp_uitest_hidden_types", "beer,wine,champagne,fortifiedWine"])
        XCTAssertTrue(typeRow("cider").waitForExistence(timeout: 5))
        XCTAssertTrue(typeRow("vodka").exists, "The next section follows")
        XCTAssertFalse(typeRow("beer").exists)
        XCTAssertFalse(typeRow("wine").exists)
        XCTAssertFalse(header("wine").exists, "A section without rows has no header")

        app.searchDrinks(for: "beer")
        XCTAssertTrue(typeRow("beer").waitForExistence(timeout: 5), "The search finds a hidden type")
        typeRow("beer").tapWhenHittable()
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5))
    }

    func test_everythingHidden_showsTheHint() throws {
        // The default dataset has one beer and no template.
        openAddDrink(["-dp_uitest_hidden_types", "all"], dataset: nil)
        let hint = app.staticTexts["addDrink.allHidden"]
        XCTAssertTrue(hint.waitForExistence(timeout: 5))
        XCTAssertTrue(hint.label.contains("Settings > Drink List"), "Got '\(hint.label)'")
        XCTAssertEqual(recentRows.count, 1, "Recent stays")
        XCTAssertLessThan(recentRows.firstMatch.frame.minY, hint.frame.minY)
        XCTAssertEqual(typeAndTemplateRows.count, 0)

        app.searchDrinks(for: "wine")
        XCTAssertTrue(typeRow("wine").waitForExistence(timeout: 5))
        XCTAssertFalse(hint.exists, "The hint belongs to the list, not to the results")
    }

    func test_recentHidden_theSearchStillFindsPastDrinks() throws {
        openAddDrink(["-dp_uitest_hide_recent", "YES"], dataset: "historysearch")
        XCTAssertTrue(typeRow("beer").waitForExistence(timeout: 5))
        XCTAssertFalse(header("recent").exists)
        XCTAssertEqual(recentRows.count, 0)

        app.searchDrinks(for: "koest")
        XCTAssertTrue(historyRows.matching(labelContains("Köstritzer")).firstMatch.waitForExistence(timeout: 5))
    }

    // MARK: - Search

    func test_search_findsAHiddenTemplate_once() throws {
        openAddDrink()
        app.searchDrinks(for: "zubr")
        XCTAssertTrue(templateRows.firstMatch.waitForExistence(timeout: 5), "The search finds a hidden template")
        XCTAssertTrue(header("templates").exists)
        assertLabels(of: templateRows, contain: [["Zubr", "330", "6.0%"]])
        assertNoOffer()

        app.clearDrinkSearch("zubr")
        app.searchDrinks(for: "house lager")
        XCTAssertTrue(templateRows.matching(labelContains("House Lager")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(templateRows.count, 1)
        XCTAssertEqual(historyRows.count, 0, "The equal past drink is the same row")
        XCTAssertFalse(header("history").exists)
        assertNoOffer()
    }

    func test_search_listsTemplatesFirst_thenPastDrinksAndTypes_thenTheAddRow() throws {
        // House Lager in another volume is a past drink of its own, so that the history has a row too.
        openAddDrink()
        templateRows.matching(labelContains("House Lager")).firstMatch.tapWhenHittable()
        let volume = app.pickerWheels.element(boundBy: 0)
        XCTAssertTrue(volume.waitForExistence(timeout: 5))
        volume.adjust(toPickerWheelValue: "Can · 330 ml")
        app.buttons["drinkForm.confirm"].tapWhenHittable()
        XCTAssertTrue(app.buttons["drinkForm.confirm"].waitForNonExistence(timeout: 5))

        app.buttons["Add Drink"].tapWhenHittable(timeout: 10)
        app.searchDrinks(for: "er")
        XCTAssertTrue(header("history").waitForExistence(timeout: 5))
        XCTAssertTrue(header("templates").exists)
        XCTAssertTrue(header("beerCider").exists)
        XCTAssertLessThan(header("templates").frame.minY, header("history").frame.minY)
        XCTAssertLessThan(header("history").frame.minY, header("beerCider").frame.minY)

        let addRow = app.buttons["addDrink.addNamed"]
        for _ in 0..<4 where !addRow.exists { app.swipeUp() }
        XCTAssertTrue(addRow.exists, "Nothing is exactly the phrase")
        XCTAssertLessThan(typeRow("cider").frame.minY, addRow.frame.minY)
    }

    /// Only the hidden template matches "zub", so this shows that templates count as results.
    func test_search_partOfATemplateName_offersTheAddRow_notTheTypes() throws {
        openAddDrink()
        app.searchDrinks(for: "zub")
        XCTAssertTrue(templateRows.firstMatch.waitForExistence(timeout: 5))
        XCTAssertEqual(templateRows.count, 1)
        XCTAssertEqual(typeAndTemplateRows.count, 1, "No type matches")
        XCTAssertTrue(app.buttons["addDrink.addNamed"].waitForExistence(timeout: 5))
        XCTAssertFalse(header("logAs").exists, "The type choice is for a phrase without a result")
    }

    // MARK: - Helpers

    private var templateRows: XCUIElementQuery { app.buttons.matching(identifier: "addDrink.templateRow") }
    private var recentRows: XCUIElementQuery { app.buttons.matching(identifier: "addDrink.recentRow") }
    private var historyRows: XCUIElementQuery { app.buttons.matching(identifier: "addDrink.historyRow") }

    /// In the order of the list.
    private var typeAndTemplateRows: XCUIElementQuery {
        app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@ OR identifier == %@", "addDrink.type.", "addDrink.templateRow"))
    }

    private func header(_ id: String) -> XCUIElement { app.staticTexts["addDrink.section.\(id)"] }
    private func typeRow(_ id: String) -> XCUIElement { app.buttons["addDrink.type.\(id)"] }
    private func labelContains(_ text: String) -> NSPredicate { NSPredicate(format: "label CONTAINS %@", text) }

    private func openAddDrink(_ extraArguments: [String] = [], dataset: String? = "templates") {
        app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_unit", "metric"]
        if let dataset { app.launchArguments += ["-dp_uitest_dataset", dataset] }
        app.launchArguments += extraArguments
        app.launch()
        app.buttons["Add Drink"].tapWhenHittable(timeout: 10)
        XCTAssertTrue(app.navigationBars["Add Drink"].waitForExistence(timeout: 10))
    }

    /// Checks the first rows of `query`; `rows` holds the parts that each label must have.
    private func assertLabels(
        of query: XCUIElementQuery, contain rows: [[String]], file: StaticString = #filePath, line: UInt = #line
    ) {
        for (index, parts) in rows.enumerated() {
            let row = query.element(boundBy: index)
            XCTAssertTrue(row.waitForExistence(timeout: 5), "Row \(index) \(parts)", file: file, line: line)
            for part in parts {
                XCTAssertTrue(row.label.contains(part), "Row \(index) '\(row.label)' should have '\(part)'",
                              file: file, line: line)
            }
        }
    }

    private func assertNoOffer() {
        XCTAssertFalse(app.buttons["addDrink.addNamed"].exists, "The phrase is a template's name")
        XCTAssertFalse(header("logAs").exists)
    }
}
