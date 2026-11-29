import XCTest

/// The UIKit tab bar (ADR-0014): tab titles stay the accessibility labels, taps move the
/// selected state, and programmatic selection reaches the bar.
@MainActor
final class UIKitTabShellUITests: XCTestCase {
    private var app: XCUIApplication!

    private let tabNames = [UITestTabs.today, "Insights", "History", "Settings"]

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launchApp(extra: [String] = []) {
        app = XCUIApplication()
        app.launchArguments += ["-dp_onboarding_done", "YES", "-dp_uitest", "YES"] + extra
        app.launch()
    }

    private func tab(_ name: String) -> XCUIElement { app.tabBars.buttons[name] }

    func test_tabBar_exposesFourLabelledTabs_withTodaySelected() throws {
        launchApp()

        for name in tabNames {
            XCTAssertTrue(tab(name).waitForExistence(timeout: 10), "\(name) tab should be labelled by its title")
        }
        XCTAssertEqual(app.tabBars.buttons.count, 4, "The tab bar should hold exactly four tabs")
        XCTAssertTrue(tab(UITestTabs.today).isSelected, "Today is selected on launch")
    }

    func test_tappingEachTab_movesSelectedState_andShowsItsScreen() throws {
        launchApp()
        XCTAssertTrue(tab(UITestTabs.today).waitForExistence(timeout: 10))

        for name in tabNames {
            tab(name).tap()
            XCTAssertTrue(app.navigationBars[name].waitForExistence(timeout: 5),
                          "Selecting \(name) should show its navigation bar")
            XCTAssertTrue(tab(name).isSelected, "\(name) should be selected after the tap")
            for other in tabNames where other != name {
                XCTAssertFalse(tab(other).isSelected, "\(other) should not be selected while \(name) is")
            }
        }
    }

    func test_pendingOpenInsights_selectsInsightsInTabBar() throws {
        launchApp(extra: ["-dp_uitest_pending_open_insights", "YES"])

        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 10),
                      "A cold launch with a pending Insights open should show Insights")
        XCTAssertTrue(tab("Insights").isSelected, "The tab bar should follow the programmatic selection")
        XCTAssertFalse(tab(UITestTabs.today).isSelected)
    }

    func test_warmWeeklySummaryTap_selectsInsightsInTabBar() throws {
        launchApp(extra: ["-dp_uitest_warm_weekly_tap", "YES"])
        XCTAssertTrue(tab(UITestTabs.today).waitForExistence(timeout: 10))
        XCTAssertTrue(tab(UITestTabs.today).isSelected, "The app starts on Today")

        XCUIDevice.shared.press(.home)
        XCTAssertTrue(app.wait(for: .runningBackground, timeout: 10),
                      "The app should reach the background after pressing Home")
        app.activate()

        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 10),
                      "The weekly-summary tap should land on Insights")
        XCTAssertTrue(tab("Insights").isSelected, "The tab bar should follow a selection made while running")
    }

    func test_reselectingSelectedTab_scrollsPageBackToTop() throws {
        launchApp()
        tab("Settings").tap()
        let bar = app.navigationBars["Settings"]
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        let expandedHeight = bar.frame.height

        app.collectionViews.firstMatch.swipeUp()
        app.collectionViews.firstMatch.swipeUp()
        XCTAssertLessThan(bar.frame.height, expandedHeight, "Scrolling down should collapse the large title")

        tab("Settings").tap()
        let deadline = Date().addingTimeInterval(5)
        while bar.frame.height < expandedHeight, Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        XCTAssertEqual(bar.frame.height, expandedHeight, accuracy: 1,
                       "Tapping the selected tab should scroll back up and expand the large title")
    }

    func test_reselectingSelectedTab_onPushedSettingsScreen_popsToRoot() throws {
        launchApp()
        tab("Settings").tap()
        let guideline = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Guideline'")).firstMatch
        XCTAssertTrue(guideline.waitForExistence(timeout: 5))
        guideline.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForNonExistence(timeout: 5),
                      "The guideline list is pushed over Settings")

        tab("Settings").tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5),
                      "Tapping the selected tab should pop back to Settings")
        XCTAssertTrue(guideline.waitForExistence(timeout: 5), "Settings is usable after the pop")
    }

    func test_reselectingSelectedTab_onPushedEditDrink_popsToHistory() throws {
        launchApp(extra: ["-dp_uitest_unit", "metric"])
        tab("History").tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "500 ml")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Seeded beer row should be listed")
        row.tap()
        let editBar = app.navigationBars["Edit Drink"]
        XCTAssertTrue(editBar.waitForExistence(timeout: 5), "Tapping a row opens Edit Drink")

        tab("History").tap()
        XCTAssertTrue(editBar.waitForNonExistence(timeout: 5),
                      "Tapping the selected tab should pop Edit Drink back to History")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "History list shows again after the pop")
    }

    func test_tabBar_atAccessibilityXXXL_keepsFourTappableTabs() throws {
        launchApp(extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])

        for name in tabNames {
            XCTAssertTrue(tab(name).waitForExistence(timeout: 10), "\(name) should exist at AX XXXL")
            XCTAssertTrue(tab(name).isHittable, "\(name) should be tappable at AX XXXL")
        }
        tab("Insights").tap()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 5),
                      "Tapping Insights at AX XXXL should show its screen")
    }
}
