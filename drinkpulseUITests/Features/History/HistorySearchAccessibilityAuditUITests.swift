import XCTest

/// Accessibility audit of the History List search while it is in use (plan-0039).
///
/// `HistoryAccessibilityAuditUITests` audits the idle screen only. These tests
/// focus the native search field (plan 0045) and type a query, so the Cancel button,
/// the clear button, the scope bar and the no-matches empty state are audited
/// too, at the default size and at AX5. The D11-31 opt-in of the list audit is not
/// used here: no element-less `contrast` issue is reported (13-14).
///
/// The standard method carries D13-08 (owner, 2026-12-11): an intermittent `dynamicType` on the
/// no-results title and description is recorded as a warning (see `noResultsDynamicTypeFlake`).
@MainActor
final class HistorySearchAccessibilityAuditUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    private func launchWithActiveSearch(contentSizeCategory: String?) -> XCUIApplication? {
        pinAppearance(.light)
        let app = XCUIApplication.dpMake()
        app.launchArguments += AuditLaunch.arguments(onboarding: false, contentSizeCategory: contentSizeCategory)
        app.launch()
        let tab = app.tabBars.buttons["History"]
        guard tab.waitForExistence(timeout: 15) else {
            XCTFail("History tab should exist")
            return nil
        }
        tab.tap()
        let field = app.historySearchField
        guard field.waitForExistence(timeout: 10) else {
            XCTFail("History search field should exist")
            return nil
        }
        field.tap()
        field.typeText("zz")
        // System controls matched by element type, never by label (Polish simulator locale).
        XCTAssertTrue(field.buttons.firstMatch.waitForExistence(timeout: 5),
                      "Clear button should show for a non-empty query")
        return app
    }

    /// Owner decision D13-08 (2026-12-11, phase 13 UAT): `dynamicType` on the no-results title and
    /// description at the default size, recorded as a warning and counted. It failed once in the 13-15
    /// closeout and passed after a simulator restart on unchanged code; the lead is a frame read while
    /// the audit changes the text size. Only this type on these two keys is exempt; the AX5 method
    /// keeps no such exemption.
    private static func noResultsDynamicTypeFlake(_ issue: XCUIAccessibilityAuditIssue) -> String? {
        let keys: Set<String> = ["No Results for “zz”", "Check the spelling or try a new search."]
        guard issue.auditType == .dynamicType,
              keys.contains(AccessibilityAuditKey.elementKey(for: issue.element))
        else { return nil }
        return "D13-08 intermittent dynamicType on the no-results texts"
    }

    func test_historySearch_active_standard_hasNoAuditIssues() throws {
        guard let app = launchWithActiveSearch(contentSizeCategory: nil) else { return }
        let systemControls = HistoryAuditSystemControls.exemption(in: app)
        try assertNoAuditIssues(in: app, types: .all, screen: "HistorySearch", variant: "standard",
                                ignoreTabBarOccludedContent: true,
                                exemptSystemControl: { systemControls($0) ?? Self.noResultsDynamicTypeFlake($0) })
    }

    func test_historySearch_active_ax5_hasNoAuditIssues() throws {
        guard let app = launchWithActiveSearch(contentSizeCategory: AuditLaunch.ax5Category) else { return }
        try assertNoAuditIssues(in: app, types: .all, screen: "HistorySearch", variant: "ax5",
                                ignoreTabBarOccludedContent: true,
                                exemptSystemControl: HistoryAuditSystemControls.exemption(in: app))
    }
}
