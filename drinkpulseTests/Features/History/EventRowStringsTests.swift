import Testing
import Foundation
import SwiftData
@testable import drinkpulse

@MainActor
struct EventRowStringsTests {

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func beer(abv: Double = 0.05, in context: ModelContext) -> ConsumptionEvent {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let e = ConsumptionEvent(consumptionDate: date, volumeMl: 500, abv: abv,
                                 category: .beer, icon: "🍺")
        context.insert(e)
        return e
    }

    private let metricWho = RowUnitContext(alcoholUnit: .standardDrinks,
                                           guideline: .who,
                                           unitSystem: .metric)

    @Test func subtitleAndAmount_matchTheDomainFormatters() throws {
        let c = try makeContainer()
        let event = beer(in: c.mainContext)
        let strings = EventRowStrings(event: event, unitContext: metricWho)

        let expectedVolume = UnitSystem.metric.formatVolume(500)
        let expectedAbv = String(format: "%.1f%%", 5.0)
        let expectedTime = event.consumptionDate.formatted(.dateTime.hour().minute())
        let expectedMass = event.alcoholGrams(density: metricWho.density)
        let expectedAmount = AlcoholUnit.standardDrinks.formattedValue(expectedMass, guideline: .who)

        #expect(strings.subtitle == "\(expectedVolume) · \(expectedAbv) · \(expectedTime)")
        #expect(strings.amount == expectedAmount)
        #expect(strings.name == event.displayName(in: .metric))
        #expect(strings.unitLabel == AlcoholUnit.standardDrinks.unitLabel(for: .who))
    }

    @Test func accessibilityLabel_reusesTheVisibleValues() throws {
        let c = try makeContainer()
        let event = beer(in: c.mainContext)
        let strings = EventRowStrings(event: event, unitContext: metricWho)

        let volume = UnitSystem.metric.formatVolume(500)
        #expect(strings.accessibilityLabel.contains(strings.name))
        #expect(strings.accessibilityLabel.contains(volume))
        #expect(strings.accessibilityLabel.contains(strings.amount))
        #expect(strings.accessibilityLabel.contains(strings.unitLabel))
    }

    /// The phone is in Istanbul. The simulator may show 12 or 24 hours.
    @Test(arguments: ["Europe/Warsaw", "Asia/Tokyo"])
    func rowTime_isTheDrinksTime(zone: String) throws {
        let event = ConsumptionEvent(consumptionDate: TestZone.date(zone, 2026, 12, 24, 23, 30), volumeMl: 500,
                                     abv: 0.05, category: .beer, icon: "🍺", timeZoneIdentifier: zone)
        let strings = EventRowStrings(event: event, unitContext: metricWho, calendar: TestZone.calendar("Europe/Istanbul"))
        for text in [strings.subtitle, strings.accessibilityLabel] {
            #expect(text.contains("11:30") || text.contains("23:30"), "got \(text)")
        }
    }

    @Test func rowTime_withoutAZone_isThePhonesTime() throws {
        let event = ConsumptionEvent(consumptionDate: TestZone.date("Asia/Tokyo", 2026, 12, 24, 23, 30), volumeMl: 500,
                                     abv: 0.05, category: .beer, icon: "🍺", timeZoneIdentifier: nil)
        let strings = EventRowStrings(event: event, unitContext: metricWho, calendar: TestZone.calendar("Asia/Tokyo"))
        #expect(strings.subtitle.contains("11:30") || strings.subtitle.contains("23:30"), "got \(strings.subtitle)")
    }

    @Test func changingOnlyTheUnitContext_changesEveryUnitDependentString() throws {
        let c = try makeContainer()
        let event = beer(in: c.mainContext)

        let imperialGrams = RowUnitContext(alcoholUnit: .grams,
                                           guideline: .uk,
                                           unitSystem: .imperial)
        let a = EventRowStrings(event: event, unitContext: metricWho)
        let b = EventRowStrings(event: event, unitContext: imperialGrams)

        #expect(a.subtitle != b.subtitle)
        #expect(a.amount != b.amount)
        #expect(a.unitLabel != b.unitLabel)
        #expect(a != b)
    }

