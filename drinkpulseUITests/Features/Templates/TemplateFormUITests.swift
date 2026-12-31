import XCTest

/// The template form, opened from Settings > Drink List.
///
/// XCTest, not Swift Testing: FB25692723 (see "UI tests" in AGENTS.md).
@MainActor
final class TemplateFormUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchDrinkList() {
        app = .dpDrinkList()
        app.openDrinkList()
    }

    func test_newTemplate_saveNeedsAName_thenAddDrinkListsIt() throws {
        openNewForm()
        XCTAssertFalse(save.isEnabled, "A template needs a name")
        pickType("wine")
        XCTAssertEqual(app.buttons["templateForm.type"].value as? String, "Wine")
        XCTAssertEqual(app.buttons["templateForm.icon"].value as? String, "Wine glass", "The icon follows the type")
        XCTAssertEqual(app.pickerWheels.count, 2, "Volume and strength, no count")
        pickIcon("Cherries")
        typeName("Porch Wine")
        XCTAssertTrue(save.isEnabled)
        save.tap()
        XCTAssertTrue(newBar.waitForNonExistence(timeout: 5), "Save closes the form")
        XCTAssertTrue(app.templateRow("Porch Wine").waitForExistence(timeout: 5), "Drink List has the new template")

        app.openAddDrinkFromSettings()
        let row = app.buttons.matching(identifier: "addDrink.templateRow")
            .matching(NSPredicate(format: "label BEGINSWITH 'Porch Wine'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Add Drink lists the new template")
    }

    /// The 5 % that the form filled in for Beer must not become the strength of a vodka.
    func test_zeroCapsule_afterATypeChange_bringsBackTheDefaultOfTheNewType() throws {
        openNewForm()
        let zero = app.buttons["drinkForm.zero"]
        let strength = app.pickerWheels.element(boundBy: 1)
        app.scrollUntilHittable(zero)
        zero.tapWhenHittable()
        XCTAssertTrue(strength.waitUntilValue("0.0%"))
        pickType("vodka")
        XCTAssertTrue(strength.waitUntilValue("0.0%"), "The type change keeps 0 %")
        zero.tapWhenHittable()
        XCTAssertTrue(strength.waitUntilValue("37.5%"), "got \(strength.value ?? "nothing")")
    }

    /// The drink was logged from the template and is linked to it.
    func test_editTemplate_changesTheRow_andNotTheLoggedDrink() throws {
        launchDrinkList()
        openForm("House Lager")
        XCTAssertEqual(nameField.value as? String, "House Lager")
        app.pickerWheels.element(boundBy: 0).adjust(toPickerWheelValue: "Can · 330 ml")
        typeName(" Bright")
        save.tap()
        XCTAssertTrue(editBar.waitForNonExistence(timeout: 5))
        let row = app.templateRow("House Lager Bright")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "The row shows the new name")
        XCTAssertTrue(row.label.contains("330"), "and the new volume, got '\(row.label)'")

        assertHistoryShowsTheLoggedLager()
        XCTAssertFalse(historyRow("Bright").exists)
    }

    func test_deleteTemplate_asks_andKeepsTheDrink() throws {
        launchDrinkList()
        openForm("House Lager")
        let delete = app.buttons["templateForm.delete"]
        app.scrollUntilHittable(delete)
        delete.tapWhenHittable()
        XCTAssertTrue(app.staticTexts["Delete This Template?"].waitForExistence(timeout: 5), "Delete asks first")
        app.buttons["templateForm.delete.confirm"].firstMatch.tapWhenHittable()
        XCTAssertTrue(editBar.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.templateRow("House Lager").waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.templateRow("Cellar Red").exists, "Only this template is gone")

        assertHistoryShowsTheLoggedLager()
    }

    func test_cancelWithChanges_asks_withoutChangesCloses() throws {
        openNewForm()
        cancel.tapWhenHittable()
        XCTAssertTrue(newBar.waitForNonExistence(timeout: 5), "Nothing to lose, so the form closes at once")

        app.buttons["drinkList.add"].tapWhenHittable()
        XCTAssertTrue(newBar.waitForExistence(timeout: 5))
        typeName("Porch Wine")
        app.swipeSheetDown(on: "New Template")
        XCTAssertFalse(newBar.waitForNonExistence(timeout: 2), "With changes a swipe down does not close the form")
        app.buttons["templateForm.type"].tapWhenHittable()
        XCTAssertTrue(app.navigationBars["Change Type"].waitForExistence(timeout: 5))
        app.swipeSheetDown(on: "Change Type")
        XCTAssertFalse(app.navigationBars["Change Type"].waitForNonExistence(timeout: 2), "nor on the type list")
        app.navigationBars["Change Type"].buttons["BackButton"].tapWhenHittable()

        cancel.tapWhenHittable()
        XCTAssertTrue(app.discardChangesButton.waitForExistence(timeout: 5), "Unsaved changes ask first")
        XCTAssertTrue(app.staticTexts["Discard Your Changes?"].exists, "with the title of Edit Drink")
        XCTAssertTrue(app.staticTexts["The changes to this template haven’t been saved."].exists)
        app.cancelDiscardByTappingOutside()
        XCTAssertEqual(nameField.value as? String, "Porch Wine")
        cancel.tapWhenHittable()
        app.discardChangesButton.tapWhenHittable()
        XCTAssertTrue(newBar.waitForNonExistence(timeout: 5))
        XCTAssertFalse(app.templateRow("Porch Wine").exists)
    }

    func test_doubleTapOnSave_createsOneTemplate() throws {
        openNewForm()
        typeName("Porch Wine")
        save.doubleTap()
        XCTAssertTrue(newBar.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.templateRow("Porch Wine").waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "drinkList.template").count, 4, "Three seeded and one new")
        XCTAssertFalse(app.alerts.firstMatch.exists)
    }

    // MARK: - Helpers

    private var newBar: XCUIElement { app.navigationBars["New Template"] }
    private var editBar: XCUIElement { app.navigationBars["Edit Template"] }
    private var save: XCUIElement { app.buttons["templateForm.save"].firstMatch }
    private var cancel: XCUIElement { app.buttons["templateForm.cancel"].firstMatch }
    /// A text field, or a text view at the accessibility sizes.
    private var nameField: XCUIElement { app.textFields["templateForm.name"] }

    private func openNewForm() {
        launchDrinkList()
        app.scrollUntilHittable(app.buttons["drinkList.add"])
        app.buttons["drinkList.add"].tapWhenHittable()
        XCTAssertTrue(newBar.waitForExistence(timeout: 5))
    }

    private func openForm(_ name: String) {
        app.scrollUntilHittable(app.templateRow(name))
        app.templateRow(name).tapWhenHittable()
        XCTAssertTrue(editBar.waitForExistence(timeout: 5))
    }

    /// Types at the end of the name.
    private func typeName(_ text: String) {
        nameField.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        nameField.typeText(text + "\n")
    }

    private func pickType(_ type: String) {
        app.buttons["templateForm.type"].tapWhenHittable()
        app.buttons["addDrink.type.\(type)"].tapWhenHittable()
        XCTAssertTrue(app.buttons["templateForm.type"].waitForExistence(timeout: 5), "A tap goes back to the form")
    }

    private func pickIcon(_ name: String) {
        app.buttons["templateForm.icon"].tapWhenHittable()
        app.buttons.matching(identifier: "templateForm.icon.option")[name].tapWhenHittable()
        XCTAssertTrue(app.buttons["templateForm.icon"].waitForExistence(timeout: 5), "A tap goes back to the form")
        XCTAssertEqual(app.buttons["templateForm.icon"].value as? String, name)
    }

    private func historyRow(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS 'logged at'", name)).firstMatch
    }

    private func assertHistoryShowsTheLoggedLager() {
        app.openTab("History")
        let row = historyRow("House Lager")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "The logged drink keeps its name")
        XCTAssertTrue(row.label.contains("500"), "and its volume, got '\(row.label)'")
    }
}
