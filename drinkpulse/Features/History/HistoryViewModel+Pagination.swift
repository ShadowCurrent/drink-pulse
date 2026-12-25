import Foundation

/// One loaded page of the History list: the events to show and whether older ones exist.
struct HistoryListPage: Equatable {
    let events: [ConsumptionEvent]
    let hasMore: Bool
}

/// Count-based paging for the History list. The list `@Query` fetches `listFetchLimit`
/// newest events (one more than the page limit, to learn whether older events exist);
/// each load grows the limit by one page. Apple: `FetchDescriptor.init(predicate:sortBy:)`
/// recommends `fetchLimit`/`fetchOffset` when the number of fetched models may be high.
extension HistoryViewModel {

    static let listPageSize = 50

    func listFetchLimit(pageLimit: Int) -> Int { pageLimit + 1 }

    func nextPageLimit(after pageLimit: Int) -> Int { pageLimit + Self.listPageSize }

    /// `fetched` is newest first, at most `listFetchLimit(pageLimit:)` long. When it is over the
    /// limit, a day that a drink outside of it can belong to is held back until the next page, so
    /// every shown day header total is the whole day. Such a drink is not newer than the oldest
    /// fetched one, so its own day is at most the day of that instant in UTC+14, the easternmost
    /// zone. When this holds back everything, only the day of the oldest fetched drink is hidden,
    /// and a single day bigger than the page shows the first `pageLimit` events rather than nothing.
    func listPage(
        from fetched: [ConsumptionEvent],
        pageLimit: Int,
        calendar: Calendar = .current
    ) -> HistoryListPage {
        guard fetched.count > pageLimit, let oldest = fetched.last else {
            return HistoryListPage(events: fetched, hasMore: false)
        }
        let easternmost = TimeZone(secondsFromGMT: 14 * 3600) ?? calendar.timeZone
        let lastOpenDay = calendar.day(of: oldest.consumptionDate, in: easternmost)
        var events = fetched.filter { $0.day(in: calendar) > lastOpenDay }
        if events.isEmpty {
            // Limit: a day shown here can lack a drink from a zone further east until the next page loads.
            let cutDay = oldest.day(in: calendar)
            events = fetched.filter { $0.day(in: calendar) != cutDay }
        }
        if events.isEmpty { events = Array(fetched.prefix(pageLimit)) }
        return HistoryListPage(events: events, hasMore: true)
    }
}
