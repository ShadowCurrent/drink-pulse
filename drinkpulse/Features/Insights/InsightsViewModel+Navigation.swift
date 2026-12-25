import Foundation

extension InsightsViewModel {

    // MARK: - Navigation

    var activeOffset: Int { offset(of: period) }

    var isAllTime: Bool { period == .allTime }

    var isCurrentPeriod: Bool { activeOffset == 0 }

    var minAllowedOffset: Int {
        guard let oldest = oldestEventDate else { return 0 }
        return min(0, period.offset(for: oldest, relativeTo: now, calendar: cal))
    }

    /// 1 when a drink dated after today (plan 0055) lies in the next period, else 0.
    var maxAllowedOffset: Int { maxAllowedOffset(of: period) }

    func navigatePrev() {
        guard !isAllTime else { return }
        let next = activeOffset - 1
        guard next >= minAllowedOffset else { return }
        setOffset(next, for: period)
    }

    func navigateNext() {
        guard !isAllTime, activeOffset < maxAllowedOffset else { return }
        setOffset(activeOffset + 1, for: period)
    }

    func jumpToNow() {
        guard !isAllTime else { return }
        setOffset(0, for: period)
    }

    /// Keeps a shown next period on screen when it becomes the current one, and leaves it when its
    /// drink is gone. `oldToday` is the day that was today before, as a day of the current calendar.
    /// Current and past periods keep their offset.
    func moveNextPeriods(from oldToday: Date) {
        let today = cal.startOfDay(for: now)
        for period in [InsightsPeriod.week, .month, .year] where offset(of: period) > 0 {
            let crossed = period.offset(for: today, relativeTo: oldToday, calendar: cal)
            setOffset(min(max(offset(of: period) - crossed, 0), maxAllowedOffset(of: period)), for: period)
        }
    }

    private func offset(of period: InsightsPeriod) -> Int {
        switch period {
        case .week:    return weekOffset
        case .month:   return monthOffset
        case .year:    return yearOffset
        case .allTime: return 0
        }
    }

    private func maxAllowedOffset(of period: InsightsPeriod) -> Int {
        min(max(period.offset(for: lastDay, relativeTo: now, calendar: cal), 0), 1)
    }
}
