import XCTest

/// Ungated accessibility audit of Edit Drink, pushed inside History (plan 0047, Task 6): the
/// launch viewport with every audit type, standard, dark and AX5. Every reported issue fails, except
/// D13-05 on the AX5 method (`servingRowSwap`) and `titlePushedOffScreen` on the other two.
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

    /// `dynamicType` on the "Low or No Alcohol" title, standard and dark only, recorded as a warning and
    /// counted (plan 0054). The audit enlarges the text, the sections above grow and push the title off
    /// the screen, so it is reported although it scales (the case of 13-14). Measured 2026-12-19: without
    /// the two sections above it the same row passes here, and Add Drink step 2 audits it with no exemption.
    private static func titlePushedOffScreen(_ issue: XCUIAccessibilityAuditIssue) -> String? {
        guard issue.auditType == .dynamicType,
              AccessibilityAuditKey.elementKey(for: issue.element) == "Low or No Alcohol"
        else { return nil }
        return "plan 0054 title pushed off the screen"
    }

    func test_editDrink_standard_hasNoAuditIssues() throws {
        guard let app = launchAndOpenEdit(contentSizeCategory: nil) else { return }
        try assertNoAuditIssues(in: app, types: .all, screen: "Edit Drink", variant: "standard",
                                ignoreTabBarOccludedContent: true,
                                exemptSystemControl: Self.titlePushedOffScreen)
    }

    func test_editDrink_dark_hasNoAuditIssues() throws {
        guard let app = launchAndOpenEdit(contentSizeCategory: nil, appearance: .dark) else { return }
        try assertNoAuditIssues(in: app, types: .all, screen: "Edit Drink", variant: "dark",
                                ignoreTabBarOccludedContent: true,
                                exemptSystemControl: Self.titlePushedOffScreen)
    }

    func test_editDrink_ax5_hasNoAuditIssues() throws {
        guard let app = launchAndOpenEdit(contentSizeCategory: AuditLaunch.ax5Category) else { return }
        try assertNoAuditIssues(in: app, types: .all, screen: "Edit Drink", variant: "ax5",
                                ignoreTabBarOccludedContent: true,
                                exemptSystemControl: Self.servingRowSwap)
    }
}
