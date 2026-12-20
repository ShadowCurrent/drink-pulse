import XCTest

/// History List search by custom name (plan-0039). The search is a UISearchController since ADR-0015.
///
/// Dataset `search`: "Guinness" today (500 ml), "Tyskie" and "Köstritzer" 200 days ago
/// (500 ml, outside the list window) and an unnamed 330 ml beer today.
/// System search controls (clear, Cancel) are matched by element type and position, never by
/// label (the simulator locale is Polish); the field and the List / Calendar control are matched
/// by identifier; scopes use the app-owned labels All / Named / Unnamed.
@MainActor
final class HistorySearchUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Launch in the test body, not in the nonisolated `setUpWithError` (Swift 6 isolation).
    private func launchAndOpenHistory() {
        app = XCUIApplication.dpMake()
        app.launchArguments += [
            "-dp_onboarding_done", "YES",
            "-dp_uitest", "YES",
            "-dp_uitest_unit", "metric",
            "-dp_uitest_dataset", "search",
        ]
        app.launch()
        let tab = app.tabBars.buttons["History"]
        XCTAssertTrue(tab.waitForExistence(timeout: 10), "History tab should exist")
        tab.tap()
    }

    // MARK: - Helpers

    private var searchField: XCUIElement {
        app.historySearchField
    }

    /// The system clear button inside the search field.
    private var clearButton: XCUIElement {
        searchField.buttons.firstMatch
    }

    /// The system Cancel button: the bar button to the right of the search field, on its row.
    private func cancelButton() -> XCUIElement? {
        let field = searchField.frame
        return app.navigationBars.buttons.allElementsBoundByIndex.first { button in
            let frame = button.frame
            return frame.minX >= field.maxX - 1 && frame.midY > field.minY && frame.midY < field.maxY
        }
    }

    private func waitForCancelButton(timeout: TimeInterval) -> XCUIElement? {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if let button = cancelButton() { return button }
            usleep(150_000)
        } while Date() < deadline
        return nil
    }

    private func row(containing substring: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", substring)).firstMatch
    }

    private func activateSearch() {
        XCTAssertTrue(searchField.waitForExistence(timeout: 10), "Search field should exist")
        searchField.tap()
    }

    private func search(_ text: String) {
        activateSearch()
        searchField.typeText(text)
    }

    private func tapScope(_ label: String) {
        let scope = app.historyScopeButton(label)
        XCTAssertTrue(scope.waitForExistence(timeout: 5), "Scope '\(label)' should be shown")
        scope.tap()
    }

    // MARK: - Tests

    func test_search_filtersListToMatchingName() throws {
        launchAndOpenHistory()
        XCTAssertTrue(row(containing: "330 ml").waitForExistence(timeout: 10),
                      "Unfiltered list should show the unnamed 330 ml row")
        search("guin")
        XCTAssertTrue(row(containing: "Guinness").waitForExistence(timeout: 5),
                      "Search 'guin' should show the Guinness row")
        XCTAssertFalse(row(containing: "330 ml").exists,
                       "Search 'guin' should hide the unnamed 330 ml row")
    }

    func test_search_findsEntryOlderThanListWindow() throws {
        launchAndOpenHistory()
        search("tysk")
        XCTAssertTrue(row(containing: "Tyskie").waitForExistence(timeout: 5),
                      "Search should find Tyskie, logged 200 days ago (outside the list window)")
    }

    /// Spelled-out umlauts match (SearchTextMatcher): "koest" finds "Köstritzer", not "Tyskie".
    func test_search_spelledOutUmlaut_findsUmlautName() throws {
        launchAndOpenHistory()
        search("koest")
        XCTAssertTrue(row(containing: "Köstritzer").waitForExistence(timeout: 5),
                      "Search 'koest' should find Köstritzer")
        XCTAssertFalse(row(containing: "Tyskie").exists, "Search 'koest' should not list Tyskie")
    }

    func test_returnKey_dismissesKeyboard_andKeepsQuery() throws {
        launchAndOpenHistory()
        search("guin\n")
        XCTAssertTrue(row(containing: "Guinness").waitForExistence(timeout: 5),
                      "Return should keep the 'guin' results")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 3),
                      "Return should dismiss the keyboard")
    }

    func test_clearButton_restoresFullList() throws {
        launchAndOpenHistory()
        search("guin")
        XCTAssertTrue(row(containing: "Guinness").waitForExistence(timeout: 5))
        XCTAssertTrue(clearButton.waitForExistence(timeout: 5), "Search field should show a clear button")
        clearButton.tap()
        XCTAssertTrue(row(containing: "330 ml").waitForExistence(timeout: 5),
                      "Clearing the query should bring the 330 ml row back")
    }

    func test_unnamedScope_withText_showsExplanation() throws {
        launchAndOpenHistory()
        activateSearch()
        tapScope("Unnamed")
        searchField.typeText("a")
        let explanation = app.staticTexts[
            "Unnamed drinks have no name to match. Switch to All or Named to search by name."
        ]
        XCTAssertTrue(explanation.waitForExistence(timeout: 5),
                      "Unnamed scope plus text should explain that unnamed drinks have no name")
    }

    func test_cancel_resetsScopeAndShowsFullList() throws {
        launchAndOpenHistory()
        activateSearch()
        tapScope("Named")
        XCTAssertTrue(app.collectionViews["history.search.results"].waitForExistence(timeout: 5),
                      "Named scope should switch to search results")
        let cancel = try XCTUnwrap(waitForCancelButton(timeout: 5), "Cancel should show while searching")
        cancel.tap()
        XCTAssertTrue(row(containing: "330 ml").waitForExistence(timeout: 5),
                      "After cancel the unnamed 330 ml row should be back")
        XCTAssertTrue(app.staticTexts["No earlier entries"].waitForExistence(timeout: 10),
                      "After cancel the paginated list should load to its end footer")
        XCTAssertFalse(app.historyScopeButton("Named").exists,
                       "After cancel the scope picker should be gone")
    }

    func test_segmentSwitch_keepsPickerInPlace_andHidesSearchInCalendar() throws {
        launchAndOpenHistory()
        let listSegment = app.historySegmentButton("List")
        XCTAssertTrue(listSegment.waitForExistence(timeout: 10))
        XCTAssertTrue(searchField.waitForExistence(timeout: 5), "List shows the search field")
        let listFrame = listSegment.frame
        app.historySegmentButton("Calendar").tap()
        XCTAssertTrue(searchField.waitForNonExistence(timeout: 5),
                      "Calendar should not show the search field")
        XCTAssertEqual(listSegment.frame.minY, listFrame.minY, accuracy: 1,
                       "The List/Calendar picker must not move when the segment changes")
        listSegment.tap()
        XCTAssertTrue(searchField.waitForExistence(timeout: 5), "List shows the search field again")
        XCTAssertEqual(listSegment.frame.minY, listFrame.minY, accuracy: 1,
                       "The picker must stay in place after returning to List")
    }

    /// ADR-0015: the results controller covers the page only while a filter is active.
    func test_search_resultsController_showsOnlyWhileFiltering() throws {
        launchAndOpenHistory()
        XCTAssertTrue(app.historyList.waitForExistence(timeout: 10), "Idle: the list page shows")
        XCTAssertFalse(app.historySearchResults.exists, "Idle: no search results yet")
        XCTAssertFalse(app.historyScopeButton("Named").exists, "Idle: the scope bar is hidden")

        activateSearch()
        for label in ["All", "Named", "Unnamed"] {
            XCTAssertTrue(app.historyScopeButton(label).waitForExistence(timeout: 5),
                          "Active search without text shows the '\(label)' scope")
        }
        XCTAssertTrue(app.historyList.exists, "Active search without text keeps the list page")
        XCTAssertFalse(app.historySearchResults.exists, "Active search without text shows no results page")

        searchField.typeText("guin")
        XCTAssertTrue(app.historySearchResults.waitForExistence(timeout: 5),
                      "Typing a filter shows the results page")
        XCTAssertTrue(app.historySearchResultsHost.exists, "The results controller view is present")
        XCTAssertTrue(app.historyList.waitForNonExistence(timeout: 5),
                      "The covered list page is hidden from accessibility while results show")

        let clear = clearButton
        XCTAssertTrue(clear.waitForExistence(timeout: 5), "Clear button should show for a non-empty query")
        clear.tap()
        XCTAssertTrue(app.historySearchResults.waitForNonExistence(timeout: 5),
                      "Clearing the text removes the results page")
        XCTAssertTrue(app.historyList.waitForExistence(timeout: 5), "Clearing the text brings the list back")
    }

    func test_tapSearchResult_pushesEditDrink_andBackKeepsFilter() throws {
        launchAndOpenHistory()
        search("guin")
        let guinness = row(containing: "Guinness")
        XCTAssertTrue(guinness.waitForExistence(timeout: 5), "Search 'guin' should show Guinness")
        guinness.tap()

        let editBar = app.navigationBars["Edit Drink"]
        XCTAssertTrue(editBar.waitForExistence(timeout: 5), "Tapping a result pushes Edit Drink")
        let back = editBar.buttons["BackButton"]
        XCTAssertTrue(back.waitForExistence(timeout: 5), "The pushed Edit Drink shows the system Back button")
        back.tap()

        XCTAssertTrue(editBar.waitForNonExistence(timeout: 5), "Back leaves Edit Drink")
        XCTAssertTrue(row(containing: "Guinness").waitForExistence(timeout: 5),
                      "After Back the Guinness result is still listed")
        XCTAssertFalse(row(containing: "330 ml").exists,
                       "After Back the filter is still active: the unnamed 330 ml row stays hidden")
    }

    /// Review focus 3: the same row actions on search results; a deleted row leaves the results.
    func test_swipeDelete_onSearchResult_removesIt() throws {
        launchAndOpenHistory()
        search("guin")
        let guinness = row(containing: "Guinness")
        XCTAssertTrue(guinness.waitForExistence(timeout: 5), "Search should show Guinness")
        guinness.swipeLeft()
        let delete = app.buttons["history.row.delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 5), "Swipe on a result should reveal Delete")
        delete.tap()
        XCTAssertTrue(guinness.waitForNonExistence(timeout: 5), "The deleted row should leave the results")
    }
}
