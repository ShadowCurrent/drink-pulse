import XCTest

/// Limit tolerance (owner decision 2026-12-05): on the real Today screen with the US guideline and
/// the seeded male profile (daily limit 28 g, density 0.789), two 355 ml 5 % beers are 100.034 %
/// of the limit and read "Close to Limit"; two 356 ml beers are 100.316 % and read "Over Limit".
@MainActor
final class TodayLimitToleranceUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func heroLabel(dataset: String) -> String {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_dataset", dataset,
            "-dp_uitest_guideline", "us",
        ]
        app.launch()
        XCTAssertTrue(app.navigationBars[UITestTabs.today].waitForExistence(timeout: 10))
        let hero = app.descendants(matching: .any)["today.hero"]
        XCTAssertTrue(hero.waitForExistence(timeout: 10), "Hero should be present")
        return hero.label
    }

    func test_twoNominalUSBeers_readCloseToLimit_notOverLimit() throws {
        let label = heroLabel(dataset: "usatlimit")
        XCTAssertTrue(label.contains("Close to Limit"),
                      "Two 355 ml beers are at the limit, got '\(label)'")
        XCTAssertFalse(label.contains("Over Limit"),
                       "At the limit is not over it, got '\(label)'")
    }

    func test_twoOverUSBeers_readOverLimit() throws {
        let label = heroLabel(dataset: "usoverlimit")
        XCTAssertTrue(label.contains("Over Limit"),
                      "Two 356 ml beers are a real overage, got '\(label)'")
    }
}
