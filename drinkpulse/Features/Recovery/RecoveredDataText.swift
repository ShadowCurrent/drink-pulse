import Foundation

/// One text for the eye and one for VoiceOver, which would read the dash of a range.
nonisolated struct RecoveredLine: Equatable, Sendable {
    let shown: String
    let spoken: String
}

/// Every text about recovered data that depends on a value (15-UI-SPEC, Copywriting Contract).
nonisolated struct RecoveredDataText {
    var locale: Locale = .autoupdatingCurrent
    var timeZone: TimeZone = .autoupdatingCurrent

    func title(of content: RecoveredCopyContent) -> String { "" }
    func detail(of content: RecoveredCopyContent, setAsideAt: Date?) -> RecoveredLine? { nil }
    func quietDetail(of content: RecoveredCopyContent, deletedAfter: Date?) -> String? { nil }
    func dates(_ range: ClosedRange<Date>) -> RecoveredLine { RecoveredLine(shown: "", spoken: "") }
    func restoreLabel(_ offer: RecoveredPreview.Offer) -> String? { nil }
    func comparisonFooter(_ preview: RecoveredPreview) -> String { "" }
    func summaryFooter(_ result: RestoreResult, deletedAfter: Date?) -> String { "" }
    func deletedAfterFooter(_ date: Date) -> String { "" }
    static var restoreFailed: String { "" }
    func restoreAnnouncement(_ result: RestoreResult) -> String { "" }
}
