import Foundation

/// Portions per month and drink type (plan 0053, rule 4).
nonisolated struct DrinkTypesByMonth: Equatable, Sendable {
    nonisolated enum Mode: Sendable { case year, allTime }

    nonisolated struct Month: Equatable, Sendable {
        let start: Date
        let counts: [DrinkTypeGroup: Double]

        var total: Double { counts.values.reduce(0, +) }

        func count(of type: DrinkTypeGroup) -> Double { counts[type] ?? 0 }
    }

    let months: [Month]
    let isAverage: Bool

    init?(drinks: [LoggedDrink], window: ClosedRange<Date>, today: Date, mode: Mode, calendar: Calendar) {
        guard !calendar.isDate(window.lowerBound, equalTo: window.upperBound, toGranularity: .month) else { return nil }

        var counts: [Date: [DrinkTypeGroup: Double]] = [:]
        for drink in drinks {
            guard let month = calendar.dateInterval(of: .month, for: drink.day)?.start else { continue }
            counts[month, default: [:]][drink.type, default: 0] += Double(drink.count)
        }
        func concrete(_ starts: [Date]) -> [Month] {
            starts.map { Month(start: $0, counts: counts[$0] ?? [:]) }
        }

        switch mode {
        case .year:
            guard let year = calendar.dateInterval(of: .year, for: window.upperBound) else { return nil }
            months = concrete(Self.monthStarts(from: year.start, before: year.end, calendar: calendar))
            isAverage = false
        case .allTime:
            guard let lastMonth = calendar.dateInterval(of: .month, for: window.upperBound) else { return nil }
            let starts = Self.monthStarts(from: window.lowerBound, before: lastMonth.end, calendar: calendar)
            // Full months: started on or after the first log, and over.
            let full = starts.filter { start in
                guard let end = calendar.dateInterval(of: .month, for: start)?.end else { return false }
                return start >= window.lowerBound && end <= today
            }
            let byNumber = Dictionary(grouping: full) { calendar.component(.month, from: $0) }
            isAverage = byNumber.count == 12
            months = isAverage ? byNumber.sorted { $0.key < $1.key }.compactMap { _, starts in
                guard let latest = starts.last else { return nil }
                let sums = starts.reduce(into: [DrinkTypeGroup: Double]()) { sums, start in
                    sums.merge(counts[start] ?? [:], uniquingKeysWith: +)
                }
                return Month(start: latest, counts: sums.mapValues { $0 / Double(starts.count) })
            } : concrete(starts)
            // Drinks only in a month that is not full would leave an empty chart.
            guard months.contains(where: { !$0.counts.isEmpty }) else { return nil }
        }
    }

    /// First days of the months from the month of `date` to the last one that starts before `end`.
    private static func monthStarts(from date: Date, before end: Date, calendar: Calendar) -> [Date] {
        var result: [Date] = []
        var next = calendar.dateInterval(of: .month, for: date)
        while let month = next, month.start < end {
            result.append(month.start)
            next = calendar.dateInterval(of: .month, for: month.end)
        }
        return result
    }
}
