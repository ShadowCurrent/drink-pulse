import XCTest

/// Ungated accessibility audit of the Settings tab (plan 11-20, audit groups A11Y-AUDIT-G06 and the
/// Settings share of G09).
///
/// Audits the launch viewport with every audit type, the same coverage as the gated
/// `AccessibilityAuditUITests` Settings methods, at the default text size in light and dark
/// appearance and at AX5. It runs in the normal suite with the seeded profile (the no-profile
/// progress indicator, OBS-C, is out of scope) and every reported issue fails the test, with one
/// owner-approved exception (D11-29, amending D11-25): `contrast` and `textClipped` issues on app
/// text that lies under the system tab bar at the launch scroll position are not evaluated. At the
/// launch viewport that is the reminder row and its caption at the default size, and the
/// Preferences header and the first Preferences row at AX5. Each ignored issue is still recorded as
/// a warning with its key and frame, and the count is recorded per variant.
///
/// D13-01 (owner, 2026-12-10, for AX5; D57-B, 2026-12-31, for standard and dark): a `contrast` issue
/// without an element is not evaluated, only while the tab bar is shown (the D11-31 opt-in). With the tab
/// bar hidden the audit reports no such issue in any of the three, so the source is the system tab bar
/// glass (V2 in 13-TRIAGE.md, plan 0057).
///
/// The standard and dark methods also carry D13-07 (owner, 2026-12-11) and D57-B: `dynamicType` on the
/// labels of the five Preferences pickers is recorded as a warning (see `SettingsAuditExemptions`).
@MainActor
final class SettingsAccessibilityAuditUITests: XCTestCase {

    override func setUpWithError() throws {
        // Collect every issue of a pass; each is its own failure.
        continueAfterFailure = true
    }

    /// Returns the app on Settings, or nil (after a recorded failure) when navigation fails, so a
    /// navigation failure never reaches the audit.
    private func launchAndOpenSettings(
        appearance: XCUIDevice.Appearance,
        contentSizeCategory: String?
    ) -> XCUIApplication? {
        pinAppearance(appearance)
        let app = XCUIApplication.dpMake()
        app.launchArguments += AuditLaunch.arguments(onboarding: false, contentSizeCategory: contentSizeCategory)
        app.launch()
        let tab = app.tabBars.buttons["Settings"]
        let hasTab = tab.waitForExistence(timeout: 15)
        XCTAssertTrue(hasTab, "Settings tab should exist")
        guard hasTab else { return nil }
        tab.tap()
        let shown = app.navigationBars["Settings"].waitForExistence(timeout: 10)
        XCTAssertTrue(shown, "Settings screen should be shown")
        return shown ? app : nil
    }

    func test_settings_standard_hasNoAuditIssues() throws {
        guard let app = launchAndOpenSettings(appearance: .light, contentSizeCategory: nil) else { return }
        try assertNoAuditIssues(
            in: app, types: .all, screen: "Settings", variant: "standard", ignoreTabBarOccludedContent: true,
            ignoreTabBarElementlessContrast: true, // D57-B, extends D13-01
            exemptSystemControl: SettingsAuditExemptions.preferencePickerLabels // D13-07, D57-B
        )
    }

    func test_settings_dark_hasNoAuditIssues() throws {
        guard let app = launchAndOpenSettings(appearance: .dark, contentSizeCategory: nil) else { return }
        try assertNoAuditIssues(
            in: app, types: .all, screen: "Settings", variant: "dark", ignoreTabBarOccludedContent: true,
            ignoreTabBarElementlessContrast: true, // D57-B, extends D13-01
            exemptSystemControl: SettingsAuditExemptions.preferencePickerLabels // D13-07, D57-B
        )
    }

    func test_settings_ax5_hasNoAuditIssues() throws {
        guard let app = launchAndOpenSettings(appearance: .light, contentSizeCategory: AuditLaunch.ax5Category) else {
            return
        }
        try assertNoAuditIssues(
            in: app, types: .all, screen: "Settings", variant: "ax5", ignoreTabBarOccludedContent: true,
            ignoreTabBarElementlessContrast: true // D13-01; D11-31 kept (13-12, 2026-12-10): V2, 0 issues without tab bar
        )
    }
}
