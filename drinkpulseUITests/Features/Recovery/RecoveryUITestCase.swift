import XCTest

/// Launch and queries that the UI tests of recovered data share. It has no tests of its own.
@MainActor
class RecoveryUITestCase: XCTestCase {
    /// The synthetic copies that `-dp_uitest_recovery` writes into a temporary folder.
    enum Scenario: String {
        case readable, unreadable, several, handled, empty
    }

    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func launch(_ scenario: Scenario, extraArguments: [String] = []) {
        app = XCUIApplication.dpMake()
        app.launchArguments += extraArguments + [
            "-dp_uitest", "YES", "-dp_onboarding_done", "YES", "-dp_uitest_recovery", scenario.rawValue,
        ]
        app.launch()
    }

    func openTab(_ name: String) {
        let tab = app.dpTab(name)
        XCTAssertTrue(tab.waitForExistence(timeout: 15), "\(name) tab should exist")
        tab.tap()
    }

    /// Leaves the top screen of recovered data; `title` is the screen under it.
    func goBack(to title: String) {
        app.navigationBars["Recovered Data"].buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5), "Back leads to \(title)")
    }

    func value(_ identifier: String) -> String? {
        let row = app.descendants(matching: .any)[identifier].firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "\(identifier) should be on the screen")
        return row.value as? String
    }

    @discardableResult
    func scrolledTo(_ identifier: String) -> XCUIElement {
        let element = app.descendants(matching: .any)[identifier].firstMatch
        for _ in 0..<8 where !(element.exists && element.isHittable) { app.swipeUp() }
        XCTAssertTrue(element.isHittable, "\(identifier) should be reachable by scrolling")
        return element
    }
}
