import XCTest

/// Plan 15-03: the ends of the flows that leave the app or touch the profile.
extension RecoveredDataUITests {

    /// The section works without a profile, and a restore brings the one of the copy, never a default.
    func test_withoutAProfile_restoreBringsTheProfileOfTheCopy() {
        launch(.readable, extraArguments: ["-dp_uitest_no_profile", "YES"])
        openCopy()
        let footer = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'The profile is restored too.'"))
        XCTAssertTrue(footer.firstMatch.exists)
        app.buttons["recovered.restore"].tap()
        XCTAssertEqual(value("recovered.added"), "3")
        XCTAssertEqual(value("recovered.profile"), "Restored")

        goBack()
        XCTAssertTrue(app.buttons["profile.setUp"].waitForNonExistence(timeout: 5), "The profile rows replace the prompt")
        let sex = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Sex'")).firstMatch
        XCTAssertTrue(sex.waitForExistence(timeout: 5))
        XCTAssertTrue(sex.label.contains("Female") || (sex.value as? String)?.contains("Female") == true, sex.label)
    }

    func test_export_savedFile_marksTheCopyHandled() {
        launch(.readable)
        openCopy()
        scrolledTo("recovered.export").tap()
        let name = app.textFields["DOCPicker.filenameTextField"]
        XCTAssertTrue(name.waitForExistence(timeout: 20), "The save panel should appear")
        XCTAssertTrue((name.value as? String ?? "").contains("drinkpulse-recovered-"), "\(name.value ?? "")")
        save(until: "Backup saved.")
        XCTAssertTrue(app.buttons["recovered.dismiss"].waitForNonExistence(timeout: 5), "The copy is handled")
        goBack()
        XCTAssertFalse(app.buttons["settings.recoveredData"].exists)
        scrolledTo("settings.recoveredData.handled")
    }

    func test_unreadableCopy_savedFiles_markTheCopyHandled() {
        launch(.unreadable)
        openCopy()
        app.buttons["recovered.saveFiles"].tap()
        XCTAssertTrue(savePanel.waitForExistence(timeout: 20), "The save panel should appear")
        save(until: "Copy saved.")
        XCTAssertTrue(app.buttons["recovered.dismiss"].waitForNonExistence(timeout: 5), "The copy is handled")
    }

    /// Delete All Data removes the copies, too, and no row of a removed copy stays.
    func test_deleteAllData_removesTheRowOfTheCopy() {
        launch(.readable)
        openSettings()
        XCTAssertTrue(app.buttons["settings.recoveredData"].waitForExistence(timeout: 10))
        let delete = app.buttons["Delete All Data"]
        for _ in 0..<8 where !(delete.exists && delete.isHittable) { app.swipeUp() }
        delete.tap()
        let confirm = app.alerts.buttons["Delete All"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 5))
        for _ in 0..<8 { app.swipeDown() }
        XCTAssertTrue(app.staticTexts["Profile"].firstMatch.waitForExistence(timeout: 5), "The top of Settings")
        XCTAssertFalse(app.buttons["settings.recoveredData"].exists)
    }

    // MARK: - Save panel

    private var savePanel: XCUIElement { app.navigationBars["FullDocumentManagerViewControllerNavigationBar"] }

    /// Taps Save, the last button of the panel, and replaces files of an earlier run when asked.
    private func save(until text: String) {
        // The panel gets its buttons one after another, so the last one is Save only when none is added any more.
        var count = 0
        for _ in 0..<30 {
            let current = savePanel.buttons.count
            if current > 1, current == count { break }
            count = current
            usleep(500_000)
        }
        XCTAssertGreaterThan(count, 1, "The save panel should have its buttons")
        savePanel.buttons.element(boundBy: count - 1).tap()
        let status = app.descendants(matching: .any)["recovered.status"].firstMatch
        for _ in 0..<30 where !status.exists {
            let question = app.alerts.firstMatch
            if question.exists, question.buttons.count > 1 { question.buttons.element(boundBy: 0).tap() }
            usleep(300_000)
        }
        XCTAssertTrue(status.exists, "The screen says how the export ended")
        XCTAssertEqual(status.label, text)
    }
}
