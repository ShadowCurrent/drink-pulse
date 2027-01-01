import XCTest

/// The Add Drink link of the widget. `XCUIApplication.open(_:)` always starts the app again, so it covers the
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

    // MARK: - Helpers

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
