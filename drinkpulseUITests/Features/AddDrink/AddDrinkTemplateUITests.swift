import XCTest

/// Add Drink step 2 opened from a template, and its switch "Save as Template" (plan 0057). The dataset
/// `templates` has House Lager (beer) and Cellar Red (wine, 175 ml, 13.5 %, 7.5 EUR, "Cellar"), and two
/// drinks of today: one House Lager and an unnamed cider. The profile has USD.
///
/// XCTest, not Swift Testing: FB25692723 (see "UI tests" in AGENTS.md).
@MainActor
final class AddDrinkTemplateUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchAddDrink(_ extraArguments: [String] = []) {
        app = .dpDrinkList(extraArguments)
        openAddDrink()
    }

    // MARK: - From a template

    func test_logFromATemplate_fillsPriceAndNotes_andHistoryShowsTheName() throws {
        launchAddDrink()
        openTemplate("Cellar Red", type: "Wine")
        XCTAssertEqual(nameField.value as? String, "Cellar Red")
        assertPriceAndNotes("7.5", "EUR", "Cellar")
        confirm()

        app.openTab("History")
        let row = historyRow("Cellar Red")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "History shows the drink under the template's name")
        row.tapWhenHittable()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForExistence(timeout: 5))
        assertPriceAndNotes("7.5", "EUR", "Cellar")
    }

    func test_changeOnTheForm_doesNotChangeTheTemplate() throws {
        launchAddDrink()
        openTemplate("Cellar Red", type: "Wine")
        app.pickerWheels.element(boundBy: 1).adjust(toPickerWheelValue: "14.0%")
        type("9", at: priceField, replacing: "7.5")
        app.buttons["keyboard.hide"].firstMatch.tapWhenHittable()
        type(" door", at: notesField("Cellar"))
        app.buttons["keyboard.hide"].firstMatch.tapWhenHittable()
        assertPriceAndNotes("9", "EUR", "Cellar door")
        confirm()

        openAddDrink()
        let row = templateRow("Cellar Red")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(row.label.contains("13.5%"), "The template keeps its strength, got '\(row.label)'")
        openTemplate("Cellar Red", type: "Wine")
        assertPriceAndNotes("7.5", "EUR", "Cellar")
    }

    /// Neither the typed price may reach the template's form, nor may it be lost.
    func test_priceTypedForAType_isNotInTheTemplate_andClosingAsks() throws {
        launchAddDrink()
        openType("Beer")
        type("5", at: priceField)
        app.buttons["keyboard.hide"].firstMatch.tapWhenHittable()
        goBack(from: "Beer")

        openTemplate("Cellar Red", type: "Wine")
        assertPriceAndNotes("7.5", "EUR", "Cellar")
        app.swipeSheetDown(on: "Wine")
        XCTAssertFalse(app.navigationBars["Wine"].waitForNonExistence(timeout: 2), "A swipe down would lose the price")
        goBack(from: "Wine")

        app.addDrinkCancelButton.tapWhenHittable()
        XCTAssertTrue(app.discardChangesButton.waitForExistence(timeout: 5), "The price typed for Beer is not lost")
        app.cancelDiscardByTappingOutside()
        openType("Beer")
        app.scrollUntilHittable(priceField)
        XCTAssertEqual(priceField.value as? String, "5")
        XCTAssertEqual(app.buttons["Currency"].value as? String, "USD")
    }

    func test_priceAndNotesOfATemplate_doNotReachAnotherDrink() throws {
        launchAddDrink()
        openTemplate("Cellar Red", type: "Wine")
        goBack(from: "Wine")
        openType("Beer")
        assertPriceAndNotes(pricePlaceholder, "USD", notesPlaceholder)
        goBack(from: "Beer")
        app.closeAddDrink()
        XCTAssertFalse(app.discardChangesButton.exists, "Nothing was entered")
    }

    // MARK: - Save as Template

    func test_switch_disabledWithoutAName_thenSavesDrinkAndTemplate() throws {
        launchAddDrink()
        openType("Beer")
        app.scrollUntilHittable(saveSwitch)
        XCTAssertEqual(saveSwitch.label, "Save as Template")
        XCTAssertFalse(saveSwitch.isEnabled, "A template needs a name")
        XCTAssertTrue(app.staticTexts["Enter a name to save this drink as a template."].exists)
        goBack(from: "Beer")

        openType("Beer")
        app.typeCustomName("Porch Beer")
        turnOnSwitch()
        XCTAssertTrue(app.staticTexts[
            "Saves this drink to My Templates too. Price and notes are not included."].exists)
        confirm()

        openAddDrink()
        XCTAssertTrue(templateRow("Porch Beer").waitForExistence(timeout: 5), "Add Drink lists the new template")
        app.closeAddDrink()
        app.openTab("History")
        XCTAssertTrue(historyRow("Porch Beer").waitForExistence(timeout: 10), "The drink is logged too")
    }

    /// The drink is logged once, whatever happens to its template.
    func test_switch_failedSave_tellsTheUser_andClosesAfterOK() throws {
        launchAddDrink(["-dp_uitest_template_save_failure", "YES"])
        openType("Beer")
        app.typeCustomName("Porch Beer")
        turnOnSwitch()
        app.buttons["drinkForm.confirm"].tapWhenHittable()

        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5), "The user is told")
        XCTAssertTrue(alert.staticTexts["Couldn't Save Template"].exists)
        XCTAssertTrue(alert.staticTexts[
            "The template may not have been saved. If it isn't in My Templates, "
                + "you can create it from this drink in History."].exists)
        XCTAssertFalse(app.navigationBars["Beer"].waitForNonExistence(timeout: 2), "The form waits for OK")
        XCTAssertFalse(app.buttons["drinkForm.confirm"].isHittable, "A second drink is out of reach")
        attach("template-save-failed")
        alert.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Beer"].waitForNonExistence(timeout: 5), "OK closes the sheet")
        XCTAssertFalse(app.discardChangesButton.exists, "and asks nothing")

        app.openTab("History")
        XCTAssertTrue(historyRow("Porch Beer").waitForExistence(timeout: 10), "The drink is logged")
        XCTAssertEqual(historyRows("Porch Beer").count, 1, "once")
    }

    func test_switch_isOffAgainOnAnotherForm() throws {
        launchAddDrink()
        openType("Beer")
        app.typeCustomName("Porch Beer")
        turnOnSwitch()
        goBack(from: "Beer")
        openType("Beer")
        app.scrollUntilHittable(saveSwitch)
        XCTAssertEqual(saveSwitch.value as? String, "1", "The same form keeps it")
        goBack(from: "Beer")
        openType("Wine")
        app.scrollUntilHittable(saveSwitch)
        XCTAssertTrue(saveSwitch.isEnabled, "The name follows")
        XCTAssertEqual(saveSwitch.value as? String, "0")
    }

    func test_switch_notShownForATemplate() throws {
        launchAddDrink()
        openTemplate("Cellar Red", type: "Wine")
        for _ in 0..<4 { app.swipeUp() }
        XCTAssertTrue(app.buttons["Currency"].exists, "The end of the form")
        XCTAssertFalse(saveSwitch.exists)
        goBack(from: "Wine")

        app.buttons["addDrink.recentRow"].firstMatch.tapWhenHittable()
        XCTAssertTrue(app.navigationBars["Cider"].waitForExistence(timeout: 5))
        app.scrollUntilHittable(saveSwitch)
        XCTAssertTrue(saveSwitch.exists, "A past drink can become a template")
    }

    func test_closingCreatesNeither() throws {
        launchAddDrink()
        openType("Beer")
        app.typeCustomName("Porch Beer")
        turnOnSwitch()
        goBack(from: "Beer")
        app.addDrinkCancelButton.tapWhenHittable()
        app.discardChangesButton.tapWhenHittable()
        XCTAssertTrue(listBar.waitForNonExistence(timeout: 5))

        openAddDrink()
        XCTAssertTrue(templateRow("House Lager").waitForExistence(timeout: 5))
        XCTAssertFalse(templateRow("Porch Beer").exists)
        app.closeAddDrink()
        app.openTab("History")
        XCTAssertTrue(historyRow("House Lager").waitForExistence(timeout: 10))
        XCTAssertFalse(historyRow("Porch Beer").exists)
    }

    // MARK: - Helpers

    private var listBar: XCUIElement { app.navigationBars["Add Drink"] }
    private var nameField: XCUIElement { app.textFields["Custom Name"] }
    /// By its placeholder, which is also the value of an empty field.
    private var priceField: XCUIElement { app.textFields[pricePlaceholder] }
    /// By its value, or by the placeholder when it is empty: a filled field with several lines does not
    /// report its placeholder.
    private func notesField(_ text: String) -> XCUIElement {
        app.textFields.matching(NSPredicate(format: "value == %@ OR placeholderValue == %@", text, text)).firstMatch
    }
    private let pricePlaceholder = "Price (optional)"
    private let notesPlaceholder = "e.g. Friday pub night with Anna"
    private var saveSwitch: XCUIElement { app.switches["drinkForm.saveAsTemplate"].firstMatch }

    private func templateRow(_ name: String) -> XCUIElement {
        app.buttons.matching(identifier: "addDrink.templateRow")
            .matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func historyRow(_ name: String) -> XCUIElement { historyRows(name).firstMatch }

    private func historyRows(_ name: String) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS 'logged at'", name))
    }

    private func attach(_ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }

    private func openAddDrink() {
        app.buttons["addDrink.button"].firstMatch.tapWhenHittable(timeout: 10)
        XCTAssertTrue(listBar.waitForExistence(timeout: 10))
    }

    private func openTemplate(_ name: String, type: String) {
        templateRow(name).tapWhenHittable()
        XCTAssertTrue(app.navigationBars[type].waitForExistence(timeout: 5))
    }

    private func openType(_ type: String) {
        app.buttons["addDrink.type.\(type.lowercased())"].tapWhenHittable()
        XCTAssertTrue(app.navigationBars[type].waitForExistence(timeout: 5))
    }

    private func goBack(from type: String) {
        app.navigationBars[type].buttons["BackButton"].tapWhenHittable()
        XCTAssertTrue(app.navigationBars[type].waitForNonExistence(timeout: 5))
        XCTAssertTrue(listBar.waitForExistence(timeout: 5))
    }

    private func confirm() {
        app.buttons["drinkForm.confirm"].tapWhenHittable()
        XCTAssertTrue(app.buttons["drinkForm.confirm"].waitForNonExistence(timeout: 5))
    }

    private func turnOnSwitch() {
        app.scrollUntilHittable(saveSwitch)
        XCTAssertTrue(saveSwitch.isEnabled)
        tapSwitch(saveSwitch)
        XCTAssertTrue(saveSwitch.waitUntilValue("1"))
    }

    /// Types at the end of the field, after deleting `old`.
    private func type(_ text: String, at field: XCUIElement, replacing old: String = "") {
        app.scrollUntilHittable(field)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: old.count) + text)
    }

    private func assertPriceAndNotes(
        _ price: String, _ currency: String, _ notes: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        app.scrollUntilHittable(priceField)
        XCTAssertTrue(priceField.waitUntilValue(price), "price: \(priceField.value ?? "nothing")", file: file, line: line)
        XCTAssertEqual(app.buttons["Currency"].value as? String, currency, file: file, line: line)
        XCTAssertTrue(notesField(notes).exists, "notes: \(notes)", file: file, line: line)
    }
}
