import XCTest

/// Saving a past drink as a template, from a History row and from Edit Drink. The dataset `templates`
/// has two drinks of today: House Lager (500 ml, 5 %, 4.50 EUR, with notes) and an unnamed cider (500 ml,
/// 4.5 %).
///
/// XCTest, not Swift Testing: FB25692723 (see "UI tests" in AGENTS.md).
@MainActor
final class SaveAsTemplateUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - History row

    func test_swipe_offersLogAgainThenTemplate_andAFullSwipeCreatesNothing() throws {
        openHistory()
        lager.swipeRight()
        XCTAssertTrue(swipeTemplate.waitForExistence(timeout: 5), "The swipe to the right offers Template")
        let logAgain = app.buttons["history.row.logAgain"]
        XCTAssertTrue(logAgain.exists)
        XCTAssertLessThan(logAgain.frame.maxX, swipeTemplate.frame.maxX, "Log Again comes first")
        XCTAssertEqual(swipeTemplate.label, "Template")

        lager.swipeLeft()
        XCTAssertTrue(swipeTemplate.waitForNonExistence(timeout: 5))
        let from = lager.coordinate(withNormalizedOffset: CGVector(dx: 0.1, dy: 0.5))
        from.press(forDuration: 0.05, thenDragTo: lager.coordinate(withNormalizedOffset: CGVector(dx: 1.4, dy: 0.5)))
        XCTAssertTrue(swipeTemplate.waitForExistence(timeout: 5), "The drag was a swipe: it shows the buttons again")
        XCTAssertFalse(form.waitForExistence(timeout: 2), "A full swipe opens no form")
        XCTAssertEqual(rows("logged at").count, 2, "and logs no drink")
    }

    func test_swipe_template_opensTheFilledForm_andAddDrinkListsIt() throws {
        openHistory()
        lager.swipeRight()
        swipeTemplate.tapWhenHittable()
        assertFormShowsTheLager()
        // An empty field reports its placeholder as the value.
        XCTAssertEqual(app.textFields["templateForm.price"].value as? String, "Price (optional)",
                       "The price stays with the drink")
        let notes = app.descendants(matching: .any)["templateForm.notes"]
        app.scrollUntilHittable(notes)
        XCTAssertEqual(notes.value as? String, "e.g. From the shop on the corner", "and so do the notes")
        for _ in 0..<3 where !nameField.isHittable { app.dpScroll(by: -300) }

        saveForm(addingToName: " Bright")
        XCTAssertEqual(rows("logged at").count, 2, "History has the same drinks")
        XCTAssertFalse(rows("Bright").firstMatch.exists, "The drink keeps its name")
        assertAddDrinkLists("House Lager Bright")
    }

    func test_contextMenu_saveAsTemplate() throws {
        openHistory()
        lager.press(forDuration: 1.2)
        let action = app.buttons["Save as Template"]
        XCTAssertTrue(action.waitForExistence(timeout: 5))
        XCTAssertLessThan(app.buttons["Log Again"].frame.minY, action.frame.minY, "After Log Again")
        XCTAssertLessThan(action.frame.minY, app.buttons["Delete"].frame.minY, "and before Delete")
        action.tap()
        assertFormShowsTheLager()
        saveForm(addingToName: " Bright")
        assertAddDrinkLists("House Lager Bright")
    }

    func test_searchResult_saveAsTemplate() throws {
        openHistory()
        app.historySearchField.tapWhenHittable()
        app.historySearchField.typeText("house")
        XCTAssertTrue(app.historySearchResults.waitForExistence(timeout: 5))
        lager.swipeRight()
        swipeTemplate.tapWhenHittable()
        assertFormShowsTheLager()
        saveForm(addingToName: " Bright")
        XCTAssertTrue(app.historySearchResults.exists, "The search stays open")
        XCTAssertEqual(app.historySearchField.value as? String, "house")
        assertAddDrinkLists("House Lager Bright")
    }

    func test_calendarDay_saveAsTemplate() throws {
        openHistory()
        app.historySegmentButton("Calendar").tapWhenHittable()
        XCTAssertTrue(app.historyCalendar.waitForExistence(timeout: 10))
        XCTAssertTrue(lager.waitForExistence(timeout: 5))
        for _ in 0..<4 where !lager.isHittable || lager.frame.maxY > app.windows.firstMatch.frame.maxY - 120 {
            app.dpScroll(by: 150)
        }
        lager.swipeRight()
        swipeTemplate.tapWhenHittable()
        assertFormShowsTheLager()
        saveForm(addingToName: " Bright")
        assertAddDrinkLists("House Lager Bright")
    }

    func test_unnamedDrink_saveIsDisabledUntilNamed() throws {
        openHistory()
        rows("4.5").firstMatch.swipeRight()
        swipeTemplate.tapWhenHittable()
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["templateForm.type"].value as? String, "Cider")
        XCTAssertFalse(save.isEnabled, "A template needs a name")
        saveForm(addingToName: "Orchard")
        assertAddDrinkLists("Orchard")
    }

    // MARK: - Another time zone

    func test_openFormFromTheList_staysOverAChangeOfTheTimeZone() throws {
        openHistoryBeforeAFlight()
        assertFormSurvivesTheFlight()
    }

    func test_openFormFromASearchResult_staysOverAChangeOfTheTimeZone() throws {
        openHistoryBeforeAFlight()
        app.historySearchField.tapWhenHittable()
        app.historySearchField.typeText("house")
        XCTAssertTrue(app.historySearchResults.waitForExistence(timeout: 5))
        assertFormSurvivesTheFlight()
    }

    // MARK: - Edit Drink

    func test_editDrink_passesUnsavedValues_andTheDrinkStaysUnsaved() throws {
        openHistory()
        lager.tapWhenHittable()
        XCTAssertTrue(editBar.waitForExistence(timeout: 5))
        XCTAssertEqual(editTemplate.label, "Save as Template")
        XCTAssertTrue(editTemplate.isEnabled, "Available without changes")
        XCTAssertLessThan(editTemplate.frame.maxX, app.buttons["drinkForm.confirm"].firstMatch.frame.minX,
                          "Left of the confirm button")

        app.pickerWheels.element(boundBy: 0).adjust(toPickerWheelValue: "Can · 330 ml")
        let name = app.textFields["Custom Name"]
        name.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        name.typeText(" Dark")
        XCTAssertTrue(app.keyboards.firstMatch.exists, "The keyboard is still open")
        editTemplate.tapWhenHittable()
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "The sheet gets the whole screen")
        XCTAssertEqual(nameField.value as? String, "House Lager Dark", "The form has the name on the screen")
        XCTAssertEqual(formWheel(0), "Can · 330 ml")
        saveForm(addingToName: "")

        XCTAssertEqual(name.value as? String, "House Lager Dark", "The edits are still there")
        XCTAssertFalse(app.keyboards.firstMatch.exists, "The keyboard stays closed")
        app.buttons["editDrink.guardedBack"].firstMatch.tapWhenHittable()
        XCTAssertTrue(app.discardChangesButton.waitForExistence(timeout: 5), "and still unsaved")
        app.discardChangesButton.tapWhenHittable()
        XCTAssertTrue(editBar.waitForNonExistence(timeout: 5))
        XCTAssertTrue(lager.waitForExistence(timeout: 5))
        XCTAssertFalse(rows("Dark").firstMatch.exists, "The drink keeps its name")
        XCTAssertTrue(lager.label.contains("500"), "and its volume, got '\(lager.label)'")
        assertAddDrinkLists("House Lager Dark")
    }

    func test_editDrink_withoutChanges_theTemplateDoesNotMarkTheDrinkAsChanged() throws {
        openHistory()
        lager.tapWhenHittable()
        editTemplate.tapWhenHittable()
        assertFormShowsTheLager()
        app.buttons["templateForm.cancel"].firstMatch.tapWhenHittable()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5), "Nothing was changed in the form, so it closes at once")
        XCTAssertFalse(app.buttons["editDrink.guardedBack"].exists)
        editBar.buttons["BackButton"].tapWhenHittable()
        XCTAssertTrue(editBar.waitForNonExistence(timeout: 5))
    }

    /// The dataset has a cocktail with the icon of vodka.
    func test_editDrink_showsTheStoredIcon_andTheTemplateGetsIt() throws {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_dataset", "yourdrinkshistory",
        ]
        app.launch()
        app.dpTab("History").tapWhenHittable(timeout: 10)
        app.historySearchField.tapWhenHittable()
        app.historySearchField.typeText("gin")
        rows("Gin & Tonic").firstMatch.tapWhenHittable()
        let type = app.buttons["editDrink.typeRow"]
        XCTAssertTrue(type.waitForExistence(timeout: 5))
        XCTAssertTrue(type.label.contains("🍸 Cocktail"), "got '\(type.label)'")

        editTemplate.tapWhenHittable()
        XCTAssertTrue(form.waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["templateForm.icon"].value as? String, "Martini glass")
        app.buttons["templateForm.cancel"].firstMatch.tapWhenHittable()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5))

        type.tapWhenHittable()
        app.buttons["addDrink.type.wine"].tapWhenHittable()
        XCTAssertTrue(editBar.waitForExistence(timeout: 5))
        XCTAssertTrue(type.label.contains("🍷 Wine"), "Another type brings its icon, got '\(type.label)'")
    }

    // MARK: - Helpers

    private var form: XCUIElement { app.navigationBars["New Template"] }
    private var editBar: XCUIElement { app.navigationBars["Edit Drink"] }
    private var save: XCUIElement { app.buttons["templateForm.save"].firstMatch }
    private var nameField: XCUIElement { app.textFields["templateForm.name"] }
    private var swipeTemplate: XCUIElement { app.buttons["history.row.template"] }
    private var editTemplate: XCUIElement { app.buttons["editDrink.template"].firstMatch }

    private func rows(_ text: String) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS 'logged at'", text))
    }

    private var lager: XCUIElement { rows("House Lager").firstMatch }

    private func openHistory() {
        app = .dpDrinkList()
        app.dpTab("History").tapWhenHittable(timeout: 10)
        XCTAssertTrue(lager.waitForExistence(timeout: 10))
    }

    /// The app changes the zone when it comes back from the background. The date in Honolulu is always the
    /// one before the date in Kiritimati.
    private func openHistoryBeforeAFlight() {
        app = XCUIApplication.dpMake()
        app.launchEnvironment["TZ"] = "Pacific/Kiritimati"
        app.launchArguments += [
            "-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_unit", "metric",
            "-dp_uitest_dataset", "templates", "-dp_uitest_switch_zone", "Pacific/Honolulu",
        ]
        app.launch()
        app.dpTab("History").tapWhenHittable(timeout: 10)
        XCTAssertTrue(lager.waitForExistence(timeout: 10))
    }

    private func assertFormSurvivesTheFlight(file: StaticString = #filePath, line: UInt = #line) {
        let header = app.descendants(matching: .any).matching(identifier: "history.dayHeader").firstMatch
        XCTAssertTrue(header.label.hasPrefix("Today"), "got '\(header.label)'", file: file, line: line)
        lager.swipeRight()
        swipeTemplate.tapWhenHittable(file: file, line: line)
        XCTAssertTrue(form.waitForExistence(timeout: 5), file: file, line: line)
        nameField.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        nameField.typeText(" Bright\n")

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10), file: file, line: line)
        app.activate()
        XCTAssertFalse(form.waitForNonExistence(timeout: 4), "The form stays open", file: file, line: line)
        XCTAssertEqual(nameField.value as? String, "House Lager Bright", "with its text", file: file, line: line)
        saveForm(addingToName: "")
        XCTAssertFalse(header.label.hasPrefix("Today"), "The zone changed, got '\(header.label)'",
                       file: file, line: line)
        assertAddDrinkLists("House Lager Bright", file: file, line: line)
    }

    /// The wheels of the form. Edit Drink below the sheet has wheels too.
    private func formWheel(_ index: Int) -> String? {
        app.collectionViews.containing(.textField, identifier: "templateForm.name").firstMatch
            .pickerWheels.element(boundBy: index).value as? String
    }

    private func assertFormShowsTheLager(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(form.waitForExistence(timeout: 5), "The form opens", file: file, line: line)
        XCTAssertEqual(nameField.value as? String, "House Lager", file: file, line: line)
        XCTAssertEqual(app.buttons["templateForm.type"].value as? String, "Beer", file: file, line: line)
        XCTAssertEqual(formWheel(0)?.contains("500 ml"), true, "got \(formWheel(0) ?? "nothing")",
                       file: file, line: line)
        XCTAssertEqual(formWheel(1), "5.0%", file: file, line: line)
    }

    private func saveForm(addingToName text: String) {
        if !text.isEmpty {
            nameField.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
            nameField.typeText(text + "\n")
        }
        save.tapWhenHittable()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5), "Save closes the form")
    }

    private func assertAddDrinkLists(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        if app.historySearchResults.exists {
            // The search covers the bar with the Add Drink button; another tab has one too.
            app.dpTab(UITestTabs.today).tapWhenHittable()
        }
        app.buttons["addDrink.button"].firstMatch.tapWhenHittable(file: file, line: line)
        let row = app.buttons.matching(identifier: "addDrink.templateRow")
            .matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Add Drink lists the template", file: file, line: line)
    }
}
