import Foundation

extension Calendar {
    nonisolated func days(in range: ClosedRange<Date>) -> [Date] {
        var result: [Date] = []
        var current = startOfDay(for: range.lowerBound)
        let end = startOfDay(for: range.upperBound)
        while current <= end {
            result.append(current)
            guard let next = date(byAdding: .day, value: 1, to: current) else { break }
            // Where DST skips midnight, adding a day can land on 01:00, which is not a start of day.
            current = startOfDay(for: next)
        }
        return result
    }
}
