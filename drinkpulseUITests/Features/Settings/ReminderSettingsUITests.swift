import XCTest

/// Stays on XCTest: UI tests written with Swift Testing (new in Xcode 27.3) do not reattach to the
/// app on the second `launch()` of a run (FB25692723, reproduced here on 2026-12-16).
@MainActor
final class ReminderSettingsUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp(locale: UITestLocale = .english) {
        app = XCUIApplication.dpMake(locale: locale)
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
        ]
        app.launch()
    }

    func test_reminderToggle_revealsAndHidesTimeRow() throws {
        launchApp()
        openSettings()

        let toggle = app.switches["Log Reminder"]
        if !toggle.waitForExistence(timeout: 5) {
            app.swipeUp()
        }
        XCTAssertTrue(toggle.waitForExistence(timeout: 5),
                      "Reminders toggle should be present in Settings")

        XCTAssertFalse(app.staticTexts["Time"].exists,
                       "Time row should be hidden when the reminder is off")

        XCTAssertFalse(app.buttons["Friday"].exists,
                       "Days row should be hidden when the reminder is off")

        tapSwitch(toggle)
        XCTAssertTrue(app.staticTexts["Time"].waitForExistence(timeout: 5),
                      "Time row should appear once the reminder is enabled")
        XCTAssertTrue(app.buttons["Friday"].waitForExistence(timeout: 5),
                      "Days row should appear once the reminder is enabled")

        tapSwitch(toggle)
        XCTAssertFalse(app.staticTexts["Time"].waitForExistence(timeout: 2),
                       "Time row should disappear once the reminder is turned off")
        XCTAssertFalse(app.buttons["Friday"].exists,
                       "Days row should disappear once the reminder is turned off")
    }

    func test_reminderDays_updateSummaryAndSelection_andKeepTheLastDay() throws {
        launchApp()
        openSettings()

        let toggle = app.switches["Log Reminder"]
        if !toggle.waitForExistence(timeout: 5) {
            app.swipeUp()
        }
        tapSwitch(toggle)

        XCTAssertTrue(summary("Every Day").waitForExistence(timeout: 5),
                      "All days should be selected by default")
        for day in ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"] {
            XCTAssertTrue(app.buttons[day].isSelected, "\(day) should be selected by default")
        }

        for day in ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday"] {
            app.buttons[day].tap()
        }
        XCTAssertTrue(summary("Fri, Sat").waitForExistence(timeout: 5),
                      "Summary should list the selected days")
        XCTAssertFalse(app.buttons["Monday"].isSelected)
        XCTAssertTrue(app.buttons["Friday"].isSelected)
        XCTAssertTrue(app.buttons["Saturday"].isSelected)

        app.buttons["Friday"].tap()
        XCTAssertTrue(summary("Sat").waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Friday"].isSelected)

        app.buttons["Saturday"].tap()
        XCTAssertTrue(app.buttons["Saturday"].isSelected, "The last selected day should stay selected")
        XCTAssertTrue(summary("Sat").exists, "Summary should still show the last day")
    }

    func test_reminderDays_startOnSunday_inTheUSRegion() throws {
        assertDayOrder(locale: .english, firstDay: "Sunday", summaryOfSundayAndFriday: "Sun, Fri")
    }

    func test_reminderDays_startOnMonday_inThePolishRegion() throws {
        assertDayOrder(locale: .polish, firstDay: "Monday", summaryOfSundayAndFriday: "Fri, Sun")
    }

    func test_reminderSection_showsHintCopy() throws {
        launchApp()
        openSettings()

        let hint = app.staticTexts["A nudge to log what you drank."]
        if !hint.waitForExistence(timeout: 5) {
            app.swipeUp()
        }
        XCTAssertTrue(hint.waitForExistence(timeout: 5),
                      "Reminders section hint copy should be visible in Settings")
    }

    // MARK: - Helpers

    /// Buttons and summary follow the first weekday of the user's region.
    private func assertDayOrder(locale: UITestLocale, firstDay: String, summaryOfSundayAndFriday: String) {
        launchApp(locale: locale)
        openSettings()
        let toggle = app.switches["Log Reminder"]
        if !toggle.waitForExistence(timeout: 5) {
            app.swipeUp()
        }
        tapSwitch(toggle)
        XCTAssertTrue(app.buttons["Friday"].waitForExistence(timeout: 5))

        let week = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
        let onScreen = week.sorted { app.buttons[$0].frame.minX < app.buttons[$1].frame.minX }
        let start = week.firstIndex(of: firstDay) ?? 0
        XCTAssertEqual(onScreen, Array(week[start...] + week[..<start]))

        for day in ["Monday", "Tuesday", "Wednesday", "Thursday", "Saturday"] {
            app.buttons[day].tap()
        }
        XCTAssertTrue(summary(summaryOfSundayAndFriday).waitForExistence(timeout: 5),
                      "Summary should list the days in the region's order")
    }

    private func summary(_ text: String) -> XCUIElement {
        app.staticTexts[text]
    }

    private func openSettings() {
        let settingsTab = app.tabBars.buttons["Settings"]
        XCTAssertTrue(settingsTab.waitForExistence(timeout: 10),
                      "Settings tab should be accessible after launch")
        settingsTab.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5),
                      "Settings navigation bar should appear")
        app.swipeUp()
    }
}
