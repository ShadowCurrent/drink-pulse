import SwiftUI
import SwiftData

/// Unpaginated History results for an active search. The fetch and the text match come
/// from `HistorySearchFilter` and cover the whole history (no list window).
struct HistorySearchResultsQueryView: View {
    @Query private var events: [ConsumptionEvent]

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.dateSource) private var dateSource
    @State private var sections: [DaySection] = []

    private let filter: HistorySearchFilter
    private let vm: HistoryViewModel
    private let profile: UserProfile?

    init(
        filter: HistorySearchFilter,
        vm: HistoryViewModel,
        profile: UserProfile?
    ) {
        _events = Query(
            filter: filter.predicate,
            sort: \ConsumptionEvent.consumptionDate,
            order: .reverse
        )
        self.filter = filter
        self.vm = vm
        self.profile = profile
    }

    private var unitContext: RowUnitContext { RowUnitContext(profile) }

    /// The fetched events whose name matches the text. The text match runs in memory, so the
    /// fetch does not change while the user types: the sections follow this list, not `events`.
    private var matchingEvents: [ConsumptionEvent] { filter.apply(to: events) }

    var body: some View {
        let matches = matchingEvents
        Group {
            if matches.isEmpty {
                // A ScrollView, not a List overlay, so the empty state can
                // grow with Dynamic Type instead of clipping (audit). Anchored to the top:
                // the page does not move above the keyboard (13-13, V4).
                ScrollView {
                    emptyState
                        .frame(maxWidth: .infinity)
                        .padding(.top, dynamicTypeSize.isAccessibilitySize ? 8 : 48)
                }
                .defaultScrollAnchor(.top)
                .brandBackground()
            } else {
                resultsList
            }
        }
        // While search is active the bar holds only glass controls, and the automatic style then blurs
        // just the status bar.
        .scrollEdgeEffectStyle(.soft, for: .top)
        .accessibilityIdentifier("history.search.results")
        .onChange(of: matches.map(\.uuid), initial: true) { _, _ in refreshSections(matches) }
        .onChange(of: matches.map(\.modifiedDate)) { _, _ in refreshSections(matches) }
        .onCurrentDateChange { refreshSections(matches, now: $0, calendar: $1) }
    }

    private var resultsList: some View {
        List {
            ForEach(sections, id: \.calendarDay) { section in
                Section {
                    ForEach(section.events, id: \.uuid) { event in
                        HistoryEventRow(event: event, unitContext: unitContext, searchQuery: filter.query)
                    }
                } header: {
                    HistoryDayHeader(
                        title: section.title,
                        total: HistoryDayTotal(events: section.events, density: unitContext.density),
                        unitContext: unitContext
                    )
                }
            }
            .brandRowBackground()
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .brandListBackground()
    }

    @ViewBuilder
    private var emptyState: some View {
        switch filter.emptyState {
        case .noMatches:
            emptyState(title: String(localized: "history.search.noResults.title \(filter.query)"),
                       description: String(localized: "history.search.noResults.description"))
        case .unnamedHasNoName:
            emptyState(title: String(localized: "history.search.unnamed.title"),
                       description: String(localized: "history.search.unnamed.description"))
        }
    }

    /// App-owned copy of `ContentUnavailableView.search(text:)`: the system description's grey
    /// fails contrast on the Frost tint at AX5 (plan 0045 Task 6), so the description uses the
    /// contrast-safe secondary ink.
    ///
    /// At accessibility sizes the icon goes and the title drops the query (the search field shows
    /// it), so the description stays above the keyboard (13-13, V4). Title and description keep one
    /// text style at every size: the audit reports `dynamicType` on a style that changes with the
    /// size. The title needs a large style: the audit checks it together with the grey icon (13-14).
    private func emptyState(title: String, description: String) -> some View {
        let isCompact = dynamicTypeSize.isAccessibilitySize
        return ContentUnavailableView {
            Label {
                Text(isCompact ? String(localized: "history.search.noResults.shortTitle") : title)
                    .font(.title2.bold())
            } icon: {
                if !isCompact {
                    Image(systemName: "magnifyingglass")
                }
            }
        } description: {
            Text(description).foregroundStyle(Color.dpSecondaryText)
        }
    }

    private func refreshSections(_ matches: [ConsumptionEvent]) {
        refreshSections(matches, now: dateSource.now(), calendar: dateSource.calendar())
    }

    private func refreshSections(_ matches: [ConsumptionEvent], now: Date, calendar: Calendar) {
        sections = vm.daySections(matches, now: now, calendar: calendar)
    }
}

#if DEBUG
#Preview("Results for \"guin\"") {
    let container = HistorySearchPreviewData.container()
    return NavigationStack {
        HistorySearchResultsQueryView(
            filter: HistorySearchFilter(text: "guin", scope: .all),
            vm: HistoryViewModel(), profile: nil
        )
    }
    .modelContainer(container)
}

#Preview("Unnamed with text") {
    NavigationStack {
        HistorySearchResultsQueryView(
            filter: HistorySearchFilter(text: "a", scope: .unnamed),
            vm: HistoryViewModel(), profile: nil
        )
    }
    .modelContainer(HistorySearchPreviewData.container())
}

#Preview("No results") {
    NavigationStack {
        HistorySearchResultsQueryView(
            filter: HistorySearchFilter(text: "zz", scope: .all),
            vm: HistoryViewModel(), profile: nil
        )
    }
    .modelContainer(HistorySearchPreviewData.container())
}

#Preview("No results AX5") {
    NavigationStack {
        HistorySearchResultsQueryView(
            filter: HistorySearchFilter(text: "zz", scope: .all),
            vm: HistoryViewModel(), profile: nil
        )
    }
    .modelContainer(HistorySearchPreviewData.container())
    .dynamicTypeSize(.accessibility5)
}
#endif
