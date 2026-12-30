import XCTest

/// What the UI tests of Drink List and of the template form share. The dataset `templates` has the
/// visible House Lager (500 ml, 5 %) and Cellar Red, the hidden Zubr, and two drinks of today.
@MainActor
extension XCUIApplication {
    static func dpDrinkList(_ extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_uitest_unit", "metric",
            "-dp_uitest_dataset", "templates",
        ] + extraArguments
        app.launch()
        return app
    }

    func openDrinkList(file: StaticString = #filePath, line: UInt = #line) {
        tabBars.buttons["Settings"].tapWhenHittable(timeout: 10, file: file, line: line)
        let row = buttons["settings.drinkList"]
        scrollUntilHittable(row)
        row.tapWhenHittable(file: file, line: line)
        XCTAssertTrue(navigationBars["Drink List"].waitForExistence(timeout: 5), file: file, line: line)
    }

    /// Leaves Drink List, which hides the tab bar, and opens another tab.
    func openTab(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        let back = navigationBars["Drink List"].buttons["BackButton"]
        if back.exists { back.tapWhenHittable(file: file, line: line) }
        tabBars.buttons[title].tapWhenHittable(file: file, line: line)
    }

    /// From Drink List back to Today and into the Add Drink sheet.
    func openAddDrinkFromSettings(file: StaticString = #filePath, line: UInt = #line) {
        openTab(UITestTabs.today, file: file, line: line)
        buttons["addDrink.button"].firstMatch.tapWhenHittable(file: file, line: line)
        XCTAssertTrue(navigationBars["Add Drink"].waitForExistence(timeout: 5), file: file, line: line)
    }

    func closeAddDrink() {
        addDrinkCancelButton.tapWhenHittable()
        XCTAssertTrue(navigationBars["Add Drink"].waitForNonExistence(timeout: 5))
    }

    /// The row of a template in Drink List. The labels of the row and of its switch both hold the name.
    func templateRow(_ name: String) -> XCUIElement {
        buttons.matching(identifier: "drinkList.template")
            .matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    func templateSwitch(_ name: String) -> XCUIElement {
        switches.matching(identifier: "drinkList.template.switch")
            .matching(NSPredicate(format: "label ENDSWITH %@", name)).firstMatch
    }

    /// Drags in small steps from the bottom of the screen, clear of the serving wheels, and stops
    /// between the bars. A form loads its rows lazily.
    func scrollUntilHittable(_ element: XCUIElement, maxDrags: Int = 12) {
        let window = windows.firstMatch.frame
        func isClear() -> Bool {
            element.exists && element.isHittable && element.frame.maxY < window.maxY - 110
        }
        for _ in 0..<maxDrags where !isClear() {
            let start = coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.86))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -300)),
                        withVelocity: .default, thenHoldForDuration: 0.2)
        }
    }
}

@MainActor
extension XCUIElement {
    func waitForSwitchValue(_ value: String, timeout: TimeInterval = 5) -> Bool {
        let expectation = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in self.value as? String == value }, object: nil)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }
}
