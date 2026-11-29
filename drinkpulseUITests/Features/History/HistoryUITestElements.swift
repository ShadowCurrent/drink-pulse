import XCTest

/// Accessibility identifiers of the History screen, mirroring `HistoryAccessibilityID` in the app
/// (ADR-0015) plus the SwiftUI identifiers History tests already use.
enum HistoryUIID {
    static let segment = "history.segment"
    static let searchBar = "history.search.bar"
    static let searchField = "history.search.field"
    static let searchResultsHost = "history.search.resultsHost"
    static let searchResults = "history.search.results"
    static let list = "history.list"
    static let calendar = "history.calendar"
}

/// History header elements, always addressed by identifier.
///
/// While search is active the scope bar is a second segmented control, so an unqualified
/// segmented-control query (or its first match) can return either control. The string subscript
/// matches identifier, title, label, value or placeholder, so only unique identifiers are used here.
@MainActor
extension XCUIApplication {
    /// The List / Calendar control in the navigation item's title view.
    var historySegment: XCUIElement {
        segmentedControls[HistoryUIID.segment]
    }

    /// The List or Calendar button of the title-view control.
    func historySegmentButton(_ label: String) -> XCUIElement {
        historySegment.buttons[label]
    }

    /// A scope-bar button (All, Named, Unnamed): any segmented control that is not the title view.
    func historyScopeButton(_ label: String) -> XCUIElement {
        segmentedControls
            .matching(NSPredicate(format: "identifier != %@", HistoryUIID.segment))
            .buttons[label]
    }

    /// The native search field of the History list.
    var historySearchField: XCUIElement {
        searchFields[HistoryUIID.searchField]
    }

    /// The paginated list page.
    var historyList: XCUIElement {
        collectionViews[HistoryUIID.list]
    }

    /// The calendar page.
    var historyCalendar: XCUIElement {
        descendants(matching: .any)[HistoryUIID.calendar]
    }

    /// The search results list, present only while a filter is active.
    var historySearchResults: XCUIElement {
        collectionViews[HistoryUIID.searchResults]
    }

    /// The view of the search results controller.
    var historySearchResultsHost: XCUIElement {
        descendants(matching: .any)[HistoryUIID.searchResultsHost]
    }
}
