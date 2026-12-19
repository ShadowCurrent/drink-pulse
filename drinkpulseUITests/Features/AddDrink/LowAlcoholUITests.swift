import XCTest

/// The "Low or No Alcohol" capsules in Add Drink and Edit Drink, and the History marker they lead
/// to (plan 0054).
@MainActor
final class LowAlcoholUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_logAnAlcoholFreeBeer_thenEditItBackToANormalStrength() {
        launch(dataset: "empty")
        openBeerForm()
        XCTAssertEqual(strengthWheel.value as? String, "5.0%", "Beer still starts at its default strength")
        XCTAssertFalse(zero.isSelected)
        XCTAssertFalse(low.isSelected)

        zero.tap()
        XCTAssertTrue(zero.wait(for: \.isSelected, toEqual: true, timeout: 5), "The tapped capsule is on")
        XCTAssertFalse(low.isSelected, "At most one capsule is on")
        XCTAssertEqual(zero.label, "0 percent, alcohol-free")
        XCTAssertTrue(strengthWheel.waitForValue("0.0%"))
        XCTAssertTrue(app.staticTexts["Doesn’t count as alcohol."].waitForExistence(timeout: 5))
        confirm(closing: "Beer")

        app.dpTab("History").tap()
        let marked = app.buttons["history.row.zero"]
        XCTAssertTrue(marked.waitForExistence(timeout: 10), "History marks the 0 % beer")
        XCTAssertTrue(marked.label.contains("0.0 percent ABV"), "The row speaks the strength: '\(marked.label)'")

        marked.tap()
        XCTAssertTrue(zero.waitForExistence(timeout: 10))
        XCTAssertTrue(zero.isSelected, "Edit Drink opens with the capsule of the stored strength")
        zero.tap()
        XCTAssertTrue(strengthWheel.waitForValue("5.0%"),
                      "Without an earlier strength a second tap sets the default of the type")
        XCTAssertFalse(zero.isSelected)
        confirm(closing: "Edit Drink")

        let normal = app.buttons.matching(NSPredicate(format: "label CONTAINS '5.0 percent ABV'")).firstMatch
        XCTAssertTrue(normal.waitForExistence(timeout: 10), "The new strength is saved")
        XCTAssertFalse(marked.exists, "The marker is gone")
    }

    func test_fineStrengthStep_wheelBelowHalfAPercent_switchesTheCapsuleOn() {
        launch(dataset: "empty")
        setStrengthStep("0.1%")
        app.dpTab(UITestTabs.today).tap()
        openBeerForm()

        zero.tap()
        XCTAssertTrue(strengthWheel.waitForValue("0.0%"))
        strengthWheel.adjust(toPickerWheelValue: "0.2%")

        XCTAssertTrue(low.wait(for: \.isSelected, toEqual: true, timeout: 5), "0.2 % switches the capsule on")
        XCTAssertFalse(zero.isSelected)
        XCTAssertEqual(strengthWheel.value as? String, "0.2%", "The strength stays as picked")
        XCTAssertTrue(app.staticTexts["Logged as 0.2%. Counts as alcohol."].waitForExistence(timeout: 5))

        low.tap()
        XCTAssertTrue(strengthWheel.waitForValue("5.0%"),
                      "A second tap brings back the strength from before the capsule")
    }

    /// "Pils" in the `historysearch` dataset has 5.25 %, which is on neither strength grid. A type
    /// change rebuilds the serving section, so the memory must live outside it.
    func test_typeChange_whileACapsuleIsOn_keepsTheEarlierStrength() {
        launch(dataset: "historysearch")
        app.dpTab("History").tap()
        let pils = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Pils'")).firstMatch
        XCTAssertTrue(pils.waitForExistence(timeout: 10))
        for _ in 0..<4 where !pils.isHittable { app.swipeUp(velocity: .slow) }
        pils.tap()
        XCTAssertTrue(strengthWheel.waitForExistence(timeout: 10))
        XCTAssertEqual(strengthWheel.value as? String, "5.25%")

        low.tap()
        XCTAssertTrue(app.staticTexts["Logged as 0.5%. Counts as alcohol."].waitForExistence(timeout: 5))
        app.buttons["editDrink.typeRow"].tap()
        let wine = app.buttons["addDrink.type.wine"]
        XCTAssertTrue(wine.waitForExistence(timeout: 5))
        wine.tap()

        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForExistence(timeout: 5))
        XCTAssertTrue(low.wait(for: \.isSelected, toEqual: true, timeout: 5), "The capsule stays on")
        low.tap()
        XCTAssertTrue(strengthWheel.waitForValue("5.25%"),
                      "The exact earlier strength comes back after the type change")
    }

    // MARK: - Helpers

    private var zero: XCUIElement { app.buttons["drinkForm.zero"] }
    private var low: XCUIElement { app.buttons["drinkForm.low"] }
    private var strengthWheel: XCUIElement { app.pickerWheels.element(boundBy: 1) }

    private func launch(dataset: String) {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES", "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric", "-dp_uitest_dataset", dataset,
        ]
        app.launch()
        XCTAssertTrue(app.dpTab("History").waitForExistence(timeout: 15))
    }

    private func openBeerForm() {
        let add = app.buttons["Add Drink"]
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        add.tap()
        let beer = app.buttons["addDrink.type.beer"]
        XCTAssertTrue(beer.waitForExistence(timeout: 10))
        beer.tap()
        XCTAssertTrue(strengthWheel.waitForExistence(timeout: 10))
    }

    private func confirm(closing title: String) {
        app.buttons["drinkForm.confirm"].tap()
        XCTAssertTrue(app.navigationBars[title].waitForNonExistence(timeout: 10), "Saving closes \(title)")
    }

    private func setStrengthStep(_ label: String) {
        app.dpTab("Settings").tap()
        let picker = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Strength Step'")).firstMatch
        for _ in 0..<6 where !(picker.exists && picker.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(picker.isHittable, "The Strength Step picker should be reachable")
        picker.tap()
        let option = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.tap()
    }
}

private extension XCUIElement {
    /// `value` is `Any?`, which `wait(for:toEqual:timeout:)` cannot compare.
    func waitForValue(_ text: String, timeout: TimeInterval = 5) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in self.value as? String == text }, object: nil)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
