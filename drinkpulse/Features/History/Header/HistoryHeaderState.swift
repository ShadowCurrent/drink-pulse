import Observation

/// State the UIKit bar items write and the hosted SwiftUI pages read (ADR-0015).
///
/// The segmented control, the search bar and its scope bar belong to UIKit; the page, the search
/// results page and the controller all share this one object, so the bar and the content change
/// in the same pass. No persistence, no UIKit types: it is plain, testable state.
@MainActor @Observable
final class HistoryHeaderState {
    private(set) var segment: HistorySegment
    private(set) var searchText = ""
    private(set) var scope: HistorySearchScope = .all
    private(set) var hasEvents = false

    /// Called once each time `showsSearch` flips, so the controller attaches or detaches the
    /// search controller. Not observed: the page never reads it.
    @ObservationIgnored var onSearchAvailabilityChange: (@MainActor () -> Void)?

    init(segment: HistorySegment = .list) {
        self.segment = segment
    }

    var filter: HistorySearchFilter { HistorySearchFilter(text: searchText, scope: scope) }

    /// The search drawer exists only on List, and only when there is something to search.
    var showsSearch: Bool { segment == .list && hasEvents }

    /// The results controller covers the page only while the filter is active.
    var showsSearchResults: Bool { showsSearch && filter.isActive }

    var segmentIndex: Int { HistorySegment.allCases.firstIndex(of: segment) ?? 0 }
    var scopeIndex: Int { HistorySearchScope.allCases.firstIndex(of: scope) ?? 0 }

    // MARK: - Mutators

    /// Selecting the shown segment is a no-op. Leaving List clears the search.
    func select(_ newSegment: HistorySegment) {
        guard newSegment != segment else { return }
        let before = showsSearch
        segment = newSegment
        resetSearch()
        notifyIfSearchAvailabilityChanged(from: before)
    }

    /// Indexes outside the segment list are ignored, never trapped.
    func select(segmentIndex index: Int) {
        guard let newSegment = HistorySegment.allCases[safe: index] else { return }
        select(newSegment)
    }

    func setSearchText(_ text: String) {
        searchText = text
    }

    /// Indexes outside the scope list are ignored, never trapped.
    func setScope(index: Int) {
        guard let newScope = HistorySearchScope.allCases[safe: index] else { return }
        scope = newScope
    }

    func setHasEvents(_ value: Bool) {
        guard value != hasEvents else { return }
        let before = showsSearch
        hasEvents = value
        notifyIfSearchAvailabilityChanged(from: before)
    }

    /// Clears the text and the scope. Does not notify: the search stays attached.
    func resetSearch() {
        searchText = ""
        scope = .all
    }

    private func notifyIfSearchAvailabilityChanged(from before: Bool) {
        if showsSearch != before { onSearchAvailabilityChange?() }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
