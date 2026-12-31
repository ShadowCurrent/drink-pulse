import XCTest

/// Accessibility audits of everything templates added (plan 0057): Add Drink step 1 in both layouts and
/// with everything hidden, Drink List, the template form with its icon picker, and the switch in step 2.
///
/// Every audit type, light and dark at the default text size and light at AX5; every reported issue fails
/// the test. The only exemptions are those that Add Drink already has: the system search field on step 1.
@MainActor
final class TemplatesAccessibilityAuditUITests: XCTestCase {
    private enum Variant: String {
        case standard, dark, ax5
    }

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        // Collect every issue of a pass; each is its own failure.
        continueAfterFailure = true
    }

    // MARK: - Step 1

    func test_ownSection_standard_hasNoAuditIssues() throws { try auditOwnSection(.standard) }
    func test_ownSection_dark_hasNoAuditIssues() throws { try auditOwnSection(.dark) }
    func test_ownSection_ax5_hasNoAuditIssues() throws { try auditOwnSection(.ax5) }

    private func auditOwnSection(_ variant: Variant) throws {
        guard openAddDrink(variant), isShown(app.staticTexts["addDrink.section.templates"]) else { return }
        try auditStep1("Add Drink own section", variant)
    }

    func test_byCategory_standard_hasNoAuditIssues() throws { try auditByCategory(.standard) }
    func test_byCategory_dark_hasNoAuditIssues() throws { try auditByCategory(.dark) }
    func test_byCategory_ax5_hasNoAuditIssues() throws { try auditByCategory(.ax5) }

    /// At AX5 without Recent, so that a type and the template below it are in view.
    private func auditByCategory(_ variant: Variant) throws {
        let arguments = ["-dp_uitest_template_layout", "byCategory"]
            + (variant == .ax5 ? ["-dp_uitest_hide_recent", "YES"] : [])
        guard openAddDrink(variant, arguments), isShown(app.buttons["addDrink.templateRow"].firstMatch) else { return }
        try auditStep1("Add Drink by category", variant)
    }

    func test_allHidden_standard_hasNoAuditIssues() throws { try auditAllHidden(.standard) }
    func test_allHidden_dark_hasNoAuditIssues() throws { try auditAllHidden(.dark) }
    func test_allHidden_ax5_hasNoAuditIssues() throws { try auditAllHidden(.ax5) }

    /// Without Recent, so that the whole hint is in view at AX5 too.
    private func auditAllHidden(_ variant: Variant) throws {
        let arguments = ["-dp_uitest_hidden_types", "all", "-dp_uitest_hide_recent", "YES"]
        guard openAddDrink(variant, arguments, dataset: "multiday"),
              isShown(app.staticTexts["addDrink.allHidden"]) else { return }
        try auditStep1("Add Drink all hidden", variant)
    }

    // MARK: - Drink List

    func test_drinkList_standard_hasNoAuditIssues() throws { try auditDrinkList(.standard) }
    func test_drinkList_dark_hasNoAuditIssues() throws { try auditDrinkList(.dark) }
    func test_drinkList_ax5_hasNoAuditIssues() throws { try auditDrinkList(.ax5) }

    /// The top with templates, then the list without any, which shows the types without scrolling: rows
    /// under the glass navigation bar fail the contrast audit.
    private func auditDrinkList(_ variant: Variant) throws {
        launch(variant)
        app.openDrinkList()
        guard isShown(app.buttons["drinkList.template"].firstMatch) else { return }
        try audit("Drink List", variant)

        app.terminate()
        launch(variant, dataset: "multiday")
        app.openDrinkList()
        guard isShown(app.buttons["drinkList.add"]) else { return }
        if variant == .ax5 { app.scrollUntilHittable(app.switches["drinkList.type.wine"]) }
        try audit("Drink List types", variant)
    }

    // MARK: - Template form

    func test_form_standard_hasNoAuditIssues() throws { try auditForm(.standard) }
    func test_form_dark_hasNoAuditIssues() throws { try auditForm(.dark) }
    func test_form_ax5_hasNoAuditIssues() throws { try auditForm(.ax5) }

    /// The top of a saved template's form, then its end with the switch and Delete.
    private func auditForm(_ variant: Variant) throws {
        guard openForm(variant) else { return }
        try audit("Template form", variant)
        let delete = app.buttons["templateForm.delete"]
        app.scrollUntilHittable(delete)
        guard isShown(delete) else { return }
        if variant != .ax5 { moveBelowTheBar(app.pickerWheels.firstMatch, bar: "Edit Template") }
        XCTAssertTrue(delete.isHittable)
        try audit("Template form end", variant)
    }

    func test_iconPicker_standard_hasNoAuditIssues() throws { try auditIconPicker(.standard) }
    func test_iconPicker_dark_hasNoAuditIssues() throws { try auditIconPicker(.dark) }
    func test_iconPicker_ax5_hasNoAuditIssues() throws { try auditIconPicker(.ax5) }

    private func auditIconPicker(_ variant: Variant) throws {
        guard openForm(variant) else { return }
        let icon = app.buttons["templateForm.icon"]
        app.scrollUntilHittable(icon)
        icon.tapWhenHittable()
        guard isShown(app.navigationBars["Icon"]),
              isShown(app.buttons["templateForm.icon.option"].firstMatch) else { return }
        try audit("Template icon", variant)
    }

    // MARK: - Step 2

    func test_switchWithoutName_standard_hasNoAuditIssues() throws { try auditSwitch(.standard, hasName: false) }
    func test_switchWithoutName_dark_hasNoAuditIssues() throws { try auditSwitch(.dark, hasName: false) }
    func test_switchWithoutName_ax5_hasNoAuditIssues() throws { try auditSwitch(.ax5, hasName: false) }
    func test_switchOn_standard_hasNoAuditIssues() throws { try auditSwitch(.standard, hasName: true) }
    func test_switchOn_dark_hasNoAuditIssues() throws { try auditSwitch(.dark, hasName: true) }
    func test_switchOn_ax5_hasNoAuditIssues() throws { try auditSwitch(.ax5, hasName: true) }

    /// Recent of "historysearch" has named drinks and the one of "templates" is an unnamed cider.
    private func auditSwitch(_ variant: Variant, hasName: Bool) throws {
        guard openAddDrink(variant, dataset: hasName ? "historysearch" : "templates") else { return }
        app.buttons["addDrink.recentRow"].firstMatch.tapWhenHittable()
        let toggle = app.switches["drinkForm.saveAsTemplate"]
        app.scrollUntilHittable(toggle)
        guard isShown(toggle) else { return }
        XCTAssertEqual(toggle.isEnabled, hasName)
        if hasName {
            tapSwitch(toggle)
            XCTAssertTrue(toggle.waitUntilValue("1"))
        } else if variant == .ax5 {
            moveBelowTheBar(app.staticTexts["Price"], bar: "Cider")
            XCTAssertTrue(toggle.isHittable)
        }
        try audit(hasName ? "Add Drink step 2 switch on" : "Add Drink step 2 switch without name", variant)
    }

    // MARK: - Helpers

    private func launch(_ variant: Variant, _ arguments: [String] = [], dataset: String = "templates") {
        pinAppearance(variant == .dark ? .dark : .light)
        app = XCUIApplication.dpMake()
        // The seed reads the first dataset argument only, so the value is replaced, not added.
        app.launchArguments += AuditLaunch
            .arguments(onboarding: false, contentSizeCategory: variant == .ax5 ? AuditLaunch.ax5Category : nil)
            .map { $0 == "multiday" ? dataset : $0 } + arguments
        app.launch()
    }

    /// False, after a recorded failure, when the screen is not reached, so that no other screen is
    /// audited in its place. The same holds for the other helpers.
    private func openAddDrink(_ variant: Variant, _ arguments: [String] = [], dataset: String = "templates") -> Bool {
        launch(variant, arguments, dataset: dataset)
        app.buttons["Add Drink"].tapWhenHittable(timeout: 15)
        return isShown(app.navigationBars["Add Drink"])
    }

    private func openForm(_ variant: Variant) -> Bool {
        launch(variant)
        app.openDrinkList()
        let row = app.templateRow("House Lager")
        app.scrollUntilHittable(row)
        row.tapWhenHittable()
        return isShown(app.navigationBars["Edit Template"])
    }

    /// Scrolls back in small steps until `element` is clear of the glass navigation bar: the audit measures
    /// the contrast of text under the bar through the glass.
    private func moveBelowTheBar(_ element: XCUIElement, bar: String) {
        let edge = app.navigationBars[bar].frame.maxY + 8
        for _ in 0..<8 where !element.exists || element.frame.minY < edge {
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.05, dy: 0.5))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 40)),
                        withVelocity: .slow, thenHoldForDuration: 0.2)
        }
        XCTAssertGreaterThanOrEqual(element.frame.minY, edge)
    }

    private func isShown(_ element: XCUIElement) -> Bool {
        let exists = element.waitForExistence(timeout: 10)
        XCTAssertTrue(exists, "\(element) should be shown")
        return exists
    }

    private func auditStep1(_ screen: String, _ variant: Variant) throws {
        try audit(screen, variant, exemptSystemControl: AuditSearchField.exemption)
    }

    private func audit(
        _ screen: String, _ variant: Variant,
        exemptSystemControl: ((XCUIAccessibilityAuditIssue) -> String?)? = nil
    ) throws {
        attachScreen(screen, variant)
        try assertNoAuditIssues(in: app, types: .all, screen: screen, variant: variant.rawValue,
                                exemptSystemControl: exemptSystemControl)
    }

    /// The picture shows what a finding is about.
    private func attachScreen(_ screen: String, _ variant: Variant) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = "\(variant.rawValue)-\(screen)".replacingOccurrences(of: " ", with: "-")
        picture.lifetime = .keepAlways
        add(picture)
    }
}
