import XCTest

/// Settings > Drink List and its effect on the first screen of Add Drink.
///
/// XCTest, not Swift Testing: FB25692723 (see "UI tests" in AGENTS.md).
@MainActor
final class DrinkListUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_hideAType_addDrinkNoLongerListsIt_andShowItAgain() throws {
        app = .dpDrinkList()
        app.openDrinkList()
        setType("wine", shown: false)
        app.openAddDrinkFromSettings()
        XCTAssertTrue(app.buttons["addDrink.type.beer"].waitForExistence(timeout: 5))
        app.scrollUntilHittable(app.buttons["addDrink.type.champagne"])
        XCTAssertTrue(app.buttons["addDrink.type.champagne"].exists, "The next type of the section is still there")
        XCTAssertFalse(app.buttons["addDrink.type.wine"].exists, "A hidden type is not listed")
        app.closeAddDrink()

        app.openDrinkList()
        setType("wine", shown: true)
        app.openAddDrinkFromSettings()
        app.scrollUntilHittable(app.buttons["addDrink.type.wine"])
        XCTAssertTrue(app.buttons["addDrink.type.wine"].exists, "A type shown again is back")
    }

    func test_switchLayout_addDrinkFollows() throws {
        app = .dpDrinkList()
        app.openAddDrinkFromSettings()
        XCTAssertTrue(app.staticTexts["addDrink.section.templates"].waitForExistence(timeout: 5),
                      "Templates have their own section at first")
        app.closeAddDrink()

        app.openDrinkList()
        let layout = app.buttons["drinkList.layout"]
        layout.tapWhenHittable()
        app.buttons["By Category"].tapWhenHittable()
        XCTAssertTrue(layout.waitForExistence(timeout: 5))
        XCTAssertTrue("\(layout.label) \(layout.value as? String ?? "")".contains("By Category"),
                      "The picker shows the chosen layout")

        app.openAddDrinkFromSettings()
        XCTAssertTrue(app.buttons["addDrink.type.beer"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["addDrink.section.templates"].exists, "No own section any more")
        let lager = app.buttons.matching(identifier: "addDrink.templateRow")
            .matching(NSPredicate(format: "label BEGINSWITH 'House Lager'")).firstMatch
        app.scrollUntilHittable(lager)
        XCTAssertTrue(lager.exists, "The template stands among the types")
        XCTAssertGreaterThan(lager.frame.minY, app.buttons["addDrink.type.beer"].frame.minY)
        XCTAssertLessThan(lager.frame.minY, app.buttons["addDrink.type.cider"].frame.minY)
    }

    func test_hideRecent_addDrinkFollows() throws {
        app = .dpDrinkList()
        app.openAddDrinkFromSettings()
        XCTAssertTrue(app.staticTexts["addDrink.section.recent"].waitForExistence(timeout: 5))
        app.closeAddDrink()

        app.openDrinkList()
        let recent = app.switches["drinkList.recent"]
        XCTAssertTrue(recent.waitForExistence(timeout: 5))
        XCTAssertEqual(recent.value as? String, "1", "Recent is shown at first")
        tapSwitch(recent)
        XCTAssertTrue(recent.waitUntilValue("0"))

        app.openAddDrinkFromSettings()
        XCTAssertTrue(app.buttons["addDrink.type.beer"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["addDrink.section.recent"].exists)
        XCTAssertFalse(app.buttons["addDrink.recentRow"].exists)
    }

    func test_hideATemplateWithItsSwitch_doesNotOpenTheForm() throws {
        app = .dpDrinkList()
        app.openDrinkList()
        let lager = app.templateSwitch("House Lager")
        app.scrollUntilHittable(lager)
        XCTAssertEqual(lager.value as? String, "1")
        XCTAssertEqual(app.templateSwitch("Zubr").value as? String, "0", "The hidden template is listed, switched off")
        tapSwitch(lager)
        XCTAssertTrue(lager.waitUntilValue("0"), "The switch hides the template")
        XCTAssertFalse(app.navigationBars["Edit Template"].waitForExistence(timeout: 2), "and does not open its form")

        app.templateRow("House Lager").tapWhenHittable()
        XCTAssertTrue(app.navigationBars["Edit Template"].waitForExistence(timeout: 5), "The text opens the form")
        let show = app.switches["templateForm.show"]
        app.scrollUntilHittable(show)
        XCTAssertEqual(show.value as? String, "0", "The form knows that it is hidden")
    }

    func test_noProfile_showsOnlyTemplates() throws {
        app = .dpDrinkList(["-dp_uitest_no_profile", "YES"])
        app.openDrinkList()
        XCTAssertTrue(app.templateRow("House Lager").waitForExistence(timeout: 5))
        XCTAssertTrue(app.templateRow("Zubr").exists)
        XCTAssertTrue(app.buttons["drinkList.add"].exists)
        // They would be at the top, so before the swipe, which could unload them.
        XCTAssertFalse(app.buttons["drinkList.layout"].exists)
        XCTAssertFalse(app.switches["drinkList.recent"].exists)
        app.swipeUp()
        XCTAssertFalse(app.switches.matching(NSPredicate(format: "identifier BEGINSWITH 'drinkList.type.'"))
            .firstMatch.exists)
    }

    // MARK: - Helpers

    private func setType(_ type: String, shown: Bool) {
        let toggle = app.switches["drinkList.type.\(type)"]
        app.scrollUntilHittable(toggle)
        XCTAssertEqual(toggle.value as? String, shown ? "0" : "1", "On means shown")
        tapSwitch(toggle)
        XCTAssertTrue(toggle.waitUntilValue(shown ? "1" : "0"))
    }
}
