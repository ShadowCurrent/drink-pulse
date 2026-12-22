import Foundation

/// The content of one recovered copy as plain values (REC-08). It carries no URL, no version and
/// no other store detail (D-01), so nothing that holds it can reach the original files.
nonisolated struct RecoveredRecords: Sendable {
    let events: [ExportRecord]
    let templates: [TemplateRecord]
    let profile: ProfileRecord?

    /// Nothing to bring back: no drink, no template and no profile (D-09).
    var isEmpty: Bool { events.isEmpty && templates.isEmpty && profile == nil }

    /// First to last drink. A date the app cannot use is left out, because one wrong year would
    /// make the range meaningless. Nil when no drink has a usable date.
    var dateRange: ClosedRange<Date>? {
        let dates = events.map(\.consumptionDate).filter { ImportValidation.isValidDate($0) }
        guard let first = dates.min(), let last = dates.max() else { return nil }
        return first...last
    }
}
