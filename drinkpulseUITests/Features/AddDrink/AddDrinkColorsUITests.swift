import XCTest

/// The page and row colours of Add Drink (a sheet) next to Edit Drink (pushed in History). In Dark
/// Mode iOS brightens system backgrounds in sheets; with the tint of a pushed screen the Add Drink
/// page once turned slate blue and its rows hardly stood out.
///
/// XCTest, not Swift Testing: FB25692723 (see "UI tests" in AGENTS.md).
@MainActor
final class AddDrinkColorsUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func test_addDrink_dark_isOneStepBrighterThanEditDrink() throws {
        let (edit, add) = try openBothForms(appearance: "dark")
        assertClose(edit.page, [7, 10, 16], "Edit Drink page")
        assertClose(edit.row, [27, 31, 40], "Edit Drink row")
        assertClose(add.page, edit.row, "Add Drink page")
        assertClose(add.row, [43, 48, 59], "Add Drink row")
    }

    func test_addDrink_light_hasTheColoursOfEditDrink() throws {
        let (edit, add) = try openBothForms(appearance: "light")
        XCTAssertNotEqual(edit.page, edit.row, "The samples must hit the page and a row")
        assertClose(add.page, edit.page, "Add Drink page")
        assertClose(add.row, edit.row, "Add Drink row")
    }

    // MARK: - Helpers

    private struct FormColours {
        let page: [Int]
        let row: [Int]
    }

    private func openBothForms(appearance: String) throws -> (edit: FormColours, add: FormColours) {
        let app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES", "-dp_uitest", "YES", "-dp_color_scheme", appearance,
        ]
        app.launch()

        let history = app.tabBars.buttons["History"]
        XCTAssertTrue(history.waitForExistence(timeout: 15))
        history.tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "logged at")).firstMatch
        row.tapWhenHittable(timeout: 10)
        XCTAssertTrue(app.navigationBars["Edit Drink"].waitForExistence(timeout: 10))
        let edit = try formColours(in: app)
        app.navigationBars["Edit Drink"].buttons["BackButton"].tapWhenHittable()

        app.tabBars.buttons[UITestTabs.today].tapWhenHittable()
        app.buttons["Add Drink"].firstMatch.tapWhenHittable()
        app.buttons["addDrink.type.beer"].tapWhenHittable(timeout: 10)
        XCTAssertTrue(app.navigationBars["Beer"].waitForExistence(timeout: 10))
        let addDrink = try formColours(in: app)
        attachScreenshot(of: app, name: "Add Drink form \(appearance)")

        app.navigationBars["Beer"].buttons["BackButton"].tapWhenHittable()
        let beer = app.buttons["addDrink.type.beer"]
        try waitUntilHittable(beer)
        assertClose(try colour(in: app, x: 4, y: beer.frame.midY), addDrink.page, "Type list page")
        attachScreenshot(of: app, name: "Add Drink list \(appearance)")
        return (edit, addDrink)
    }

    /// Samples the page in the margin beside the Custom Name row, and the row in its padding.
    private func formColours(in app: XCUIApplication) throws -> FormColours {
        let field = app.textFields["Custom Name"]
        try waitUntilHittable(field)
        let y = field.frame.midY
        return FormColours(
            page: try colour(in: app, x: 4, y: y), row: try colour(in: app, x: field.frame.minX - 4, y: y))
    }

    private func waitUntilHittable(_ element: XCUIElement) throws {
        let hittable = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == true AND hittable == true"), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [hittable], timeout: 10), .completed, "\(element)")
    }

    private func attachScreenshot(of app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// The colour at a point of the window.
    private func colour(in app: XCUIApplication, x: CGFloat, y: CGFloat) throws -> [Int] {
        let window = app.windows.firstMatch
        let image = try XCTUnwrap(window.screenshot().image.cgImage)
        let scale = CGFloat(image.width) / window.frame.width
        return try pixel(of: image, x: Int(x * scale), y: Int(y * scale))
    }

    /// One pixel as 8-bit sRGB.
    private func pixel(of image: CGImage, x: Int, y: Int) throws -> [Int] {
        let crop = try XCTUnwrap(image.cropping(to: CGRect(x: x, y: y, width: 1, height: 1)))
        var bytes = [UInt8](repeating: 0, count: 4)
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try XCTUnwrap(CGContext(
            data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(crop, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return bytes.prefix(3).map(Int.init)
    }

    private func assertClose(
        _ colour: [Int], _ expected: [Int], _ part: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        let difference = zip(colour, expected).map { abs($0 - $1) }.max() ?? .max
        XCTAssertLessThanOrEqual(
            difference, 2, "\(part) is \(colour), expected \(expected)", file: file, line: line)
    }
}
