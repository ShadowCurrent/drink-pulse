import XCTest

/// Plan 15-03 Task 4: every audit type on the preview, the summary and the unreadable screen.
extension RecoveredDataUITests {

    func test_recoveredData_accessibilityAudit() throws {
        try auditScreens(variant: "standard")
    }

    func test_recoveredData_accessibilityAudit_dark() throws {
        try auditScreens(variant: "dark", appearance: .dark)
    }

    func test_recoveredData_accessibilityAudit_ax5() throws {
        try auditScreens(variant: "ax5", contentSizeCategory: AuditLaunch.ax5Category)
    }

    private func auditScreens(
        variant: String, appearance: XCUIDevice.Appearance = .light, contentSizeCategory: String? = nil
    ) throws {
        pinAppearance(appearance)
        var arguments = ["-dp_color_scheme", "system"]
        if let contentSizeCategory { arguments += ["-UIPreferredContentSizeCategoryName", contentSizeCategory] }

        launch(.readable, extraArguments: arguments)
        openCopy()
        // Report every issue of every screen, not only the first one.
        continueAfterFailure = true
        if contentSizeCategory == nil {
            try expectLeavingTextFindings { try audit("Recovered preview", variant: variant) }
        } else {
            try audit("Recovered preview", variant: variant)
        }
        backToTop()
        scrolledTo("recovered.restore").tap()
        XCTAssertEqual(value("recovered.added"), "3")
        backToTop()
        try audit("Recovered summary", variant: variant)

        continueAfterFailure = false
        launch(.unreadable, extraArguments: arguments)
        openCopy()
        continueAfterFailure = true
        try audit("Unreadable copy", variant: variant)
    }

    /// At the standard size one page shows every row but the last one, which the summary shows. At
    /// AX5 the content is some pages long. The audit scrolls back to the top, so each page is
    /// reached from there.
    private func audit(_ screen: String, variant: String) throws {
        for page in 0..<(variant == "ax5" ? 5 : 1) {
            backToTop()
            for _ in 0..<page { app.swipeUp() }
            let covered = page == 0 ? [] : textsUnderTheBar()
            try assertNoAuditIssues(
                in: app, types: .all, screen: screen, variant: page == 0 ? variant : "\(variant) page \(page + 1)",
                exemptSystemControl: { self.exemption($0, isDark: variant == "dark", isScrolled: page > 0, covered: covered) }
            )
        }
    }

    /// Read before the audit, because the audit scrolls back to the top.
    private func textsUnderTheBar() -> Set<String> {
        let bar = app.navigationBars.firstMatch.frame
        let texts = app.collectionViews.staticTexts.allElementsBoundByIndex
        return Set(texts.filter { $0.frame.minY < bar.maxY && $0.frame.maxY > 0 }.map(\.label))
    }

    private func backToTop() {
        for _ in 0..<5 { app.swipeDown() }
    }

    /// The audit enlarges the text; these texts then leave the viewport and are said not to scale.
    /// The same footer has no finding on the summary, where it stays visible, nor at AX5. The owner
    /// has not decided on it, so it is an expected failure and not an exemption (as in
    /// `NoProfileUITests`). Strict: remove it when it is gone.
    private func expectLeavingTextFindings(_ run: () throws -> Void) throws {
        let elements = ["Only new drinks are added.", "recovered.dismiss", "Exported files contain your health data"]
        try XCTExpectFailure(
            "Texts that leave the viewport report dynamicType (15-03 deferred item)", strict: true, failingBlock: run
        ) { issue in
            elements.contains { issue.compactDescription.contains("type=dynamicType element=\($0)") }
        }
    }

    /// Nil for a finding that must fail the test. Everything else is recorded with its reason.
    private func exemption(
        _ issue: XCUIAccessibilityAuditIssue, isDark: Bool, isScrolled: Bool, covered: Set<String>
    ) -> String? {
        guard let element = issue.element else {
            // Seen on one of two identical pages, so no row can be named as the cause.
            if isScrolled { return "no element, on a scrolled page (15-03 deferred item)" }
            // 15-UI-SPEC "Known app-wide limitation" (owner, 2026-12-22): accent pairs in Dark.
            return isDark && issue.auditType == .contrast ? "15-UI-SPEC known limitation: accent in Dark" : nil
        }
        guard issue.auditType == .contrast else { return nil }
        // The audit went back to the top: it compares pixels where the element no longer is.
        if isScrolled, !app.frame.intersects(element.frame) { return "element off screen" }
        if covered.contains(element.label) { return "blurred under the navigation bar" }
        let identifier = element.identifier
        if isDark, ["recovered.saveFiles", "recovered.dismiss"].contains(identifier) {
            return "15-UI-SPEC known limitation: accent in Dark"
        }
        // Bordered only on the unreadable screen. Measured and reported to the owner.
        let isBordered = app.buttons["recovered.retry"].exists
        if isBordered, ["recovered.retry", "recovered.dismiss"].contains(identifier) {
            return "15-UI-SPEC accent label of a bordered button"
        }
        return nil
    }
}
