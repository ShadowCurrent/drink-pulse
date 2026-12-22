import Foundation
import CoreTransferable
import UniformTypeIdentifiers

struct BackupExport: Transferable, Sendable {
    let events: [ExportRecord]
    let templates: [TemplateRecord]
    let profile: ProfileRecord?
    let fileName: String
    /// Drinks (and templates of a recovered copy) that are not in the backup, because JSON cannot
    /// hold their amount.
    let leftOutCount: Int

    @MainActor
    init(events: [ConsumptionEvent], templates: [DrinkTemplate] = [], profile: UserProfile?, date: Date = .now) {
        // `JSONEncoder` throws on infinity and NaN, which would fail the whole backup.
        let exportable = events.filter { $0.volumeMl.isFinite && $0.abv.isFinite }
        self.events = exportable.map(ExportRecord.init)
        self.templates = templates.map(TemplateRecord.init)
        self.profile = profile.map(ProfileRecord.init)
        self.fileName = Self.fileName(for: date)
        self.leftOutCount = events.count - exportable.count
    }

    /// A recovered copy as a backup file (REC-10). A damaged copy may hold any number, so every value
    /// that would fail the whole file is left out or, in the profile, replaced as a restore does.
    @MainActor
    init(records: RecoveredRecords, date: Date = .now) {
        let exportable = records.events.filter { $0.volumeMl.isFinite && $0.abv.isFinite }
        self.events = exportable.map { record in
            var record = record
            if record.hasUnusablePrice {
                record.price = nil
                record.priceCurrency = nil
            }
            return record
        }
        self.templates = records.templates.filter { $0.defaultVolumeMl.isFinite && $0.abv.isFinite }
        self.profile = records.profile.map { record in
            guard !record.bodyWeightKg.isFinite || !record.weeklyGoalGrams.isFinite else { return record }
            let profile = UserProfile()
            record.apply(to: profile)
            return ProfileRecord(from: profile)
        }
        self.fileName = Self.fileName(for: date, prefix: "drinkpulse-recovered-")
        self.leftOutCount = records.events.count - exportable.count + records.templates.count - templates.count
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

    static func fileName(for date: Date, prefix: String = "drinkpulse-backup-") -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        return "\(prefix)\(fmt.string(from: date)).json"
    }
}
