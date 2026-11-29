/// Accessibility identifiers of the UIKit-owned History header (ADR-0015). The SwiftUI
/// identifiers that already existed (history.search.results, history.calendar and so on) are
/// unchanged and stay where they are.
enum HistoryAccessibilityID {
    /// The `UISegmentedControl` in the navigation item's title view (List / Calendar).
    static let segment = "history.segment"
    /// The `UISearchBar` of the search controller.
    static let searchBar = "history.search.bar"
    /// The search bar's text field.
    static let searchField = "history.search.field"
    /// The view of the search results controller.
    static let searchResultsHost = "history.search.resultsHost"
    /// The SwiftUI `List` of the paginated History list.
    static let list = "history.list"
}
