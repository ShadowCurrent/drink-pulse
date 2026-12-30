import Foundation
import Testing
@testable import drinkpulse

/// Plan 15-03 Task 1: the one function that decides what a restore adds. Every value is synthetic.
@MainActor
struct MergePlanTests {

    static let date = Date(timeIntervalSince1970: 1_700_000_000)

    static func id(_ number: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", number)) ?? UUID()
    }

    static func drink(
        _ number: Int? = nil, at date: Date = date, volume: Double = 500, abv: Double = 0.05, quantity: Int = 1
    ) -> ExportRecord {
        var record = ExportRecord(from: ConsumptionEvent(
            consumptionDate: date, volumeMl: volume, abv: abv, quantity: quantity, category: .beer, icon: "🍺"
        ))
        record.uuid = number.map(id)
        return record
    }

    static func current(
        _ number: Int, at date: Date = date, volume: Double = 500, abv: Double = 0.05, quantity: Int = 1
    ) -> CurrentDrink {
        CurrentDrink(uuid: id(number), date: date, volumeMl: volume, abv: abv, quantity: quantity)
    }

    static func template(_ number: Int?, name: String = "Lager", volume: Double = 500, abv: Double = 0.05) -> TemplateRecord {
        var record = TemplateRecord(from: DrinkTemplate(
            name: name, category: .beer, defaultVolumeMl: volume, abv: abv, icon: "mug.fill"
        ))
        record.uuid = number.map(id)
        return record
    }

    /// Records with stored uuids; a drink or template without a number gets a derived one.
    static func records(
        _ drinks: [ExportRecord] = [], templates: [TemplateRecord] = [], profile: ProfileRecord? = nil
    ) -> RecoveredRecords {
        RecoveredRecords(events: drinks, templates: templates, profile: profile, hasStoredIdentity: true)
    }

    private func plan(_ drinks: [ExportRecord], _ current: [CurrentDrink]) -> MergePlan {
        MergePlan.make(records: Self.records(drinks), current: CurrentData(drinks: current))
    }

    private var profile: ProfileRecord { ProfileRecord(from: UserProfile()) }

    // MARK: - Counts

    private var mixed: (drinks: [ExportRecord], current: [CurrentDrink]) {
        let drinks = [
            Self.drink(1), Self.drink(2, at: Self.date.addingTimeInterval(60)),
            Self.drink(3, volume: -1), Self.drink(4, abv: .nan), Self.drink(5, quantity: 0),
            Self.drink(at: Self.date.addingTimeInterval(120)), Self.drink(at: Self.date.addingTimeInterval(180))
        ]
        let current = [Self.current(1), Self.current(3), Self.current(90, at: Self.date.addingTimeInterval(120))]
        return (drinks, current)
    }

    @Test func plan_countsAlwaysAddUpToTheNumberOfDrinks() {
        let plan = plan(mixed.drinks, mixed.current)
        #expect(plan.newDrinks.count == 2)
        #expect(plan.existingCount == 3)
        #expect(plan.rejectedCount == 2)
        #expect(plan.newDrinks.count + plan.existingCount + plan.rejectedCount == mixed.drinks.count)
    }

    @Test func plan_doesNotDependOnRecordOrder() {
        let expected = plan(mixed.drinks, mixed.current)
        #expect(expected.newDrinks.count == 2)
        var generator = SystemRandomNumberGenerator()
        for _ in 0..<20 {
            let shuffled = plan(mixed.drinks.shuffled(using: &generator), mixed.current.shuffled(using: &generator))
            #expect(shuffled.newDrinks.map(\.uuid) == expected.newDrinks.map(\.uuid))
            #expect(shuffled.existingCount == expected.existingCount)
            #expect(shuffled.rejectedCount == expected.rejectedCount)
        }
    }

    @Test func plan_treatsAKnownUUIDAsExisting_evenWhenTheRecordIsInvalid() {
        let plan = plan([Self.drink(1, volume: -1)], [Self.current(1)])
        #expect(plan.existingCount == 1)
        #expect(plan.rejectedCount == 0)
    }

