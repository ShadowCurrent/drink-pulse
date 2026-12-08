import XCTest

/// One percent rule on the real Today screen (owner decision 2026-12-05, audit S11, variant B).
///
/// Seed `-dp_uitest_provenance YES`: one 568 ml 5 % beer today for the default profile (WHO, male,
/// metric, standard drinks at density 0.8) is 22.72 g. Today is 22.72 / 20 = 113.6 % of the daily
/// limit (over it) and the rolling 7 days are 22.72 / 100 = 22.72 %. Both fractional parts are at
/// or above .5, so the new rule (114 and 23) and the old cut-off (113 and 22) differ.
@MainActor
final class DashboardPercentRuleUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp() {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_provenance", "YES",
        ]
        app.launch()
        XCTAssertTrue(app.navigationBars[UITestTabs.today].waitForExistence(timeout: 10),
                      "Today navigation bar should appear after launch")
    }

    func test_todayGaugeRow_showsRoundedPercent_matchingHeroArc() throws {
        launchApp()
        let row = gaugeRow("Today")
        let rowValue = row.value as? String ?? ""
        XCTAssertEqual(percent(before: "percent", in: rowValue), 114,
                       "Today row should read 114 percent for 113.6 %, got '\(rowValue)'")

        let hero = app.descendants(matching: .any)["today.hero"]
        XCTAssertTrue(hero.waitForExistence(timeout: 10), "Hero card should be present")
        let heroText = hero.label + " " + String(describing: hero.value ?? "")
        XCTAssertEqual(percent(beforeSign: heroText), percent(before: "percent", in: rowValue),
                       "Hero arc percent should equal the Today row percent; row '\(rowValue)', "
                       + "hero label '\(hero.label)', hero value '\(String(describing: hero.value))'")
    }

    func test_sevenDayGaugeRow_showsRoundedPercent() throws {
        launchApp()
        let row = gaugeRow("7 Days")
        let rowValue = row.value as? String ?? ""
        XCTAssertEqual(percent(before: "percent", in: rowValue), 23,
                       "7 Days row should read 23 percent for 22.72 %, got '\(rowValue)'")
    }

    // MARK: - Helpers

    private func gaugeRow(_ title: String) -> XCUIElement {
        let row = app.descendants(matching: .any).matching(
            NSPredicate(format: "label == %@ AND value CONTAINS %@", title, "percent")
        ).firstMatch
        var swipes = 0
        while !row.waitForExistence(timeout: 2), swipes < 4 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(row.exists, "Gauge row \(title) should exist")
        return row
    }

    /// The integer directly before `word` ("... 114 percent"); digits only, no separators.
    private func percent(before word: String, in text: String) -> Int? {
        firstInteger(in: text, pattern: "(\\d+)\\s*\(word)")
    }

    /// The first integer directly followed by a percent sign ("114%").
    private func percent(beforeSign text: String) -> Int? {
        firstInteger(in: text, pattern: "(\\d+)\\s*%")
    }

    private func firstInteger(in text: String, pattern: String) -> Int? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let range = Range(match.range(at: 1), in: text) else { return nil }
        return Int(text[range])
    }
}
