import XCTest

/// The serving rows that replace the wheels at accessibility sizes (13-13, V1): each row opens an
/// option list, a tap picks the option and returns. Add Drink pushes inside a `NavigationStack`,
/// Edit Drink through History's UIKit navigation controller, so both hosts are driven.
@MainActor
final class DrinkServingRowsUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchAtAX5() -> XCUIApplication {
        let app = XCUIApplication.dpMake()
        app.launchArguments += AuditLaunch.arguments(
            onboarding: false, contentSizeCategory: AuditLaunch.ax5Category
        )
        app.launch()
        return app
    }

    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 where !(element.exists && element.isHittable) {
            app.swipeUp(velocity: .slow)
        }
    }

    /// Opens the row, picks the first option that is not the current one, and checks that the
    /// list closed and the row shows the picked option.
    private func pickAnotherOption(row label: String, backTo title: String, in app: XCUIApplication) {
        let row = app.buttons[label]
        scrollTo(row, in: app)
        XCTAssertTrue(row.isHittable, "\(label) row should be reachable at AX5")
        let before = row.value as? String ?? ""
        XCTAssertFalse(before.isEmpty, "\(label) row should expose its value")
        row.tap()

        XCTAssertTrue(app.navigationBars[label].waitForExistence(timeout: 10),
                      "\(label) option list should open")
        let other = app.collectionViews.firstMatch.buttons.matching(
            NSPredicate(format: "label != %@ AND selected == NO", before)
        ).firstMatch
        XCTAssertTrue(other.waitForExistence(timeout: 5), "Another \(label) option should exist")
        let picked = other.label
        other.tap()

        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 10),
                      "Picking an option should return to \(title)")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "\(label) row should be shown again")
        XCTAssertEqual(row.value as? String, picked, "\(label) row should show the picked option")
    }

    func test_editDrink_atAX5_servingRowsPickAnOption() {
        let app = launchAtAX5()
        let tab = app.tabBars.buttons["History"]
        XCTAssertTrue(tab.waitForExistence(timeout: 15), "History tab should exist")
        tab.tap()
        let event = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "logged at")).firstMatch
        XCTAssertTrue(event.waitForExistence(timeout: 10), "A seeded History row should exist")
        event.tap()
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForExistence(timeout: 10),
                      "Edit Drink should be shown")
        for label in ["Volume", "Strength", "Amount"] {
            pickAnotherOption(row: label, backTo: "Edit Drink", in: app)
        }
    }

    func test_addDrink_atAX5_servingRowsPickAnOption() {
        let app = launchAtAX5()
        let add = app.buttons["Add Drink"]
        XCTAssertTrue(add.waitForExistence(timeout: 15), "Add Drink button should exist")
        add.tap()
        let wine = app.buttons["addDrink.type.wine"]
        scrollTo(wine, in: app)
        XCTAssertTrue(wine.isHittable, "Wine row should be reachable")
        wine.tap()
        XCTAssertTrue(app.navigationBars["Wine"].waitForExistence(timeout: 10),
                      "Wine step 2 should be shown")
        for label in ["Volume", "Strength", "Amount"] {
            pickAnotherOption(row: label, backTo: "Wine", in: app)
        }
    }
}
