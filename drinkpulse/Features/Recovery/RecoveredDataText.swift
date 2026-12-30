import Foundation

/// One text for the eye and one for VoiceOver, which would read the dash of a range.
nonisolated struct RecoveredLine: Equatable, Sendable {
    let shown: String
    let spoken: String
}

/// Every text about recovered data that depends on a value (15-UI-SPEC, Copywriting Contract).
/// Rows use an abbreviated month and sentences the full one. "Deleted after" and never "on": the
/// copy goes at the first start after that day.
nonisolated struct RecoveredDataText {
    var locale: Locale = .autoupdatingCurrent
    var timeZone: TimeZone = .autoupdatingCurrent

    // MARK: - Rows

    func title(of content: RecoveredCopyContent) -> String {
        guard case .readable(let records) = content else { return String(localized: "recovered.row.unreadable") }
        guard !records.events.isEmpty else { return String(localized: "recovered.row.noDrinks") }
        return String(localized: "recovered.row.drinks \(records.events.count)", locale: locale)
    }

    /// The dates of the drinks, or the day the copy was set aside. Nil when neither is known.
    func detail(of content: RecoveredCopyContent, setAsideAt: Date?) -> RecoveredLine? {
        if case .readable(let records) = content, let range = records.dateRange { return dates(range) }
        guard let setAsideAt else { return nil }
        return RecoveredLine(
            shown: String(localized: "recovered.row.setAside \(shortDate(setAsideAt))"),
            spoken: String(localized: "recovered.row.setAside \(longDate(setAsideAt))")
        )
    }

    /// The second line of a handled copy. Nil without a date.
    func quietDetail(of content: RecoveredCopyContent, deletedAfter: Date?) -> String? {
        guard let deletedAfter else { return nil }
        let deletion = String(localized: "recovered.row.deletedAfter \(shortDate(deletedAfter))")
        switch content {
        case .unreadable:
            return joined([String(localized: "recovered.row.unreadable.short"), deletion])
        case .readable(let records) where records.events.isEmpty:
            return deletion
        case .readable(let records):
            return joined([String(localized: "recovered.row.count \(drinks(records.events.count))"), deletion])
        }
    }

    // MARK: - Card on Today

    /// Nil without a copy.
    func cardText(for contents: [RecoveredCopyContent]) -> String? {
        guard let content = contents.first else { return nil }
        guard contents.count == 1 else {
            return String(localized: "recovered.card.several \(contents.count)", locale: locale)
        }
        guard case .readable(let records) = content else { return String(localized: "recovered.card.unreadable") }
        guard !records.events.isEmpty else { return String(localized: "recovered.card.noDrinks") }
        return String(localized: "recovered.card.drinks \(records.events.count)", locale: locale)
    }

    // MARK: - Dates

    func dates(_ range: ClosedRange<Date>) -> RecoveredLine {
        var calendar = Calendar.autoupdatingCurrent
        calendar.timeZone = timeZone
        let first = range.lowerBound
        let last = range.upperBound
        guard !calendar.isDate(first, inSameDayAs: last) else {
            return RecoveredLine(shown: shortDate(first), spoken: longDate(first))
        }
        return RecoveredLine(
            shown: String(localized: "recovered.dates.shown \(shortDate(first)) \(shortDate(last))"),
            spoken: String(localized: "recovered.dates.spoken \(longDate(first)) \(longDate(last))")
        )
    }

    private func shortDate(_ date: Date) -> String { formatted(date, month: .abbreviated) }

    private func longDate(_ date: Date) -> String { formatted(date, month: .wide) }

    private func formatted(_ date: Date, month: Date.FormatStyle.Symbol.Month) -> String {
        var style = Date.FormatStyle.dateTime.day().month(month).year()
        style.locale = locale
        style.timeZone = timeZone
        return date.formatted(style)
    }

    // MARK: - Preview

    /// Nil when there is nothing to add: the screen then has no button.
    func restoreLabel(_ offer: RecoveredPreview.Offer) -> String? {
        switch offer {
        case .drinks(let count): String(localized: "recovered.restore.drinks \(count)", locale: locale)
        case .profile: String(localized: "recovered.restore.profile")
        case .templates: String(localized: "recovered.restore.templates")
        case .nothing: nil
        }
    }

    func comparisonFooter(_ preview: RecoveredPreview) -> String {
        switch preview.offer {
        case .drinks:
            var sentences = [String(localized: "recovered.footer.drinks")]
            switch preview.profileNote {
            case .restoredToo: sentences.append(String(localized: "recovered.footer.profileToo"))
            case .currentStays: sentences.append(String(localized: "recovered.footer.profileStays"))
            case nil: break
            }
            return joined(sentences)
        case .profile: return String(localized: "recovered.footer.profileOnly")
        case .templates: return String(localized: "recovered.footer.templatesOnly")
        case .nothing: return String(localized: "recovered.footer.nothing")
        }
    }

    func deletedAfterFooter(_ date: Date) -> String {
        String(localized: "recovered.footer.deletedAfter \(longDate(date))")
    }

    // MARK: - Summary

    /// Without a date the copy was not marked as handled, so nothing is said about its deletion.
    func summaryFooter(_ result: RestoreResult, deletedAfter: Date?) -> String {
        var sentences = [String(localized: "recovered.summary.skipped")]
        if let deletedAfter {
            sentences.append(String(localized: "recovered.summary.deletedAfter \(longDate(deletedAfter))"))
        }
        if result.rejected > 0 { sentences.append(String(localized: "recovered.summary.rejected")) }
        if result.rejectedTemplates > 0 {
            sentences.append(String(localized: "recovered.summary.rejectedTemplates"))
        }
        return joined(sentences)
    }

    func restoreAnnouncement(_ result: RestoreResult) -> String {
        let added = drinks(result.added)
        let numbers = result.rejected > 0
            ? String(
                localized: "recovered.announce.restoredWithRejected \(added) \(result.skipped) \(result.rejected)",
                locale: locale
            )
            : String(localized: "recovered.announce.restored \(added) \(result.skipped)", locale: locale)
        guard result.rejectedTemplates > 0 else { return numbers }
        // The label and the value of the row on the summary.
        let title = String(localized: "recovered.preview.rejectedTemplates")
        return joined([numbers, "\(title): \(result.rejectedTemplates.formatted(.number.locale(locale)))."])
    }

    // MARK: - Status

    static var restoreFailed: String { String(localized: "recovered.status.restoreFailed") }
    static var exportFailed: String { String(localized: "settings.data.export.error.message") }
    static var filesSaved: String { String(localized: "recovered.status.filesSaved") }
    static var filesFailed: String { String(localized: "recovered.status.filesFailed") }
    static var dismissed: String { String(localized: "recovered.announce.dismissed") }
    static var dismissFailed: String { String(localized: "recovered.status.dismissFailed") }
    static var deleted: String { String(localized: "recovered.announce.deleted") }
    static var deleteFailed: String { String(localized: "recovered.status.deleteFailed") }

    static var healthAdded: String { String(localized: "recovered.health.added") }
    static var healthIncomplete: String { String(localized: "recovered.health.incomplete") }

    static func exportSaved(leftOut: Int) -> String {
        let saved = String(localized: "recovered.status.exportSaved")
        guard leftOut > 0 else { return saved }
        return saved + " " + String(format: String(localized: "settings.data.export.success.leftOut"), leftOut)
    }

    // MARK: - Confirmations

    func dismissMessage(deletedAfter: Date) -> String {
        String(localized: "recovered.dismiss.message \(longDate(deletedAfter))")
    }

    /// Names the number of drinks when there is one to name.
    func deleteMessage(drinks count: Int?) -> String {
        guard let count, count > 0 else { return String(localized: "recovered.delete.message") }
        return String(localized: "recovered.delete.messageWithDrinks \(drinks(count))")
    }

    // MARK: - Parts

    /// "1 drink", "142 drinks", for use inside of a sentence.
    private func drinks(_ count: Int) -> String {
        String(localized: "recovered.phrase.drinks \(count)", locale: locale)
    }

    private func joined(_ sentences: [String]) -> String { sentences.joined(separator: " ") }
}
