import XCTest

/// The Add Drink link of the widget, and the tap on the reminder, which follows the same rule. `XCUIApplication.open(_:)` always starts the app again, so it covers the
/// cold start. For a running app the hook `-dp_uitest_warm_link` hands the URL to the same handler.
///
/// XCTest, not Swift Testing: FB25692723 (see "UI tests" in AGENTS.md).
@MainActor
final class WidgetLinkUITests: XCTestCase {
    private var app: XCUIApplication!
    private let addDrinkLink = "drinkpulse://add-drink"

    private var addDrinkBar: XCUIElement { app.navigationBars["Add Drink"] }
    private var today: XCUIElement { app.tabBars.buttons[UITestTabs.today] }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    // MARK: - Cold start

    func test_link_opensAddDrink() throws {
        makeApp(["-dp_onboarding_done", "YES"])

        app.open(try url(addDrinkLink))

        XCTAssertTrue(addDrinkBar.waitForExistence(timeout: 10), "The link should open Add Drink")
    }

    func test_link_duringOnboarding_waits_andOpensAddDrinkAfterwards() throws {
        makeApp(["-dp_force_onboarding", "YES"])

        app.open(try url(addDrinkLink))

        // The walk gives the link time to arrive; the probe then shows the shell under the cover.
        OnboardingWalk.walkToHealth(in: app)
        XCTAssertEqual(app.descendants(matching: .any)["dp_shell_state"].label, "tab=home sheet=false",
                       "The link must wait while onboarding is up")
        app.buttons["Done"].tap()

        XCTAssertTrue(addDrinkBar.waitForExistence(timeout: 10), "Add Drink should open after onboarding")
    }

    func test_unknownLink_opensNothing() throws {
        makeApp(["-dp_onboarding_done", "YES"])

        app.open(try url("drinkpulse://other"))

        XCTAssertTrue(today.waitForExistence(timeout: 10), "The app should start on Today")
        XCTAssertFalse(addDrinkBar.waitForExistence(timeout: 3), "An unknown link must not open Add Drink")
        XCTAssertTrue(today.isHittable, "Nothing should cover Today")
        // The real link arrives the same way, so the unknown one was refused and not lost.
        app.open(try url(addDrinkLink))
        XCTAssertTrue(addDrinkBar.waitForExistence(timeout: 10), "The real link should open Add Drink")
    }

    // MARK: - Running app

    func test_link_whileTheAppIsRunning_opensAddDrink() throws {
        launchWithWarmLink()
        XCTAssertFalse(addDrinkBar.exists, "No sheet before the link")

        leaveAndReturn()

        XCTAssertTrue(addDrinkBar.waitForExistence(timeout: 10), "The link should open Add Drink")
    }

