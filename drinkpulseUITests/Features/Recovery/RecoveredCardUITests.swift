import XCTest

/// Plan 15-04: the card on Today that leads to a recovered copy, on synthetic copies.
@MainActor
final class RecoveredCardUITests: RecoveryUITestCase {

    private var card: XCUIElement { app.buttons["today.recoveredData"] }
    private var rows: XCUIElementQuery { app.buttons.matching(identifier: "recovered.list.copy") }

    func test_today_cardOpensTheCopy_restoreShowsSummary_andTheCardIsGone() {
        launch(.readable)
        XCTAssertTrue(card.waitForExistence(timeout: 15), "Today shows the card")
        let hero = app.descendants(matching: .any)["today.hero"].firstMatch
        XCTAssertLessThan(card.frame.maxY, hero.frame.minY, "The card is above the hero")
        XCTAssertLessThan(card.frame.height, hero.frame.height, "The hero stays the largest element")
        XCTAssertEqual(
            card.label, "Recovered Data, 6 drinks from an earlier copy of your data. Review and restore them."
        )
        XCTAssertEqual(app.alerts.count + app.sheets.count, 0, "Nothing interrupts the user")
        card.tap()

        XCTAssertEqual(value("recovered.new"), "3")
        app.buttons["recovered.restore"].tap()
        XCTAssertEqual(value("recovered.added"), "3")
        // The card that opened the screen is gone now; the screen must stay all the same.
        XCTAssertFalse(app.navigationBars["Today"].waitForExistence(timeout: 2), "The summary stays until the user leaves")
        XCTAssertEqual(value("recovered.added"), "3")

        goBack(to: "Today")
        XCTAssertTrue(card.waitForNonExistence(timeout: 5), "A handled copy has no card")
        XCTAssertTrue(hero.exists)
    }

    func test_today_severalCopies_openTheList_andTheListClosesWhenAllAreHandled() {
        launch(.several)
        XCTAssertTrue(card.waitForExistence(timeout: 15), "Today shows one card for all copies")
        XCTAssertEqual(app.buttons.matching(identifier: "today.recoveredData").count, 1)
        XCTAssertTrue(card.label.contains("3 earlier copies of your data. Review them one by one."), card.label)
        card.tap()

        for left in stride(from: 3, to: 0, by: -1) {
            XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: 5), "The list shows the copies")
            XCTAssertEqual(rows.count, left)
            rows.firstMatch.tap()
            scrolledTo("recovered.dismiss").tap()
            let confirm = app.buttons["recovered.dismiss.confirm"].firstMatch
            XCTAssertTrue(confirm.waitForExistence(timeout: 5))
            confirm.tap()
            XCTAssertTrue(confirm.waitForNonExistence(timeout: 5))
        }

        XCTAssertTrue(app.navigationBars["Today"].waitForExistence(timeout: 5), "The list closes by itself")
        XCTAssertFalse(card.exists, "Every copy is handled")
    }

    func test_today_cardShowsWithoutAProfile() {
        launch(.readable, extraArguments: ["-dp_uitest_no_profile", "YES"])
        XCTAssertTrue(card.waitForExistence(timeout: 15), "The card does not need a profile")
        XCTAssertTrue(app.buttons["profile.setUp"].exists, "The profile prompt stays")
        card.tap()
        XCTAssertEqual(value("recovered.new"), "3")
    }

    func test_today_noCard_forHandledAndEmptyCopies() {
        for scenario in [Scenario.handled, .empty] {
            launch(scenario)
            // The content of a copy is known once Settings has its row; an empty one never gets any.
            openTab("Settings")
            if scenario == .handled {
                scrolledTo("settings.recoveredData.handled")
            } else {
                XCTAssertFalse(app.buttons["settings.recoveredData"].waitForExistence(timeout: 3))
            }
            openTab("Today")
            XCTAssertTrue(app.descendants(matching: .any)["today.hero"].firstMatch.waitForExistence(timeout: 5))
            XCTAssertFalse(card.exists, "\(scenario.rawValue) needs nothing from the user")
        }
    }
}
