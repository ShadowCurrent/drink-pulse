import XCTest

/// Edit Drink shows and keeps a count that its wheel does not offer. The sample DrinkControl file
/// (`-dp_uitest_sample_csv`) holds a 150 ml wine logged 25 times, imported here through Settings.
@MainActor
final class EditCountIntegrityUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_importedCount_isShown_andKeptByAnotherEdit() throws {
        launchAndImport()
        openWine()
        XCTAssertEqual(countWheel.value as? String, "25×", "The wheel should show the imported count")

        let name = app.textFields["Custom Name"]
        name.tap()
        name.typeText("Imported")
        save()

        XCTAssertTrue(wineRow.label.contains("Imported"), "The name should be saved, got '\(wineRow.label)'")
        openWine()
        XCTAssertEqual(countWheel.value as? String, "25×", "Editing only the name must keep the count")
    }

    func test_importedCount_staysAnOption_andTwentyCanBePicked() throws {
        launchAndImport()
        openWine()
        countWheel.adjust(toPickerWheelValue: "20×")
        XCTAssertEqual(countWheel.value as? String, "20×", "The wheel should offer up to 20")
        countWheel.adjust(toPickerWheelValue: "25×")
        XCTAssertEqual(countWheel.value as? String, "25×", "The imported count should stay an option")
        countWheel.adjust(toPickerWheelValue: "20×")
        save()

        openWine()
        XCTAssertEqual(countWheel.value as? String, "20×", "The picked count should be saved")
    }

    func test_importedCount_atAX5_isTheValueOfTheAmountRow() throws {
        launchAndImport(extraArguments: ["-UIPreferredContentSizeCategoryName", AuditLaunch.ax5Category])
        openWine()
        let amount = app.buttons["Amount"]
        scrollTo(amount)
        XCTAssertEqual(amount.value as? String, "25×", "The row should show the imported count")
    }

    // MARK: - Helpers

    private var editBar: XCUIElement { app.navigationBars["Edit Drink"] }
    private var countWheel: XCUIElement { app.pickerWheels.element(boundBy: 2) }
    private var wineRow: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "150 ml")).firstMatch
    }

    private func launchAndImport(extraArguments: [String] = []) {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_unit", "metric",
            "-dp_uitest_sample_csv", "YES",
        ] + extraArguments
        app.launch()
        openTab("Settings")
        let importRow = app.buttons["Import from DrinkControl"]
        scrollTo(importRow)
        importRow.tap()
        let confirmation = app.alerts["Import from DrinkControl"]
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        confirmation.buttons["Import"].tap()
        let result = app.alerts["Import complete"]
        XCTAssertTrue(result.waitForExistence(timeout: 5))
        result.buttons["OK"].tap()
        XCTAssertTrue(result.waitForNonExistence(timeout: 5))
        openTab("History")
    }

    private func openTab(_ name: String) {
        let tab = app.dpTab(name)
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "\(name) tab should exist")
        tab.tap()
    }

    private func openWine() {
        XCTAssertTrue(app.dpTab("History").waitForExistence(timeout: 5))
        scrollTo(wineRow)
        wineRow.tap()
        XCTAssertTrue(editBar.waitForExistence(timeout: 5), "Tapping a row opens Edit Drink")
    }

    private func save() {
        app.buttons["drinkForm.confirm"].tap()
        XCTAssertTrue(editBar.waitForNonExistence(timeout: 5), "Saving pops back to History")
        XCTAssertTrue(wineRow.waitForExistence(timeout: 5), "The drink should stay in History")
    }

    private func scrollTo(_ element: XCUIElement) {
        _ = element.waitForExistence(timeout: 3)
        for _ in 0..<10 where !(element.exists && element.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(element.isHittable, "\(element) should be reachable")
    }
}
