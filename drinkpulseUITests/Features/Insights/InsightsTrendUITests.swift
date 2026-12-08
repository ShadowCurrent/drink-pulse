import XCTest

/// Insights hero trend line when nothing was logged before the running period (audit M7, D-02):
/// "No drinks in previous <period>", no percent, no symbol; none on All.
@MainActor
final class InsightsTrendUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private var trend: XCUIElement {
        app.descendants(matching: .any)["insights.hero.trend"]
    }

    func test_trendLine_readsNoDrinksInPreviousPeriod_whenNothingWasLoggedBefore() throws {
        // Default seed: one 500 ml 5% beer logged now, so every previous period is empty.
        app = XCUIApplication.dpMake()
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES"]
        app.launch()
        let tab = app.tabBars.buttons["Insights"]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "Insights tab should be visible")
        tab.tap()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 5))

        XCTAssertTrue(trend.waitForExistence(timeout: 10), "Week shows a trend line")
        XCTAssertTrue(waitUntil(timeout: 5) { self.trend.label == "No drinks in previous week" },
                      "Week label was: \(trend.label)")
        XCTAssertFalse(trend.label.contains("%"), "No percent without a previous total")

        let picker = app.segmentedControls.firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        picker.buttons["Month"].tap()
        XCTAssertTrue(waitUntil(timeout: 5) { self.trend.label == "No drinks in previous month" },
                      "Month label was: \(trend.label)")

        picker.buttons["Year"].tap()
        XCTAssertTrue(waitUntil(timeout: 5) { self.trend.label == "No drinks in previous year" },
                      "Year label was: \(trend.label)")

        picker.buttons["All"].tap()
        XCTAssertTrue(trend.waitForNonExistence(timeout: 5), "All Time shows no trend line")
    }

    private func waitUntil(timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            usleep(150_000)
        }
        return condition()
    }
}