    func test_link_withOpenAddDrink_keepsTheTypedValues() throws {
        launchWithWarmLink()
        app.buttons["Add Drink"].tapWhenHittable(timeout: 10)
        app.buttons["Beer"].tapWhenHittable(timeout: 10)
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 5))
        app.typeCustomName("Hazy IPA")

        leaveAndReturn()

        XCTAssertFalse(app.navigationBars["Beer"].waitForNonExistence(timeout: 3),
                       "The link must not replace the open sheet")
        XCTAssertEqual(app.textFields["Custom Name"].value as? String, "Hazy IPA", "The typed name should stay")
    }

    // MARK: - Another open form

    func test_link_withAChangedTemplateForm_isIgnored() throws {
        launchDrinkListWithWarmLink()
        assertAChangedTemplateFormStays()
    }

    func test_reminderTap_withAChangedTemplateForm_isIgnored() throws {
        app = .dpDrinkList(warmReminderTap)
        assertAChangedTemplateFormStays()
    }

    /// Without this one, the test above could pass with a tap that never arrives.
    func test_reminderTap_withoutAForm_opensAddDrink() throws {
        makeApp(["-dp_onboarding_done", "YES"] + warmReminderTap)
        app.launch()
        XCTAssertTrue(today.waitForExistence(timeout: 10), "Today should be shown")

        leaveAndReturn()

        XCTAssertTrue(addDrinkBar.waitForExistence(timeout: 10), "The reminder should open Add Drink")
    }

    /// Nothing is changed here. The History bar belongs to UIKit, so its rows get the environment of the
    /// shell in another way.
    func test_link_withAnUntouchedFormFromAHistoryRow_isIgnored() throws {
        launchDrinkListWithWarmLink()
        app.dpTab("History").tapWhenHittable(timeout: 10)
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'House Lager'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.swipeRight()
        app.buttons["history.row.template"].tapWhenHittable()
        XCTAssertTrue(templateBar.waitForExistence(timeout: 5))

        leaveAndReturn()

        XCTAssertFalse(templateBar.waitForNonExistence(timeout: 3), "The link must not replace the form")
        app.buttons["templateForm.cancel"].firstMatch.tapWhenHittable()
        assertNothingOpens(over: row)
    }

    func test_link_withTheProfileForm_isIgnored() throws {
        makeApp(["-dp_onboarding_done", "YES", "-dp_uitest_no_profile", "YES", "-dp_uitest_warm_link", addDrinkLink])
        app.launch()
        let setUp = app.buttons["profile.setUp"]
        setUp.tapWhenHittable(timeout: 15)
        let confirm = app.buttons["profileSetup.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        OnboardingWalk.chooseSex("Female", in: app)

        leaveAndReturn()

        XCTAssertFalse(confirm.waitForNonExistence(timeout: 3), "The link must not replace the form")
        XCTAssertTrue(confirm.isEnabled, "The chosen sex should stay")
        confirm.tap()
        XCTAssertTrue(setUp.waitForNonExistence(timeout: 5), "The profile is saved")
        assertNothingOpens(over: app.buttons["addDrink.button"].firstMatch)
    }

    /// The form no longer counts once it is closed.
    func test_link_afterAFormWasClosed_opensAddDrink() throws {
        launchDrinkListWithWarmLink()
        openNewTemplate()
        app.buttons["templateForm.cancel"].firstMatch.tapWhenHittable()
        XCTAssertTrue(templateBar.waitForNonExistence(timeout: 5))

        leaveAndReturn()

        XCTAssertTrue(addDrinkBar.waitForExistence(timeout: 10), "The link should open Add Drink again")
    }

    // MARK: - Helpers

    private var templateBar: XCUIElement { app.navigationBars["New Template"] }
    private let warmReminderTap = ["-dp_uitest_warm_reminder_tap", "YES"]

    private func assertAChangedTemplateFormStays() {
        openNewTemplate()
        let strength = app.pickerWheels.element(boundBy: 1)
        strength.adjust(toPickerWheelValue: "6.5%")

        leaveAndReturn()

        XCTAssertFalse(templateBar.waitForNonExistence(timeout: 3), "Add Drink must not replace the form")
        XCTAssertEqual(strength.value as? String, "6.5%", "The changed strength should stay")
        app.buttons["templateForm.cancel"].firstMatch.tapWhenHittable()
        app.discardChangesButton.tapWhenHittable()
        assertNothingOpens(over: app.buttons["drinkList.add"])
    }

    /// `element` takes taps again, so the form is gone; Add Drink then has time to appear.
    private func assertNothingOpens(over element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let isBack = XCTNSPredicateExpectation(predicate: NSPredicate(format: "hittable == true"), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [isBack], timeout: 5), .completed, "The form should be closed",
                       file: file, line: line)
        XCTAssertFalse(addDrinkBar.waitForExistence(timeout: 3), "Add Drink must not open later",
                       file: file, line: line)
    }

    private func launchDrinkListWithWarmLink() {
        app = .dpDrinkList(["-dp_uitest_warm_link", addDrinkLink])
    }

    private func openNewTemplate() {
        app.openDrinkList()
        app.scrollUntilHittable(app.buttons["drinkList.add"])
        app.buttons["drinkList.add"].tapWhenHittable()
        XCTAssertTrue(templateBar.waitForExistence(timeout: 5))
    }

    private func makeApp(_ arguments: [String]) {
        app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_uitest", "YES"] + arguments
    }

    private func launchWithWarmLink() {
        makeApp(["-dp_onboarding_done", "YES", "-dp_uitest_warm_link", addDrinkLink])
        app.launch()
        XCTAssertTrue(today.waitForExistence(timeout: 10), "Today should be shown")
    }

    private func leaveAndReturn() {
        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10), "The app should reach the background")
        app.activate()
    }

    private func url(_ text: String) throws -> URL {
        try XCTUnwrap(URL(string: text))
    }
}
