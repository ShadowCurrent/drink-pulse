import XCTest

@MainActor
final class LockScreenAmountsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Without `-dp_lock_screen_amounts`: a launch argument would win over what the switch writes.
    func test_lockScreenAmounts_turnOnAndOff_andTheTextSaysSo() throws {
        app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES"]
        app.launch()

        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 10))
        settingsTab.tap()

        let toggle = app.switches["Show Amounts on Lock Screen"]
        for _ in 0..<6 where !toggle.isHittable { app.swipeUp() }
        XCTAssertTrue(toggle.isHittable, "The setting should be in Settings")
        // A run that stopped halfway may have left it on.
        if toggle.value as? String == "1" { tapSwitch(toggle) }
        XCTAssertTrue(footer("show a button to add a drink, and no amounts").waitForExistence(timeout: 5))

        tapSwitch(toggle)
        XCTAssertTrue(footer("Anyone who sees your Lock Screen can read the amounts").waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.value as? String, "1")

        tapSwitch(toggle)
        XCTAssertTrue(footer("show a button to add a drink, and no amounts").waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.value as? String, "0")
    }

    private func footer(_ text: String) -> XCUIElement {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
