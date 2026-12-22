import Foundation
import Testing
@testable import drinkpulse

/// Plan 15-01: the plain value of one recovered copy.
@MainActor
struct RecoveredRecordsTests {

    static let date = Date(timeIntervalSince1970: 1_700_000_000)

    static func drink(on date: Date = date) -> ExportRecord {
        ExportRecord(from: ConsumptionEvent(consumptionDate: date, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺"))
    }

    static func template(name: String = "Lager") -> TemplateRecord {
        TemplateRecord(from: DrinkTemplate(
            name: name, category: .beer, defaultVolumeMl: 500, abv: 0.05, icon: "mug.fill", colorHex: "#F5A623"
        ))
    }

    static func records(
        events: [ExportRecord] = [], templates: [TemplateRecord] = [], profile: ProfileRecord? = nil
    ) -> RecoveredRecords {
        RecoveredRecords(events: events, templates: templates, profile: profile)
    }

    // MARK: - Content

    @Test func records_areEmpty_onlyWithoutDrinksTemplatesAndProfile() {
        #expect(Self.records().isEmpty)
        #expect(!Self.records(events: [Self.drink()]).isEmpty)
        #expect(!Self.records(templates: [Self.template()]).isEmpty)
        #expect(!Self.records(profile: ProfileRecord(from: UserProfile())).isEmpty)
    }

    @Test func records_dateRange_ignoresInvalidDates() {
        let later = Self.date.addingTimeInterval(86_400)
        let tooOld = Date(timeIntervalSince1970: -60_000_000_000)
        let records = Self.records(events: [later, .distantFuture, Self.date, tooOld].map { Self.drink(on: $0) })
        #expect(records.dateRange == Self.date...later)
    }

    @Test func records_dateRange_isNil_withoutAValidDate() {
        #expect(Self.records(events: [Self.drink(on: .distantFuture)]).dateRange == nil)
        #expect(Self.records().dateRange == nil)
    }
}
