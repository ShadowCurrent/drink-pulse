import XCTest

/// Ungated accessibility audit of the Home tab (plan 11-17, audit group A11Y-AUDIT-G03).
///
/// Audits the launch viewport with every audit type, the same coverage as the gated
/// `AccessibilityAuditUITests` Home methods, at the default text size in light and dark
/// appearance and at AX5. It runs in the normal suite and every reported issue fails the test,
/// with one owner-approved exception (D11-29, amending D11-25): `contrast` and `textClipped`
/// issues on app content that lies under the system tab bar at the launch scroll position are not
/// evaluated. They are still recorded as warnings with their key and frame, and counted per variant.
@MainActor
final class DashboardAccessibilityAuditUITests: XCTestCase {

    override func setUpWithError() throws {
        // Collect every issue of a pass; each is its own failure.
        continueAfterFailure = true
    }

    /// Returns the app on Home, or nil (after a recorded failure) when navigation fails, so a
    /// navigation failure never reaches the audit.
    private func launchAndOpenHome(
        appearance: XCUIDevice.Appearance,
        contentSizeCategory: String?
    ) -> XCUIApplication? {
        pinAppearance(appearance)
        let app = XCUIApplication.dpMake()
        app.launchArguments += AuditLaunch.arguments(onboarding: false, contentSizeCategory: contentSizeCategory)
        app.launch()
        let tab = app.tabBars.buttons[UITestTabs.today]
        let hasTab = tab.waitForExistence(timeout: 15)
        XCTAssertTrue(hasTab, "Home tab should exist")
        guard hasTab else { return nil }
        tab.tap()
        let shown = app.navigationBars[UITestTabs.today].waitForExistence(timeout: 10)
        XCTAssertTrue(shown, "Home screen should be shown")
        return shown ? app : nil
    }

    func test_home_standard_hasNoAuditIssues() throws {
        guard let app = launchAndOpenHome(appearance: .light, contentSizeCategory: nil) else { return }
        try assertNoAuditIssues(
            in: app, types: .all, screen: UITestTabs.today, variant: "standard", ignoreTabBarOccludedContent: true
        )
    }

    func test_home_dark_hasNoAuditIssues() throws {
        guard let app = launchAndOpenHome(appearance: .dark, contentSizeCategory: nil) else { return }
        try assertNoAuditIssues(
            in: app, types: .all, screen: UITestTabs.today, variant: "dark", ignoreTabBarOccludedContent: true
        )
    }

    func test_home_ax5_hasNoAuditIssues() throws {
        guard let app = launchAndOpenHome(appearance: .light, contentSizeCategory: AuditLaunch.ax5Category) else {
            return
        }
        try assertNoAuditIssues(
            in: app, types: .all, screen: UITestTabs.today, variant: "ax5",
            exemptElementKeys: AuditBarControls.keys, ignoreTabBarOccludedContent: true
        )
    }
}
