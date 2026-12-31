import XCTest

/// Add Drink steps 1 (drink-type list) and 2 (volume, strength, amount, price) at the largest
/// accessibility text size (AX5): no clipped text, no fixed-size text, primary controls reachable.
/// Brief C016, decision D11-24.
@MainActor
final class AddDrinkDynamicTypeUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    /// Owner decision D11-28 (2026-11-16), plan 11-16: a narrow exception, NOT a mute. At AX5 the
    /// system-owned controls of the step 2 `Form` (the Volume, Strength and Amount picker rows and
    /// UIKit-hosted internals that report no element) are flagged `dynamicType` / `textClipped` even
    /// when they use only default text styles, while the same text outside a `Form` passes. The app
    /// cannot remove these controls. Exactly these element keys are tolerated, for these two audit
    /// types only; every other finding on this screen, and every finding on every other screen,
    /// still fails. Contrast, hit-region and description findings are never exempt (plans 11-17 to
    /// 11-21). The text size of this screen is judged by the owner's CHK-07 re-check.
    private static let step2SystemFormControlKeys: Set<String> = [
        "Volume", "Strength", "Amount", "none#type=nil",
    ]

    private func launchAndOpenAddDrinkAtAX5() {
        launchAndOpenAddDrink(contentSizeCategory: AuditLaunch.ax5Category)
    }

    private func launchAndOpenAddDrink(contentSizeCategory: String?) {
        app = XCUIApplication.dpMake()
        app.launchArguments += AuditLaunch.arguments(onboarding: false, contentSizeCategory: contentSizeCategory)
        app.launch()
        let homeTab = app.tabBars.buttons[UITestTabs.today]
        XCTAssertTrue(homeTab.waitForExistence(timeout: 15), "Home tab should exist")
        homeTab.tap()
        let add = app.buttons["Add Drink"]
        XCTAssertTrue(add.waitForExistence(timeout: 10), "Add Drink button should exist on Home")
        add.tap()
        XCTAssertTrue(app.navigationBars["Add Drink"].waitForExistence(timeout: 10),
                      "Add Drink sheet should be shown")
    }

    private func openBeer() {
        let beer = app.buttons["addDrink.type.beer"]
        app.scrollUntilHittable(beer)
        beer.tapWhenHittable()
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 10))
    }

    /// By the focus, not by the placeholder, which is gone once something is typed.
    private var focusedField: XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
    }

    private func assertInsideWindow(_ element: XCUIElement, _ name: String) {
        let window = app.windows.firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: 10), "\(name) should exist at AX5")
        XCTAssertTrue(element.isHittable, "\(name) must be hittable at AX5")
        XCTAssertLessThanOrEqual(
            element.frame.maxX, window.frame.maxX,
            "\(name) must not overflow the window horizontally "
            + "(maxX \(element.frame.maxX), window maxX \(window.frame.maxX))"
        )
    }

    func test_addDrinkStep1_atAX5_hasNoClippedOrFixedSizeText() throws {
        launchAndOpenAddDrinkAtAX5()
        try assertNoAuditIssuesWhileScrolling(
            in: app,
            types: [.textClipped, .dynamicType],
            screen: "Add Drink step 1",
            variant: "ax5",
            maxPages: 6,
            exemptSystemControl: AuditSearchField.exemption
        )
        assertInsideWindow(app.addDrinkCancelButton, "Cancel button")
        // The audit scrolled down the lazy list; bring the first section back into view.
        let beer = app.buttons["Beer"]
        for _ in 0..<6 where !(beer.exists && beer.isHittable) { app.swipeDown() }
        assertInsideWindow(beer, "Beer row")
    }

    func test_addDrinkStep2_atAX5_hasNoClippedOrFixedSizeText() throws {
        launchAndOpenAddDrinkAtAX5()
        // At AX5 the Wine section sits below the fold of the list.
        let wine = app.buttons["addDrink.type.wine"]
        for _ in 0..<6 where !(wine.exists && wine.isHittable) { app.swipeUp() }
        XCTAssertTrue(wine.waitForExistence(timeout: 10), "Wine row should exist")
        wine.tap()
        XCTAssertTrue(app.navigationBars["Wine"].waitForExistence(timeout: 10),
                      "Wine detail step should be shown")
        try assertNoAuditIssuesWhileScrolling(
            in: app,
            types: [.textClipped, .dynamicType],
            screen: "Add Drink step 2",
            variant: "ax5",
            maxPages: 6,
            exemptElementKeys: Self.step2SystemFormControlKeys
        )
        // The confirm button stays in the navigation bar at AX5 (D0047-6): the system Large
        // Content Viewer covers bar buttons at accessibility sizes (round 21 policy).
        assertInsideWindow(app.buttons["drinkForm.confirm"], "Confirm button")
        assertInsideWindow(app.navigationBars["Wine"].buttons["BackButton"], "Back button")
        XCTAssertEqual(Set(app.navigationBars["Wine"].buttons.allElementsBoundByIndex.map(\.identifier)),
                       ["BackButton", "drinkForm.confirm"],
                       "Step 2 offers Back and confirm only, also at AX5 (HIG multi-step sheet)")
    }

    /// The empty field has two lines for its placeholder, a typed price only those it needs. The change of
    /// height must not cost the focus or a digit, so the field is tapped once only.
    func test_priceField_atAX5_keepsTheFocusAndEveryDigit_whenItsHeightChanges() {
        launchAndOpenAddDrinkAtAX5()
        openBeer()
        let price = app.textFields["Price (optional)"]
        app.scrollUntilHittable(price)
        let emptyHeight = price.frame.height
        attachPrice("price-empty")

        price.tap()
        let focused = focusedField
        var typed = ""
        for digit in "123456789.50" {
            app.typeText(String(digit))
            typed.append(digit)
            XCTAssertEqual(focused.value as? String, typed)
            XCTAssertEqual(focused.label, "Price", "VoiceOver names the field, not only the number")
            if typed.count == 1 {
                XCTAssertGreaterThan(emptyHeight, focused.frame.height * 1.5, "Only the empty field has two lines")
                attachPrice("price-one-digit")
            }
        }
        attachPrice("price-long")

        app.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: typed.count))
        XCTAssertEqual(focused.label, "Price")
        XCTAssertEqual(focused.value as? String, "Price (optional)", "The empty field reads its placeholder again")
        XCTAssertEqual(price.frame.height, emptyHeight, accuracy: 1)
        app.typeText("7")
        XCTAssertEqual(focused.value as? String, "7")
    }

    func test_priceField_keepsItsLabel_afterTyping() {
        launchAndOpenAddDrink(contentSizeCategory: nil)
        openBeer()
        let price = app.textFields["Price (optional)"]
        app.scrollUntilHittable(price)
        XCTAssertEqual(price.label, "Price")
        price.tap()
        app.typeText("12")
        XCTAssertEqual(focusedField.value as? String, "12")
        XCTAssertEqual(focusedField.label, "Price", "VoiceOver names the field, not only the number")
    }

    func test_notesField_keepsItsLabel_afterTyping() {
        assertNotesKeepTheirLabel(contentSizeCategory: nil)
    }

    func test_notesField_atAX5_keepsItsLabel_afterTyping() {
        assertNotesKeepTheirLabel(contentSizeCategory: AuditLaunch.ax5Category)
    }

    private func assertNotesKeepTheirLabel(contentSizeCategory: String?) {
        launchAndOpenAddDrink(contentSizeCategory: contentSizeCategory)
        openBeer()
        let notes = app.textFields["e.g. Friday pub night with Anna"]
        app.scrollUntilHittable(notes)
        XCTAssertEqual(notes.label, "Notes")
        notes.tap()
        app.typeText("Party")
        XCTAssertEqual(focusedField.value as? String, "Party")
        XCTAssertEqual(focusedField.label, "Notes", "VoiceOver names the field, not only the text")
    }

    private func attachPrice(_ name: String) {
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = name
        picture.lifetime = .keepAlways
        add(picture)
    }
}
