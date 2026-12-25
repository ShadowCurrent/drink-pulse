import SwiftUI
import SwiftData

/// The History page under the UIKit header (ADR-0015): List or Calendar, chosen by
/// `HistoryHeaderState`, which the segmented control in the bar writes. The swap is immediate:
/// no picker-owned mirror state and no delay. List paging, the visible month and the selected
/// day live here, so they survive segment swaps.
struct HistoryView: View {
    let state: HistoryHeaderState

    @Query private var profiles: [UserProfile]
    @Query private var earliestEvents: [ConsumptionEvent]

    @Environment(\.dateSource) private var dateSource

    @State private var listPageLimit = HistoryViewModel.listPageSize
    @State private var visibleMonth = Date.now
    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    @State private var vm = HistoryViewModel()
    /// The calendar's title and range follow this date, so they change at midnight.
    @State private var now = Date.now
    /// The calendar of the phone, also after a change of its time zone.
    @State private var calendar = Calendar.current

    private var profile: UserProfile? { profiles.first.ifNotRemoved }

    init(state: HistoryHeaderState) {
        self.state = state

        var profileDescriptor = FetchDescriptor<UserProfile>()
        profileDescriptor.fetchLimit = 1
        _profiles = Query(profileDescriptor)

        var descriptor = FetchDescriptor<ConsumptionEvent>(
            sortBy: [SortDescriptor(\ConsumptionEvent.consumptionDate, order: .forward)]
        )
        descriptor.fetchLimit = 1
        _earliestEvents = Query(descriptor)
    }

    private var earliestEvent: ConsumptionEvent? { earliestEvents.first }

    var body: some View {
        Group {
            switch state.segment {
            case .list:
                listContent
            case .calendar:
                calendarContent
            }
        }
        .toolbar { AddDrinkToolbarItem() }
        .onChange(of: earliestEvent != nil, initial: true) { _, hasEvents in
            state.setHasEvents(hasEvents)
            // The page stays alive after a delete of all drinks, and the next drink is logged today.
            if !hasEvents {
                showToday()
                listPageLimit = HistoryViewModel.listPageSize
            }
        }
        .onCurrentDateChange { newNow, newCalendar in
            let position = HistoryCalendarPosition(selectedDay: selectedDay, visibleMonth: visibleMonth)
                .moved(from: calendar, oldNow: now, to: newCalendar, now: newNow)
            selectedDay = position.selectedDay
            visibleMonth = position.visibleMonth
            now = newNow
            calendar = newCalendar
        }
        // The system may report a new day late, and the Today button already selects it.
        .onChange(of: selectedDay) { now = dateSource.now() }
        .dp_logViewLoad("History")
    }

    private var listContent: some View {
        Group {
            if earliestEvent == nil {
                NoDrinksYetView(
                    title: String(localized: "history.emptyTitle"),
                    message: String(localized: "history.emptyDescription"),
                    systemImage: "wineglass"
                )
            } else {
                HistoryListQueryView(
                    pageLimit: listPageLimit,
                    vm: vm,
                    profile: profile,
                    onLoadMore: loadNextListPage
                )
            }
        }
    }

    private var calendarContent: some View {
        let range = vm.calendarRange(earliest: earliestEvent?.consumptionDate, now: now, calendar: calendar)
        return HistoryCalendarQueryView(
            vm: vm,
            profile: profile,
            selectedDay: $selectedDay,
            visibleMonth: $visibleMonth,
            availableRange: range,
            now: now,
            calendar: calendar
        )
        // Deleting the oldest drink can take the shown days out of the range.
        .onChange(of: range.start, initial: true) { _, start in
            if min(selectedDay, visibleMonth) < start { showToday() }
        }
    }

    private func showToday() {
        selectedDay = calendar.startOfDay(for: .now)
        visibleMonth = .now
    }

    private func loadNextListPage() {
        listPageLimit = vm.nextPageLimit(after: listPageLimit)
    }
}
