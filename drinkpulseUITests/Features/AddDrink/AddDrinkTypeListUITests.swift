import XCTest

/// Add Drink step 1 as a sectioned list with Recent and search (plan 0047, D0047-1/4), and the
/// search of past drinks from the history (quick task 261218-ifg).
@MainActor
final class AddDrinkTypeListUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch(extraArguments: [String] = []) {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
        ] + extraArguments
        app.launch()
    }

    // MARK: - Sections

    func test_step1_showsSections_andNoRecent_whenNoHistory() throws {
        // The default seed inserts one beer, which is history; this case needs none.
        launch(extraArguments: ["-dp_uitest_dataset", "empty"])
        openAddDrink()
        for id in ["beerCider", "wine", "spirits"] {
            XCTAssertTrue(sectionHeader(id).waitForExistence(timeout: 5),
                          "Section '\(id)' should be listed")
        }
        // The last section sits below the fold on a phone; scroll until it appears.
        let mixed = sectionHeader("mixed")
        for _ in 0..<4 where !mixed.exists { app.swipeUp() }
        XCTAssertTrue(mixed.exists, "Section 'mixed' should be listed")
        XCTAssertFalse(sectionHeader("recent").exists,
                       "Recent must be hidden when there is no history")
    }

    // MARK: - Search

    func test_search_cog_showsBrandyAndCognac_only() throws {
        launch()
        openAddDrink()
        app.searchDrinks(for: "cog")
        XCTAssertTrue(app.buttons["Brandy & Cognac"].waitForExistence(timeout: 5),
                      "Searching 'cog' should find the Brandy & Cognac row")
        XCTAssertFalse(app.buttons["addDrink.type.beer"].exists,
                       "Searching 'cog' should hide Beer")
    }

    func test_search_noMatch_offersAllTypes() throws {
        launch()
        openAddDrink()
        app.searchDrinks(for: "zzz")
        XCTAssertTrue(sectionHeader("logAs").waitForExistence(timeout: 5),
                      "A phrase without a match can be logged as any type")
        XCTAssertTrue(app.buttons["addDrink.type.beer"].exists)

        // The list is lazy, so the rows are collected page by page.
        let expected = [
            "beer", "cider", "wine", "champagne", "fortifiedWine", "vodka", "whiskey", "tequila",
            "brandy", "spirits", "liqueur", "shot", "cocktail", "alcopop", "hotDrink", "custom",
        ].map { "addDrink.type.\($0)" }
        let typeRows = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "addDrink.type."))
        var listed: [String] = []
        for _ in 0..<6 where listed.count < expected.count {
            for id in typeRows.allElementsBoundByIndex.map(\.identifier) where !listed.contains(id) {
                listed.append(id)
            }
            app.swipeUp()
        }
        XCTAssertEqual(listed, expected, "All types in the order of the normal list")
    }

    func test_searchField_isVisible_withoutASwipe() throws {
        launch()
        openAddDrink()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Step 1 should offer a search field")
        XCTAssertTrue(field.isHittable, "The search field should be visible before any scrolling")
    }

    // MARK: - History search

    func test_search_tys_listsPastDrinks_newestFirst() throws {
        launch(extraArguments: ["-dp_uitest_dataset", "historysearch"])
        openAddDrink()
        app.searchDrinks(for: "tys")
        XCTAssertTrue(sectionHeader("history").waitForExistence(timeout: 5),
                      "Matching past drinks should be listed")
        let expected = [
            ["Tyskie", "500", "5.1%"], ["Tyskie Klasyczne", "500", "5.6%"], ["Tyskie", "330", "5.0%"],
        ]
        XCTAssertEqual(historyRows.count, expected.count, "Each drink should be one row")
        for (index, parts) in expected.enumerated() {
            let label = historyRows.element(boundBy: index).label
            for part in parts {
                XCTAssertTrue(label.contains(part), "Row \(index) '\(label)' should show '\(part)'")
            }
        }
        XCTAssertFalse(sectionHeader("recent").exists, "Recent is hidden while searching")
        XCTAssertFalse(sectionHeader("logAs").exists,
                       "A history match is a result, also when no type matches")
    }

    /// Spelled-out umlauts match (SearchTextMatcher). No type matches "koest", so this also pins
    /// that the type choice stays away while the history has a match.
    func test_search_spelledOutUmlaut_listsPastDrink_withoutTheTypeChoice() throws {
        launch(extraArguments: ["-dp_uitest_dataset", "historysearch"])
        openAddDrink()
        app.searchDrinks(for: "koest")
        let row = historyRows.matching(NSPredicate(format: "label CONTAINS %@", "Köstritzer")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "'koest' should list the past Köstritzer")
        XCTAssertEqual(historyRows.count, 1, "Only Köstritzer should match 'koest'")
        XCTAssertFalse(sectionHeader("logAs").exists,
                       "A history match is a result: no type choice")
    }

    func test_historyRow_opensStep2_withNameServingAndStrength() throws {
        launch(extraArguments: ["-dp_uitest_dataset", "historysearch"])
        openAddDrink()
        app.searchDrinks(for: "tys")
        let row = historyRows.matching(NSPredicate(format: "label CONTAINS %@", "5.1%")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Tyskie 5.1% should be listed")
        row.tap()

        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5),
                      "A history row opens step 2 for its type")
        XCTAssertEqual(app.textFields["Custom Name"].value as? String, "Tyskie")
        let volume = app.pickerWheels.element(boundBy: 0).value as? String ?? ""
        XCTAssertTrue(volume.contains("500 ml"), "Step 2 should keep the volume, got '\(volume)'")
        XCTAssertEqual(app.pickerWheels.element(boundBy: 1).value as? String, "5.1%",
                       "Step 2 should keep the strength at the default 0.5% step")
    }

    func test_historyRow_showsTheFullStrength_andPreselectsIt() throws {
        launch(extraArguments: ["-dp_uitest_dataset", "historysearch"])
        openAddDrink()
        app.searchDrinks(for: "pils")
        let row = historyRows.matching(NSPredicate(format: "label CONTAINS %@", "5.25%")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Pils should be listed with its full 5.25%")
        row.tap()

        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5),
                      "A history row opens step 2 for its type")
        XCTAssertEqual(app.pickerWheels.element(boundBy: 1).value as? String, "5.25%",
                       "Step 2 should start with the exact strength")
    }

    // MARK: - Recent

    func test_recentRow_opensStep2_withStoredServing() throws {
        launch()
        openAddDrink()
        openType("wine", title: "Wine")
        let volumeWheel = app.pickerWheels.element(boundBy: 0)
        XCTAssertTrue(volumeWheel.waitForExistence(timeout: 5))
        volumeWheel.adjust(toPickerWheelValue: "Carafe · 500 ml")
        let logged = volumeWheel.value as? String
        XCTAssertEqual(logged, "Carafe · 500 ml")
        typeCustomName("Recent Wine")
        confirm()

        openAddDrink()
        XCTAssertTrue(sectionHeader("recent").waitForExistence(timeout: 5),
                      "Recent should appear after a drink is logged")
        let row = app.buttons.matching(
            NSPredicate(format: "label CONTAINS %@", "Recent Wine")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The logged drink should be a Recent row")
        row.tap()

        XCTAssertTrue(app.navigationBars["Wine"].waitForExistence(timeout: 5),
                      "A Recent row opens step 2 for its type")
        XCTAssertEqual(app.pickerWheels.element(boundBy: 0).value as? String, logged,
                       "Step 2 keeps the Recent drink's serving")
        XCTAssertEqual(app.textFields["Custom Name"].value as? String, "Recent Wine",
                       "Step 2 keeps the Recent drink's name")
    }

    func test_recent_showsAtMostThree() throws {
        launch()
        for (id, title) in [("beer", "Beer"), ("wine", "Wine"), ("cider", "Cider"), ("vodka", "Vodka")] {
            openAddDrink()
            openType(id, title: title)
            confirm()
        }
        openAddDrink()
        XCTAssertTrue(sectionHeader("recent").waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "addDrink.recentRow").count, 3,
                       "Recent shows at most three drinks")
    }

    // MARK: - Helpers

    private func sectionHeader(_ id: String) -> XCUIElement {
        app.staticTexts["addDrink.section.\(id)"]
    }

    private var historyRows: XCUIElementQuery {
        app.buttons.matching(identifier: "addDrink.historyRow")
    }

    private func openAddDrink() {
        let addButton = app.buttons["Add Drink"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 10), "Add Drink button should exist")
        addButton.tap()
        XCTAssertTrue(app.navigationBars["Add Drink"].waitForExistence(timeout: 5),
                      "Add Drink step 1 should appear")
    }

    private func openType(_ id: String, title: String) {
        let row = app.buttons["addDrink.type.\(id)"]
        for _ in 0..<4 where !row.isHittable { app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: 5), "\(title) row should be listed")
        row.tap()
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5),
                      "\(title) step 2 should appear")
    }

    private func typeCustomName(_ text: String) {
        let field = app.textFields["Custom Name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(text)
    }

    private func confirm() {
        let button = app.buttons["drinkForm.confirm"]
        XCTAssertTrue(button.waitForExistence(timeout: 5), "Step 2 should offer the confirm button")
        button.tap()
        XCTAssertTrue(app.navigationBars["Add Drink"].waitForNonExistence(timeout: 5),
                      "Confirming should dismiss the Add Drink sheet")
    }
}