    @Test func accessibilityLabel_announcesANote_onlyWhenOneIsPresent() throws {
        let c = try makeContainer()
        let notePhrase = String(localized: "history.row.hasNote")

        let noted = beer(in: c.mainContext)
        noted.notes = "Shared at dinner"
        let unnoted = beer(in: c.mainContext)
        let emptyNoted = beer(in: c.mainContext)
        emptyNoted.notes = ""

        let withNote = EventRowStrings(event: noted, unitContext: metricWho)
        let withoutNote = EventRowStrings(event: unnoted, unitContext: metricWho)
        let withEmptyNote = EventRowStrings(event: emptyNoted, unitContext: metricWho)

        #expect(withNote.accessibilityLabel.hasSuffix(", \(notePhrase)"))
        #expect(withNote.accessibilityLabel.hasPrefix(withoutNote.accessibilityLabel))
        #expect(!withoutNote.accessibilityLabel.contains(notePhrase))
        #expect(withEmptyNote.accessibilityLabel == withoutNote.accessibilityLabel)
    }

    @Test func visibleFields_areUnchangedByANote() throws {
        let c = try makeContainer()

        let noted = beer(in: c.mainContext)
        noted.notes = "Shared at dinner"
        let unnoted = beer(in: c.mainContext)

        let withNote = EventRowStrings(event: noted, unitContext: metricWho)
        let withoutNote = EventRowStrings(event: unnoted, unitContext: metricWho)

        #expect(withNote.name == withoutNote.name)
        #expect(withNote.subtitle == withoutNote.subtitle)
        #expect(withNote.amount == withoutNote.amount)
        #expect(withNote.unitLabel == withoutNote.unitLabel)
    }

    @Test func storedStrength_isShownAndSpokenInFull() throws {
        let c = try makeContainer()
        let strings = EventRowStrings(event: beer(abv: 0.0525, in: c.mainContext), unitContext: metricWho)

        #expect(strings.subtitle.contains(" · 5.25% · "))
        #expect(strings.accessibilityLabel.contains("5.25 percent ABV"))
    }

    @Test func zeroAbvEvent_stillYieldsAnAmount() throws {
        let c = try makeContainer()
        let strings = EventRowStrings(event: beer(abv: 0, in: c.mainContext), unitContext: metricWho)

        #expect(strings.amount == AlcoholUnit.standardDrinks.formattedValue(0, guideline: .who))
    }

    // MARK: - Low-alcohol marker

    @Test(arguments: [
        (0.0, LowAlcoholChoice.zero, "0.0 percent ABV"),
        (0.005, LowAlcoholChoice.low, "0.5 percent ABV"),
        (0.005.nextUp, LowAlcoholChoice.low, "0.5 percent ABV"),
    ])
    func marker_replacesTheStrength_whenItSaysTheSame(
        abv: Double, marker: LowAlcoholChoice, spoken: String
    ) throws {
        let c = try makeContainer()
        let event = beer(abv: abv, in: c.mainContext)
        let strings = EventRowStrings(event: event, unitContext: metricWho)
        let time = event.consumptionDate.formatted(.dateTime.hour().minute())

        #expect(strings.marker == marker)
        #expect(strings.subtitle == "\(UnitSystem.metric.formatVolume(500)) · \(time)")
        #expect(strings.accessibilityLabel.components(separatedBy: spoken).count == 2)
        #expect(strings.accessibilityLabel.components(separatedBy: "percent").count == 2)
    }

    @Test func marker_keepsTheRealStrength_belowHalfAPercent() throws {
        let c = try makeContainer()
        let strings = EventRowStrings(event: beer(abv: 0.003, in: c.mainContext), unitContext: metricWho)

        #expect(strings.marker == .low)
        #expect(strings.subtitle.contains(" · 0.3% · "))
        #expect(strings.accessibilityLabel.components(separatedBy: "0.3 percent ABV").count == 2)
    }

    @Test func marker_isAbsent_forOtherStrengths() throws {
        let c = try makeContainer()
        let strings = EventRowStrings(event: beer(abv: 0.006, in: c.mainContext), unitContext: metricWho)

        #expect(strings.marker == nil)
        #expect(strings.subtitle.contains(" · 0.6% · "))
    }
}
