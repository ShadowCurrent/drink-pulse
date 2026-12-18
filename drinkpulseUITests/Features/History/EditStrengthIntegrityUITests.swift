import XCTest

/// Edit Drink never rewrites a value the user did not change. "Pils" in the `historysearch`
/// dataset is a 440 ml beer at 5.25 %: off both strength grids, and a volume Wine does not have.
@MainActor
final class EditStrengthIntegrityUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_editOnlyTheNote_keepsTheExactStrength() throws {
        launchAndOpenPils()
        XCTAssertEqual(strengthWheel.value as? String, "5.25%",
                       "The exact stored strength should be selected at the start")

        let note = scrollToField(containing: "note 3")
        note.tap()
        app.typeText("edited")
        save()

        XCTAssertTrue(pilsRow.label.contains("5.25 percent ABV"),
                      "Editing only the note must not change the strength, got '\(pilsRow.label)'")
        pilsRow.tap()
        XCTAssertTrue(editBar.waitForExistence(timeout: 5))
        _ = scrollToField(containing: "edited")
    }

    func test_changeType_keepsVolumeAndStrength() throws {
        launchAndOpenPils()
        app.buttons["editDrink.typeRow"].tap()
        let wine = app.buttons["addDrink.type.wine"]
        XCTAssertTrue(wine.waitForExistence(timeout: 5), "The type list should offer Wine")
        wine.tap()

        XCTAssertTrue(editBar.waitForExistence(timeout: 5), "Choosing a type returns to Edit")
        XCTAssertTrue(app.buttons["editDrink.typeRow"].label.contains("Wine"), "The type should change")
        XCTAssertEqual(app.pickerWheels.element(boundBy: 0).value as? String, "Current · 440 ml",
                       "A volume Wine does not have stays selected as Current")
        XCTAssertEqual(strengthWheel.value as? String, "5.25%", "The strength should stay")
        save()

        for part in ["Pils", "440 ml", "5.25 percent ABV"] {
            XCTAssertTrue(pilsRow.label.contains(part), "'\(pilsRow.label)' should keep '\(part)'")
        }
    }

    // MARK: - Helpers

    private var editBar: XCUIElement { app.navigationBars["Edit Drink"] }
    private var strengthWheel: XCUIElement { app.pickerWheels.element(boundBy: 1) }
    private var pilsRow: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Pils")).firstMatch
    }

    private func launchAndOpenPils() {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
            "-dp_uitest_dataset", "historysearch",
        ]
        app.launch()
        let tab = app.dpTab("History")
        XCTAssertTrue(tab.waitForExistence(timeout: 10))
        tab.tap()
        XCTAssertTrue(pilsRow.waitForExistence(timeout: 10), "The seeded Pils should be listed")
        for _ in 0..<4 where !pilsRow.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(pilsRow.label.contains("5.25 percent ABV"),
                      "History should show the full strength, got '\(pilsRow.label)'")
        pilsRow.tap()
        XCTAssertTrue(editBar.waitForExistence(timeout: 5), "Tapping a row opens Edit Drink")
        XCTAssertTrue(strengthWheel.waitForExistence(timeout: 5))
    }

    private func save() {
        app.buttons["drinkForm.confirm"].tap()
        XCTAssertTrue(editBar.waitForNonExistence(timeout: 5), "Saving pops back to History")
        XCTAssertTrue(pilsRow.waitForExistence(timeout: 5), "The drink should stay in History")
    }

    /// The note is a vertical-axis text field: a text view or a text field, found by its value.
    private func scrollToField(containing text: String) -> XCUIElement {
        let field = app.descendants(matching: .any).matching(NSPredicate(
            format: "(elementType == %d OR elementType == %d) AND value CONTAINS %@",
            XCUIElement.ElementType.textView.rawValue, XCUIElement.ElementType.textField.rawValue, text
        )).firstMatch
        for _ in 0..<4 where !(field.exists && field.isHittable) { dragFormUp() }
        XCTAssertTrue(field.isHittable, "A field with '\(text)' should be reachable")
        return field
    }

    /// Starts low on the screen: a swipe from the centre turns the serving wheels instead.
    private func dragFormUp() {
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        start.press(forDuration: 0.05, thenDragTo: app.coordinate(
            withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)))
        usleep(800_000) // let the scroll settle before reading frames
    }
}