    @Test func plan_rejectsAnUnknownCategoryAndInvalidValues() {
        var unknown = Self.drink(1)
        unknown.category = "mead"
        let plan = plan([
            unknown, Self.drink(2, at: .distantFuture), Self.drink(3, volume: .infinity),
            Self.drink(4, abv: 1.5), Self.drink(5, quantity: 1_001)
        ], [])
        #expect(plan.rejectedCount == 5)
        #expect(plan.newDrinks.isEmpty)
    }

    @Test func plan_dropsOnlyAnUnusablePrice() {
        var record = Self.drink(1)
        record.price = -5
        record.priceCurrency = "EUR"
        #expect(plan([record], []).newDrinks.map(\.uuid) == [Self.id(1)])
    }

    @Test func plan_addsNothing_onlyWithoutNewDrinksTemplatesAndProfile() {
        @MainActor func addsNothing(_ records: RecoveredRecords) -> Bool {
            MergePlan.make(records: records, current: CurrentData(drinks: [Self.current(1)])).addsNothing
        }
        #expect(addsNothing(Self.records([Self.drink(1)])))
        #expect(addsNothing(Self.records([Self.drink(2, volume: 0)])))
        #expect(!addsNothing(Self.records([Self.drink(2)])))
        #expect(!addsNothing(Self.records(templates: [Self.template(1)])))
        #expect(!addsNothing(Self.records(profile: profile)))
    }

    // MARK: - Content match

    /// Owner decision 2026-12-22: only a row without a stored uuid is compared by content.
    @Test func plan_matchesByContent_onlyForAssignedIdentity() {
        let assigned = plan([Self.drink()], [Self.current(90)])
        #expect(assigned.existingCount == 1)
        #expect(assigned.newDrinks.isEmpty)

        let stored = plan([Self.drink(1)], [Self.current(90)])
        #expect(stored.existingCount == 0)
        #expect(stored.newDrinks.map(\.uuid) == [Self.id(1)])
    }

    struct Offset: Sendable, CustomTestStringConvertible {
        let testDescription: String
        var seconds: TimeInterval = 0
        var volume: Double = 500
        var abv: Double = 0
        var quantity = 1
        let matches: Bool
    }

    nonisolated static let offsets: [Offset] = [
        Offset(testDescription: "equal", matches: true),
        Offset(testDescription: "0.999 s later", seconds: 0.999, matches: true),
        Offset(testDescription: "0.999 s earlier", seconds: -0.999, matches: true),
        Offset(testDescription: "1 s later", seconds: 1, matches: false),
        Offset(testDescription: "1 s earlier", seconds: -1, matches: false),
        Offset(testDescription: "strength 0.0009 apart", abv: 0.0009, matches: true),
        Offset(testDescription: "strength 0.001 apart", abv: 0.001, matches: false),
        Offset(testDescription: "other volume", volume: 500.5, matches: false),
        Offset(testDescription: "other quantity", quantity: 2, matches: false)
    ]

    /// The rule of the JSON import; checked against it, so the two cannot drift apart.
    @Test(arguments: offsets, [0.0, 0.5])
    func plan_contentMatch_usesOneSecond_volume_strength_quantity(offset: Offset, fraction: TimeInterval) {
        let date = Self.date.addingTimeInterval(fraction)
        let there = date.addingTimeInterval(offset.seconds)
        let plan = plan(
            [Self.drink(at: date, abv: 0)],
            [Self.current(90, at: there, volume: offset.volume, abv: offset.abv, quantity: offset.quantity)]
        )
        #expect(plan.existingCount == (offset.matches ? 1 : 0))
        #expect(plan.newDrinks.count == (offset.matches ? 0 : 1))
        let event = ConsumptionEvent(
            consumptionDate: there, volumeMl: offset.volume, abv: offset.abv, quantity: offset.quantity,
            category: .beer, icon: "🍺"
        )
        #expect(DataImporter.isDuplicate(date, volumeMl: 500, abv: 0, in: [event]) == offset.matches)
    }

