import Testing
import Foundation
@testable import drinkpulse

@MainActor
struct HistoryHeaderStateTests {

    // MARK: - Fresh state

    @Test func test_freshState_startsOnListWithNoSearch() {
        let state = HistoryHeaderState()
        #expect(state.segment == .list)
        #expect(state.searchText.isEmpty)
        #expect(state.scope == .all)
        #expect(state.filter.isActive == false)
        #expect(state.hasEvents == false)
        #expect(state.showsSearch == false)
        #expect(state.showsSearchResults == false)
        #expect(state.segmentIndex == 0)
        #expect(state.scopeIndex == 0)
    }

    @Test func test_initialSegmentCalendar_hasSegmentIndexOne() {
        let state = HistoryHeaderState(segment: .calendar)
        #expect(state.segmentIndex == 1)
    }

    @Test func test_showsSearch_isFalse_onCalendarEvenWithEvents() {
        let state = HistoryHeaderState(segment: .calendar)
        state.setHasEvents(true)
        #expect(state.showsSearch == false)
    }

    // MARK: - showsSearch / showsSearchResults

    @Test func test_showsSearch_isTrue_onListWithEvents() {
        let state = HistoryHeaderState()
        state.setHasEvents(true)
        #expect(state.showsSearch)
    }

    @Test func test_showsSearch_isFalse_onListWithoutEvents() {
        let state = HistoryHeaderState()
        #expect(state.showsSearch == false)
    }

    @Test func test_showsSearchResults_isTrue_whenTextIsEntered() {
        let state = HistoryHeaderState()
        state.setHasEvents(true)
        state.setSearchText("guin")
        #expect(state.showsSearchResults)
    }

    @Test func test_showsSearchResults_isFalse_forWhitespaceOnlyText() {
        let state = HistoryHeaderState()
        state.setHasEvents(true)
        state.setSearchText("   ")
        #expect(state.showsSearchResults == false)
    }

    @Test func test_showsSearchResults_isTrue_forNamedScopeWithEmptyText() {
        let state = HistoryHeaderState()
        state.setHasEvents(true)
        state.setScope(index: 1)
        #expect(state.showsSearchResults)
    }

    @Test func test_showsSearchResults_isFalse_forAllScopeWithEmptyText() {
        let state = HistoryHeaderState()
        state.setHasEvents(true)
        state.setScope(index: 0)
        #expect(state.showsSearchResults == false)
    }

    @Test func test_showsSearchResults_isFalse_withoutEvents() {
        let state = HistoryHeaderState()
        state.setSearchText("guin")
        #expect(state.showsSearchResults == false)
    }

    // MARK: - Segment selection

    @Test func test_selectCalendar_resetsTextAndScope() {
        let state = HistoryHeaderState()
        state.setHasEvents(true)
        state.setSearchText("guin")
        state.setScope(index: 1)
        state.select(.calendar)
        #expect(state.searchText.isEmpty)
        #expect(state.scope == .all)
        #expect(state.segment == .calendar)
    }

    @Test func test_selectListAgain_leavesSearchEmpty() {
        let state = HistoryHeaderState()
        state.setHasEvents(true)
        state.setSearchText("guin")
        state.select(.calendar)
        state.select(.list)
        #expect(state.segment == .list)
        #expect(state.searchText.isEmpty)
        #expect(state.scope == .all)
    }

    @Test func test_selectSameSegment_isNoOp() {
        let state = HistoryHeaderState()
        state.setHasEvents(true)
        state.setSearchText("guin")
        state.select(.list)
        #expect(state.searchText == "guin")
    }

    @Test func test_selectSegmentIndex_mapsZeroAndOne() {
        let state = HistoryHeaderState()
        state.select(segmentIndex: 1)
        #expect(state.segment == .calendar)
        state.select(segmentIndex: 0)
        #expect(state.segment == .list)
    }

    @Test func test_selectSegmentIndex_ignoresOutOfRange() {
        let state = HistoryHeaderState()
        state.select(segmentIndex: 2)
        #expect(state.segment == .list)
        state.select(segmentIndex: -1)
        #expect(state.segment == .list)
    }

    // MARK: - Scope

    @Test func test_setScopeIndex_mapsNamedAndUnnamed() {
        let state = HistoryHeaderState()
        state.setScope(index: 1)
        #expect(state.scope == .named)
        #expect(state.scopeIndex == 1)
        state.setScope(index: 2)
        #expect(state.scope == .unnamed)
        #expect(state.scopeIndex == 2)
    }

    @Test func test_setScopeIndex_ignoresOutOfRange() {
        let state = HistoryHeaderState()
        state.setScope(index: 1)
        state.setScope(index: 3)
        #expect(state.scope == .named)
        state.setScope(index: -1)
        #expect(state.scope == .named)
    }

    // MARK: - Availability callback

    @Test func test_availabilityCallback_firesOnEachShowsSearchFlip() {
        let state = HistoryHeaderState()
        var calls = 0
        state.onSearchAvailabilityChange = { calls += 1 }
        state.setHasEvents(true)
        #expect(calls == 1)
        state.select(.calendar)
        #expect(calls == 2)
        state.select(.list)
        #expect(calls == 3)
    }

    @Test func test_availabilityCallback_doesNotFire_forTextOrScopeChanges() {
        let state = HistoryHeaderState()
        state.setHasEvents(true)
        var calls = 0
        state.onSearchAvailabilityChange = { calls += 1 }
        state.setSearchText("guin")
        state.setScope(index: 2)
        #expect(calls == 0)
    }

    @Test func test_availabilityCallback_doesNotFire_forSameSegmentOrSameHasEvents() {
        let state = HistoryHeaderState()
        state.setHasEvents(true)
        var calls = 0
        state.onSearchAvailabilityChange = { calls += 1 }
        state.select(.list)
        state.setHasEvents(true)
        #expect(calls == 0)
    }

    @Test func test_availabilityCallback_doesNotFire_whenHasEventsFlipsOnCalendar() {
        let state = HistoryHeaderState(segment: .calendar)
        var calls = 0
        state.onSearchAvailabilityChange = { calls += 1 }
        state.setHasEvents(true)
        state.setHasEvents(false)
        #expect(calls == 0)
    }

    // MARK: - resetSearch

    @Test func test_resetSearch_clearsTextAndScopeWithoutCallback() {
        let state = HistoryHeaderState()
        state.setHasEvents(true)
        state.setSearchText("guin")
        state.setScope(index: 1)
        var calls = 0
        state.onSearchAvailabilityChange = { calls += 1 }
        state.resetSearch()
        #expect(state.searchText.isEmpty)
        #expect(state.scope == .all)
        #expect(calls == 0)
    }

    // MARK: - Accessibility identifiers

    @Test func test_accessibilityIDs_areNonEmptyDistinctAndPrefixed() {
        let ids = [
            HistoryAccessibilityID.segment, HistoryAccessibilityID.searchBar,
            HistoryAccessibilityID.searchField, HistoryAccessibilityID.searchResultsHost,
            HistoryAccessibilityID.list,
        ]
        #expect(ids.allSatisfy { !$0.isEmpty && $0.hasPrefix("history.") })
        #expect(Set(ids).count == ids.count)
    }
}
