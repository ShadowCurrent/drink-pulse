import XCTest

/// Accessibility audit of the whole Your Drinks screen (plan 0053) in All Time, which shows every card
/// but What Changed, and at AX5 also in Week, which shows that one with its text-only rows.
@MainActor
final class YourDrinksAccessibilityAuditUITests: XCTestCase {

    override func setUpWithError() throws {
        // Collect every issue of a pass; each is its own failure.
        continueAfterFailure = true
    }

    func test_yourDrinks_standard_hasNoAuditIssues() throws {
        try audit(appearance: .light, contentSizeCategory: nil, variant: "standard")
    }

    func test_yourDrinks_dark_hasNoAuditIssues() throws {
        try audit(appearance: .dark, contentSizeCategory: nil, variant: "dark")
    }

    func test_yourDrinks_ax5_hasNoAuditIssues() throws {
        try audit(appearance: .light, contentSizeCategory: AuditLaunch.ax5Category, variant: "ax5", maxPages: 14)
    }

    func test_yourDrinks_week_ax5_hasNoAuditIssues() throws {
        try audit(appearance: .light, contentSizeCategory: AuditLaunch.ax5Category, variant: "week ax5", period: "Week",
                  maxPages: 8)
    }

    private func audit(appearance: XCUIDevice.Appearance, contentSizeCategory: String?, variant: String,
                       period: String = "All", maxPages: Int = 6) throws {
        pinAppearance(appearance)
        let app = XCUIApplication.dpMake()
        app.launchArguments += AuditLaunch.arguments(onboarding: false, contentSizeCategory: contentSizeCategory)
            .map { $0 == "multiday" ? "yourdrinkshistory" : $0 }
        app.launch()
        let tab = app.dpTab("Insights")
        XCTAssertTrue(tab.waitForExistence(timeout: 15))
        tab.tap()
        choose(period, in: app, isMenu: contentSizeCategory != nil)
        let card = app.buttons["insights.yourDrinks"]
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        for _ in 0..<4 where !card.isHittable { app.swipeUp(velocity: .slow) }
        card.tap()
        let shown = app.navigationBars["Your Drinks"].waitForExistence(timeout: 5)
        XCTAssertTrue(shown, "Your Drinks should be shown")
        guard shown else { return }
        // Every check on the first view. After scrolling, every check but contrast: there it reports even
        // black titles on a white card, so it measures something other than the settled screen.
        let exemption = Self.monthBars
        try assertNoAuditIssues(in: app, types: .all, screen: "Your Drinks", variant: variant,
                                ignoreTabBarOccludedContent: true, exemptSystemControl: exemption)
        app.swipeUp()
        try assertNoAuditIssuesWhileScrolling(
            in: app, types: .all.subtracting(.contrast), screen: "Your Drinks", variant: variant + " scrolled",
            maxPages: maxPages, ignoreTabBarOccludedContent: true, exemptSystemControl: exemption)
    }

    /// The period picker is a segmented control, and a menu at accessibility text sizes.
    private func choose(_ period: String, in app: XCUIApplication, isMenu: Bool) {
        if isMenu {
            let menu = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Period'")).firstMatch
            XCTAssertTrue(menu.waitForExistence(timeout: 10))
            menu.tap()
        }
        let item = app.buttons[period].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 10))
        item.tap()
    }

    /// Twelve month bars share the width of the chart, so one is about 27 pt wide. They only speak
    /// their figures and have no action: the same case as the day marks of D11-30.
    private static func monthBars(_ issue: XCUIAccessibilityAuditIssue) -> String? {
        // The app runs in English in these tests, the test process may not.
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "en_US")
        guard issue.auditType == .hitRegion, let label = issue.element?.label,
              calendar.monthSymbols.contains(label) else { return nil }
        return "month bar of Types by Month"
    }
}
