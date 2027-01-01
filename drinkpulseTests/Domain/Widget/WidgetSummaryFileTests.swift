import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// A class, so that `deinit` can delete the folder of each test.
final class WidgetSummaryFileTests {
    private static let zone = "Europe/Warsaw"

    private let folder: URL
    private let file: WidgetSummaryFile

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "widget-summary-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        file = WidgetSummaryFile(url: folder.appending(path: "widget-summary.json"))
    }

    deinit {
        // Best effort: a folder left behind in tmp does not affect another test.
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: folder.path)
        try? FileManager.default.removeItem(at: folder)
    }

    private func summary(text: String = "20.0 g") -> WidgetSummary {
        WidgetSummary(version: WidgetSummary.currentVersion, days: [
            WidgetSummary.Day(
                start: TestZone.date(Self.zone, 2026, 12, 16, 0), end: TestZone.date(Self.zone, 2026, 12, 17, 0),
                today: .init(text: text, limitText: "24.0 g", fraction: 20.0 / 24),
                sevenDays: .init(text: "40.1 g", limitText: nil, fraction: nil),
                week: [.init(label: "M", height: 1.0 / 3, fraction: 0.1, hasAlcohol: true, isFuture: false)],
                limitHeight: 2.0 / 3, streakDays: 4, alcoholFreeDaysThisMonth: 11
            )
        ])
    }

    private func setPermissions(_ permissions: Int, of url: URL) throws {
        try FileManager.default.setAttributes([.posixPermissions: permissions], ofItemAtPath: url.path)
    }

    /// Asks the disk: a URL caches its resource values, so this makes a new one.
    private func isExcludedFromBackup() throws -> Bool? {
        try URL(filePath: file.url.path).resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup
    }

    // MARK: - Writing

    @Test func writeThenRead_returnsTheSummary() throws {
        try file.write(summary())
        #expect(file.read() == .summary(summary()))
    }

    @Test func write_replacesTheOldFile() throws {
        try file.write(summary())
        try file.write(summary(text: "33.0 g"))
        #expect(file.read() == .summary(summary(text: "33.0 g")))
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path) == ["widget-summary.json"])
    }

    /// An atomic write makes a new file, which does not have the flag of the old one.
    @Test func write_excludesTheFileFromBackup_alsoTheSecondTime() throws {
        try file.write(summary())
        #expect(try isExcludedFromBackup() == true)
        try file.write(summary(text: "33.0 g"))
        #expect(try isExcludedFromBackup() == true)
    }

    /// The flag cannot be set on a read-only file, and an atomic write keeps the permissions of the old one.
    @Test func write_whenTheBackupFlagFails_leavesNoFile_andThrows() throws {
        try file.write(summary())
        try setPermissions(0o400, of: file.url)
        #expect(throws: CocoaError.self) { try file.write(summary(text: "33.0 g")) }
        #expect(!FileManager.default.fileExists(atPath: file.url.path))
    }

    @Test func write_intoAMissingFolder_throws() {
        let lost = WidgetSummaryFile(url: folder.appending(path: "missing/widget-summary.json"))
        #expect(throws: CocoaError.self) { try lost.write(summary()) }
    }

    // MARK: - Reading

    @Test func read_withoutAFile_isMissing() {
        #expect(file.read() == .missing)
    }

    @Test(arguments: ["{", ""])
    func read_damagedFile_isMissing(content: String) throws {
        try Data(content.utf8).write(to: file.url)
        #expect(file.read() == .missing)
    }

    /// Once with the fields of this version, and once with others.
    @Test func read_otherVersion_isMissing() throws {
        var other = summary()
        other.version = 2
        try file.write(other)
        #expect(file.read() == .missing)

        try Data(#"{"version": 2, "weeks": []}"#.utf8).write(to: file.url)
        #expect(file.read() == .missing)
    }

    @Test func read_fileThatCannotBeOpened_isUnreadable() throws {
        try file.write(summary())
        try setPermissions(0o000, of: file.url)
        #expect(file.read() == .unreadable)
    }

    /// Here `fileExists` says that there is no file.
    @Test func read_fileInAFolderThatCannotBeOpened_isUnreadable() throws {
        try file.write(summary())
        try setPermissions(0o000, of: folder)
        #expect(!FileManager.default.fileExists(atPath: file.url.path))
        #expect(file.read() == .unreadable)
    }

    // MARK: - Removing

    @Test func remove_deletesTheFile_andIsFineWithoutOne() throws {
        try file.write(summary())
        try file.remove()
        #expect(file.read() == .missing)
        try file.remove()
    }

    @Test func remove_thatFails_throws() throws {
        try file.write(summary())
        try setPermissions(0o500, of: folder)
        #expect(throws: CocoaError.self) { try file.remove() }
    }

    // MARK: - Privacy

    @MainActor
    @Test func file_holdsNoNamesNotesPricesOrDrinkTimes() throws {
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let drinkTime = TestZone.date(Self.zone, 2026, 12, 16, 13, 37)
        let event = ConsumptionEvent(
            consumptionDate: drinkTime, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺",
            customName: "Secret Stout", notes: "With Alex", price: 98.76, priceCurrency: "PLN",
            timeZoneIdentifier: Self.zone
        )
        container.mainContext.insert(event)
        try file.write(WidgetSummaryBuilder.summary(
            events: [event], profile: nil, now: TestZone.date(Self.zone, 2026, 12, 16, 15),
            calendar: TestZone.calendar(Self.zone)
        ))

        let json = try String(contentsOf: file.url, encoding: .utf8)
        #expect(json.contains("19.7 g")) // the drink is in the summary
        let drinkTimes = [drinkTime.timeIntervalSinceReferenceDate, drinkTime.timeIntervalSince1970]
            .map { String(Int($0)) }
        for secret in ["Secret Stout", "With Alex", "98.76", "PLN", "🍺", "beer", "13:37"] + drinkTimes {
            #expect(!json.contains(secret), "\(secret)")
        }
    }

    // MARK: - The App Group

    /// Nil without the entitlement of the app.
    @Test func shared_isInTheAppGroup() throws {
        let shared = try #require(WidgetSummaryFile.shared())
        let group = try #require(FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.com.haniewicz.drinkpulse"
        ))
        #expect(shared.url.standardizedFileURL == group.appending(path: "widget-summary.json").standardizedFileURL)
    }
}