    /// Two equal drinks in the copy and one in the app: one of them is new.
    @Test func plan_oneCurrentDrink_matchesOneRecord() {
        let plan = plan([Self.drink(), Self.drink()], [Self.current(90)])
        #expect(plan.existingCount == 1)
        #expect(plan.newDrinks.count == 1)
    }

    /// Both rows can match the later drink, only the first one can match the earlier drink.
    @Test func plan_contentMatch_leavesALaterDrinkForALaterRow() {
        let plan = plan(
            [Self.drink(at: Self.date), Self.drink(at: Self.date.addingTimeInterval(1.2))],
            [Self.current(90, at: Self.date.addingTimeInterval(0.6)), Self.current(91, at: Self.date.addingTimeInterval(-0.6))]
        )
        #expect(plan.existingCount == 2)
    }

    /// One of two equal drinks is in the app by its uuid, so the other one is new, whichever it is.
    @Test func plan_uuidMatchesWin_beforeContentMatches() {
        let uuids = Self.records([Self.drink(), Self.drink()]).events.compactMap(\.uuid)
        #expect(uuids.count == 2)
        for known in uuids {
            let current = CurrentDrink(uuid: known, date: Self.date, volumeMl: 500, abv: 0.05, quantity: 1)
            let plan = plan([Self.drink(), Self.drink()], [current])
            #expect(plan.existingCount == 1)
            #expect(plan.newDrinks.map(\.uuid) == uuids.filter { $0 != known })
        }
    }

    /// A stored date the app cannot use must not end the process.
    @Test func plan_ignoresCurrentDrinksWithUnusableValues() {
        let broken = [Double.infinity, -.infinity, .nan, 1e300].enumerated().map { index, seconds in
            Self.current(80 + index, at: Date(timeIntervalSinceReferenceDate: seconds), volume: seconds, abv: seconds)
        }
        #expect(plan([Self.drink()], broken).newDrinks.count == 1)
    }

    // MARK: - Templates and profile

    @Test func plan_templates_onlyMissingAndValid() {
        var unknown = Self.template(3)
        unknown.category = "mead"
        let there = CurrentTemplate(uuid: Self.id(1), name: "Lager", category: "beer", volumeMl: 500, abv: 0.05)
        let plan = MergePlan.make(
            records: Self.records(templates: [
                Self.template(1), Self.template(2), unknown, Self.template(4, volume: 0), Self.template(5, abv: 2),
                Self.template(nil), Self.template(nil, name: "Stout")
            ]),
            current: CurrentData(templates: [there])
        )
        // Number 2 equals the current one but has a stored uuid; the row without one counts as existing.
        #expect(plan.newTemplates.map(\.name) == ["Lager", "Stout"])
        #expect(plan.newTemplates.first?.uuid == Self.id(2))
    }

    @Test func invalidTemplate_isCountedOnItsOwn_notAsADrink() {
        var unknown = Self.template(3)
        unknown.category = "mead"
        @MainActor func rejected(_ templates: [TemplateRecord], current: [CurrentTemplate] = []) -> Int {
            let plan = MergePlan.make(records: Self.records(templates: templates), current: CurrentData(templates: current))
            #expect(plan.rejectedCount == 0)
            return plan.rejectedTemplateCount
        }
        #expect(rejected([Self.template(1), Self.template(2, volume: 0)]) == 1)
        #expect(rejected([unknown, Self.template(4, abv: 2), Self.template(5, volume: .nan)]) == 3)
        // One that is in the app exists, also when its values are invalid, as for drinks.
        let there = CurrentTemplate(uuid: Self.id(2), name: "Lager", category: "beer", volumeMl: 500, abv: 0.05)
        #expect(rejected([Self.template(2, volume: 0)], current: [there]) == 0)
    }

    @Test func plan_profile_onlyWhenTheAppHasNone() {
        let profile = profile
        let records = Self.records(profile: profile)
        #expect(MergePlan.make(records: records, current: CurrentData()).newProfile == profile)
        #expect(MergePlan.make(records: records, current: CurrentData(hasProfile: true)).newProfile == nil)
        #expect(MergePlan.make(records: Self.records(), current: CurrentData()).newProfile == nil)
    }
}
