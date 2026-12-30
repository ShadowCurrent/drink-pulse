import Foundation
import CoreTransferable
import UniformTypeIdentifiers

struct BackupExport: Transferable, Sendable {
    let events: [ExportRecord]
    let templates: [TemplateRecord]
    let profile: ProfileRecord?
    let fileName: String
    /// Drinks and templates that are not in the backup, because JSON cannot hold their amount.
    let leftOutCount: Int

    @MainActor
    init(events: [ConsumptionEvent], templates: [DrinkTemplate] = [], profile: UserProfile?, date: Date = .now) {
        self.init(
            events: events.map(ExportRecord.init), templates: templates.map(TemplateRecord.init),
            profile: profile.map(ProfileRecord.init), fileName: Self.fileName(for: date)
        )
    }

    /// A recovered copy as a backup file (REC-10). A damaged copy may hold any number, so an unusable
    /// price is dropped, and a profile that JSON cannot hold gets the values a restore would give it.
    @MainActor
    init(records: RecoveredRecords, date: Date = .now) {
        let profile = records.profile.map { record in
            guard !record.bodyWeightKg.isFinite || !record.weeklyGoalGrams.isFinite else { return record }
            let profile = UserProfile()
            record.apply(to: profile)
            return ProfileRecord(from: profile)
        }
        self.init(
            events: records.events.map { $0.hasUnusablePrice ? $0.withoutPrice : $0 },
            templates: records.templates, profile: profile,
            fileName: Self.fileName(for: date, prefix: Self.recoveredPrefix)
        )
    }

    /// `JSONEncoder` throws on infinity and NaN, which would fail the whole backup. A record with such
    /// an amount is left out and counted; such a price is dropped and the record stays.
    private init(events: [ExportRecord], templates: [TemplateRecord], profile: ProfileRecord?, fileName: String) {
        self.events = events.filter { $0.volumeMl.isFinite && $0.abv.isFinite }
            .map { $0.price?.isFinite == false ? $0.withoutPrice : $0 }
        self.templates = templates.filter { $0.defaultVolumeMl.isFinite && $0.abv.isFinite }
            .map { $0.price?.isFinite == false ? $0.withoutPrice : $0 }
        self.profile = profile
        self.fileName = fileName
        self.leftOutCount = events.count - self.events.count + templates.count - self.templates.count
    }

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .json) { export in
            SentTransferredFile(try export.writeTempFile())
        }
        .suggestedFileName { $0.fileName }
    }

    func encoded() throws -> Data {
        let bundle = ExportBundle(events: events, templates: templates.isEmpty ? nil : templates, profile: profile)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(bundle)
    }

    func writeTempFile() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        try encoded().write(to: url, options: .atomic)
        return url
    }

    /// Has the time down to the second, so a second export on the same day does not replace the first.
    /// Fixed calendar and 24-hour clock: the device settings must not change the format.
    static func fileName(for date: Date, prefix: String = backupPrefix) -> String {
        let day: Date.FormatString = "\(year: .padded(4))-\(month: .twoDigits)-\(day: .twoDigits)"
        let time: Date.FormatString = """
            \(hour: .twoDigits(clock: .twentyFourHour, hourCycle: .zeroBased))-\(minute: .twoDigits)-\(second: .twoDigits)
            """
        let stamp = [day, time].map { format in
            date.formatted(.verbatim(format, locale: Locale(identifier: "en_US_POSIX"), timeZone: .current,
                                     calendar: Calendar(identifier: .gregorian)))
        }
        return "\(prefix)\(stamp.joined(separator: "_")).json"
    }
}

private nonisolated extension ExportRecord {
    var withoutPrice: ExportRecord {
        var record = self
        (record.price, record.priceCurrency) = (nil, nil)
        return record
    }
}

private nonisolated extension TemplateRecord {
    var withoutPrice: TemplateRecord {
        var record = self
        (record.price, record.priceCurrency) = (nil, nil)
        return record
    }
}
