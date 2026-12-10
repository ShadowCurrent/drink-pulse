import XCTest

/// Ungated accessibility audit of Edit Drink, pushed inside History (plan 0047, Task 6): the
/// launch viewport with every audit type, standard, dark and AX5. Every reported issue fails, except
/// D13-05 on the AX5 method (see `servingRowSwap`).
@MainActor
final class EditDrinkAccessibilityAuditUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    /// Opens Edit Drink on the first seeded row, or returns nil after a recorded failure.
    private func launchAndOpenEdit(
        contentSizeCategory: String?, appearance: XCUIDevice.Appearance = .light
    ) -> XCUIApplication? {
        pinAppearance(appearance)
        let app = XCUIApplication.dpMake()
        app.launchArguments += AuditLaunch.arguments(onboarding: false, contentSizeCategory: contentSizeCategory)
        app.launch()
        let tab = app.tabBars.buttons["History"]
        guard tab.waitForExistence(timeout: 15) else {
            XCTFail("History tab should exist")
            return nil
        }
        tab.tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "logged at")).firstMatch
        guard row.waitForExistence(timeout: 10) else {
            XCTFail("A seeded History row should exist")
            return nil
        }
        row.tap()
        let shown = app.navigationBars["Edit Drink"].waitForExistence(timeout: 10)
        XCTAssertTrue(shown, "Edit Drink should be shown")
        return shown ? app : nil
    }

    /// Owner decision D13-05 (2026-12-10, plan 13-13): `dynamicType` and `textClipped` on `Volume`, on
    /// the AX5 method only, recorded as a warning and counted. The audit changes the text size, and
    /// `DrinkServingSection` swaps its rows for wheels below the accessibility sizes; with one control
    /// at every size the audit reports nothing (V1 in 13-TRIAGE.md). Every other finding still fails.
    private static func servingRowSwap(_ issue: XCUIAccessibilityAuditIssue) -> String? {
        guard issue.auditType == .dynamicType || issue.auditType == .textClipped,
              AccessibilityAuditKey.elementKey(for: issue.element) == "Volume"
        else { return nil }
        return "D13-05 serving rows/wheels swap on Volume"
    }

    func test_editDrink_standard_hasNoAuditIssues() throws {
        guard let app = launchAndOpenEdit(contentSizeCategory: nil) else { return }
        try assertNoAuditIssues(in: app, types: .all, screen: "Edit Drink", variant: "standard",
                                ignoreTabBarOccludedContent: true)
    }

    func test_editDrink_dark_hasNoAuditIssues() throws {
        guard let app = launchAndOpenEdit(contentSizeCategory: nil, appearance: .dark) else { return }
        try assertNoAuditIssues(in: app, types: .all, screen: "Edit Drink", variant: "dark",
                                ignoreTabBarOccludedContent: true)
    }

    func test_editDrink_ax5_hasNoAuditIssues() throws {
        guard let app = launchAndOpenEdit(contentSizeCategory: AuditLaunch.ax5Category) else { return }
        try assertNoAuditIssues(in: app, types: .all, screen: "Edit Drink", variant: "ax5",
                                ignoreTabBarOccludedContent: true,
                                exemptSystemControl: Self.servingRowSwap)
    }
}
