import XCTest

/// Plan 15-03: a recovered copy from Settings to the end, on synthetic copies that the launch
/// argument `-dp_uitest_recovery` writes into a temporary folder. The live store holds two of the
/// drinks of a readable copy; the copy has three more and one that cannot be restored.
@MainActor
final class RecoveredDataUITests: RecoveryUITestCase {

    func test_settings_restoreFromACopy_showsSummary_andLeavesAQuietRow() {
        launch(.readable)
        openSettings()
        let row = app.buttons["settings.recoveredData"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Settings shows the copy")
        XCTAssertLessThan(row.frame.maxY, app.staticTexts["Profile"].firstMatch.frame.minY, "The section is the first one")
        XCTAssertTrue(row.label.hasPrefix("6 Drinks"), row.label)
        row.tap()

        XCTAssertEqual(value("recovered.new"), "3")
        XCTAssertEqual(value("recovered.existing"), "2")
        XCTAssertEqual(value("recovered.rejected"), "1")
        XCTAssertEqual(value("recovered.rejectedTemplates"), "1", "A template is not counted as a drink")
        let restore = app.buttons["recovered.restore"]
        XCTAssertEqual(restore.label, "Restore 3 Drinks")
        restore.tap()

        XCTAssertEqual(value("recovered.added"), "3")
        XCTAssertEqual(value("recovered.skipped"), "2")
        XCTAssertEqual(value("recovered.rejectedTemplates"), "1")
        XCTAssertFalse(restore.exists, "The summary replaces the button")
        // The Settings row that opened the screen is gone now; the screen must stay all the same.
        XCTAssertFalse(app.navigationBars["Settings"].waitForExistence(timeout: 2), "The screen stays until the user leaves")
        XCTAssertTrue(app.navigationBars["Recovered Data"].exists)

        goBack()
        XCTAssertTrue(row.waitForNonExistence(timeout: 5), "A handled copy has no section")
        let quiet = scrolledTo("settings.recoveredData.handled")
        XCTAssertTrue(quiet.label.contains("6 drinks. Deleted after"), quiet.label)

        openTab("History")
        XCTAssertTrue(historyRow("440 ml").waitForExistence(timeout: 10), "A restored drink is in the history")
    }

    func test_secondRestore_offersNothingNew() {
        launch(.readable)
        openCopy()
        app.buttons["recovered.restore"].tap()
        XCTAssertEqual(value("recovered.added"), "3")
        goBack()

        scrolledTo("settings.recoveredData.handled").tap()
        XCTAssertEqual(value("recovered.new"), "0")
        XCTAssertEqual(value("recovered.existing"), "5")
        XCTAssertFalse(app.buttons["recovered.restore"].exists, "Nothing to add, so no button")
        XCTAssertTrue(app.staticTexts["There is nothing new to restore from this copy."].exists)
    }

    // MARK: - Dismiss, delete, export

    func test_dismiss_movesTheCopyToTheQuietRow() {
        launch(.readable)
        openCopy()
        scrolledTo("recovered.dismiss").tap()
        let confirm = app.buttons["recovered.dismiss.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "Dismiss asks first")
        XCTAssertTrue(app.staticTexts["Dismiss this recovered data?"].exists)
        confirm.tap()

        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5), "The screen goes back")
        XCTAssertTrue(app.buttons["settings.recoveredData"].waitForNonExistence(timeout: 5))
        scrolledTo("settings.recoveredData.handled").tap()
        XCTAssertEqual(value("recovered.new"), "3", "Nothing was restored")
        XCTAssertTrue(scrolledTo("recovered.delete").exists)
        XCTAssertFalse(app.buttons["recovered.dismiss"].exists, "A handled copy cannot be dismissed again")
    }

    func test_delete_removesTheCopy_afterConfirmation() {
        launch(.readable)
        openCopy()
        scrolledTo("recovered.delete").tap()
        let confirm = app.buttons["recovered.delete.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "Delete asks first")
        let message = "This copy with 6 drinks will be permanently deleted. Drinks in the app stay. This cannot be undone."
        XCTAssertTrue(app.staticTexts[message].exists)
        confirm.tap()

        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5), "The screen goes back")
        XCTAssertTrue(app.buttons["settings.recoveredData"].waitForNonExistence(timeout: 5))
        for _ in 0..<6 { app.swipeUp() }
        XCTAssertFalse(app.buttons["settings.recoveredData.handled"].exists, "Nothing is left of the copy")
    }

    func test_unreadableCopy_offersItsActions_andNoRestore() {
        launch(.unreadable)
        openSettings()
        let row = app.buttons["settings.recoveredData"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "An unreadable copy is listed")
        XCTAssertTrue(row.label.hasPrefix("Copy That Can't Be Read"), row.label)
        row.tap()

        XCTAssertTrue(app.staticTexts["Can't Read This Copy"].waitForExistence(timeout: 5))
        for identifier in ["recovered.saveFiles", "recovered.retry", "recovered.dismiss", "recovered.delete"] {
            XCTAssertTrue(app.buttons[identifier].isEnabled, identifier)
        }
        XCTAssertFalse(app.buttons["recovered.restore"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["recovered.new"].exists, "No counts")

        app.buttons["recovered.retry"].tap()
        XCTAssertTrue(app.staticTexts["Can't Read This Copy"].waitForExistence(timeout: 10), "Still unreadable")

        app.buttons["recovered.saveFiles"].tap()
        cancelSavePanel()
        XCTAssertTrue(app.buttons["recovered.delete"].isEnabled, "A cancelled save blocks nothing")
        XCTAssertFalse(app.descendants(matching: .any)["recovered.status"].exists, "A cancelled save says nothing")
    }

    func test_export_showsTheSavePanel_andCancelChangesNothing() {
        launch(.readable)
        openCopy()
        scrolledTo("recovered.export").tap()
        cancelSavePanel()
        XCTAssertFalse(app.descendants(matching: .any)["recovered.status"].exists, "A cancelled export says nothing")
        XCTAssertTrue(app.buttons["recovered.export"].isEnabled, "A cancelled export blocks nothing")
        goBack()
        XCTAssertTrue(app.buttons["settings.recoveredData"].waitForExistence(timeout: 5), "The copy still waits for the user")
    }

    // MARK: - Helpers

    /// System UI, matched by identifier, because its language is not the app's (`ExportUITests`).
    private func cancelSavePanel() {
        let bar = app.navigationBars["FullDocumentManagerViewControllerNavigationBar"]
        XCTAssertTrue(bar.waitForExistence(timeout: 20), "The save panel should appear")
        app.swipeDown(velocity: .fast)
        XCTAssertTrue(bar.waitForNonExistence(timeout: 5), "Swiping down closes the save panel")
    }

    func openSettings() {
        openTab("Settings")
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 10))
    }

    func openCopy() {
        openSettings()
        let row = app.buttons["settings.recoveredData"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "Settings shows the copy")
        row.tap()
        XCTAssertTrue(app.navigationBars["Recovered Data"].waitForExistence(timeout: 5))
    }

    func goBack() {
        goBack(to: "Settings")
    }

    private func historyRow(_ text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
