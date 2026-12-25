import Foundation

// MARK: - Period scope

enum InsightsPeriod: String, CaseIterable, Hashable {
    case week, month, year, allTime

    var localizedLabel: String {
        switch self {
        case .week:    return String(localized: "insights.period.week")
        case .month:   return String(localized: "insights.period.month")
        case .year:    return String(localized: "insights.period.year")
        case .allTime: return String(localized: "insights.period.allTime")
        }
    }

    func offset(for date: Date, relativeTo now: Date, calendar: Calendar) -> Int {
        switch self {
        case .week:
            guard let eventWeek = calendar.dateInterval(of: .weekOfYear, for: date)?.start,
                  let nowWeek   = calendar.dateInterval(of: .weekOfYear, for: now)?.start
            else { return 0 }
            return calendar.dateComponents([.weekOfYear], from: nowWeek, to: eventWeek).weekOfYear ?? 0
        case .month:
            let eComps = calendar.dateComponents([.year, .month], from: date)
            let nComps = calendar.dateComponents([.year, .month], from: now)
            guard let eStart = calendar.date(from: eComps),
                  let nStart  = calendar.date(from: nComps) else { return 0 }
            return calendar.dateComponents([.month], from: nStart, to: eStart).month ?? 0
        case .year:
            return calendar.component(.year, from: date) - calendar.component(.year, from: now)
        case .allTime:
            return 0
        }
    }

    func dateRange(offset: Int, now: Date, calendar: Calendar) -> ClosedRange<Date> {
        switch self {
        case .week:
            guard let weekInterval = calendar.dateInterval(of: .weekOfYear, for: now) else {
                return now...now
            }
            guard let start = calendar.date(byAdding: .weekOfYear, value: offset, to: weekInterval.start) else {
                return now...now
            }
            let end = calendar.date(byAdding: .day, value: 6, to: start) ?? start
            let endOfDay = calendar.date(bySettingHour: 23, minute: 59, second: 59, of: end) ?? end
            return start...endOfDay

        case .month:
            let base = calendar.dateComponents([.year, .month], from: now)
            guard let baseStart = calendar.date(from: base),
                  let shifted = calendar.date(byAdding: .month, value: offset, to: baseStart),
                  let interval = calendar.dateInterval(of: .month, for: shifted)
            else { return now...now }
            let endOfDay = calendar.date(byAdding: .second, value: -1, to: interval.end) ?? interval.end
            return interval.start...endOfDay

        case .year:
            let base = calendar.dateComponents([.year], from: now)
            guard let baseStart = calendar.date(from: base),
                  let shifted = calendar.date(byAdding: .year, value: offset, to: baseStart),
                  let interval = calendar.dateInterval(of: .year, for: shifted)
            else { return now...now }
            let endOfDay = calendar.date(byAdding: .second, value: -1, to: interval.end) ?? interval.end
            return interval.start...endOfDay

        case .allTime:
            return now...now
        }
    }

    func friendlyLabel(offset: Int, now: Date, calendar: Calendar) -> String {
        switch self {
        case .week:
            switch offset {
            case 0:  return String(localized: "insights.nav.thisWeek")
            case -1: return String(localized: "insights.nav.lastWeek")
            case 1:  return String(localized: "insights.nav.nextWeek")
            default: return String(format: String(localized: "insights.nav.weeksAgo"), -offset)
            }
        case .month:
            switch offset {
            case 0:  return String(localized: "insights.nav.thisMonth")
            case -1: return String(localized: "insights.nav.lastMonth")
            case 1:  return String(localized: "insights.nav.nextMonth")
            default:
                let range = dateRange(offset: offset, now: now, calendar: calendar)
                return range.lowerBound.formatted(.dateTime.month(.wide).year().inZone(of: calendar))
            }
        case .year:
            switch offset {
            case 0:  return String(localized: "insights.nav.thisYear")
            case -1: return String(localized: "insights.nav.lastYear")
            case 1:  return String(localized: "insights.nav.nextYear")
            default: return String(format: String(localized: "insights.nav.yearsAgo"), -offset)
            }
        case .allTime:
            return String(localized: "insights.nav.allTime")
        }
    }

    func rangeLabel(offset: Int, now: Date, calendar: Calendar) -> String {
        let range = dateRange(offset: offset, now: now, calendar: calendar)
        switch self {
        case .week:
            let s = range.lowerBound.formatted(.dateTime.month(.abbreviated).day().inZone(of: calendar))
            let e = range.upperBound.formatted(.dateTime.month(.abbreviated).day().year().inZone(of: calendar))
            return "\(s) – \(e)"
        case .month:
            return range.lowerBound.formatted(.dateTime.month(.wide).year().inZone(of: calendar))
        case .year:
            return range.lowerBound.formatted(.dateTime.year().inZone(of: calendar))
        case .allTime:
            return ""
        }
    }
}
