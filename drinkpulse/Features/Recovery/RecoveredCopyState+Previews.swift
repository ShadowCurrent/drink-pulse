#if DEBUG
import Foundation

/// Copies with synthetic content for the previews of the card and the list.
extension RecoveredCopyState {
    private static let setAside = Date(timeIntervalSince1970: 1_794_250_800)

    static func sample(_ id: String = "copy", drinks: Int = 142) -> RecoveredCopyState {
        let events = (0..<drinks).map { index in
            ExportRecord(from: ConsumptionEvent(
                consumptionDate: setAside.addingTimeInterval(-Double(index) * 21_600), volumeMl: 500, abv: 0.05,
                category: .beer, icon: "🍺"
            ))
        }
        let records = RecoveredRecords(
            events: events, templates: [], profile: ProfileRecord(from: UserProfile()), hasStoredIdentity: true
        )
        return sample(id, content: .readable(records))
    }

    static func unreadableSample(_ id: String = "unreadable") -> RecoveredCopyState { sample(id, content: .unreadable) }

    private static func sample(_ id: String, content: RecoveredCopyContent) -> RecoveredCopyState {
        RecoveredCopyState(
            entry: RecoveredCopyEntry(id: id, setAsideAt: setAside, handledAt: nil), content: content, pendingRead: nil
        )
    }
}
#endif
