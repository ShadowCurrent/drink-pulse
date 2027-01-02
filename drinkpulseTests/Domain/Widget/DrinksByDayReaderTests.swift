import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// Reads that end with a number, over real stores.
struct DrinksByDayReaderTests {
    private typealias Fixture = WidgetStoreFixture

    private static func date(_ month: Int, _ day: Int, _ hour: Int = 12, zone: String = "Europe/Warsaw") -> Date {
        TestZone.date(zone, 2026, month, day, hour)
    }

    // MARK: - Against an independent count

    /// 5000 drinks on the 200 days up to today, in five zones and at every hour. Each one knows by integers
    /// alone how many days ago it was, so the expected numbers need no calendar and no code of the app.
    private struct Plan {
        let daysAgo: Int
        let category: DrinkCategory
        let quantity: Int
        let hasAlcohol: Bool

        static let zones = ["Europe/Warsaw", "America/New_York", "Asia/Tokyo", "Pacific/Auckland", "Pacific/Honolulu"]
        static let all = (0..<5000).map { index in
            Plan(daysAgo: index * 7919 % 200, category: DrinkCategory.allCases[index % DrinkCategory.allCases.count],
                 quantity: 1 + index % 3, hasAlcohol: index % 11 != 0)
        }

        static func stored() -> [StoredDrink] {
            all.enumerated().map { index, plan in
                let zone = zones[index % zones.count]
                return StoredDrink(date: TestZone.date(zone, 2026, 12, 18 - plan.daysAgo, index % 24), zone: zone,
                                   category: plan.category, abv: plan.hasAlcohol ? 0.05 : 0, quantity: plan.quantity)
            }
        }

        /// 0 is Monday; today, 0 days ago, is a Friday.
        var weekday: Int { (4 - daysAgo % 7 + 7) % 7 }
    }

    private static func expected(
        categories: Set<DrinkCategory>? = nil, weekdays: ClosedRange<Int>, daysAgo: ClosedRange<Int>
    ) -> DrinksByDayReader.Outcome {
        let counted = Plan.all.filter {
            $0.hasAlcohol && daysAgo.contains($0.daysAgo) && weekdays.contains($0.weekday)
                && categories?.contains($0.category) ?? true
        }
        return .count(counted.reduce(0) { $0 + $1.quantity }, on: Set(counted.map(\.daysAgo)).count)
    }

    @Test func fiveThousandDrinks_inBatches_equalAnIndependentCount() throws {
        try Fixture.with(Plan.stored()) { fixture in
            let before = try fixture.snapshot()
            func read(_ type: DrinkTypeGroup?, _ days: DrinksByDayChoice.Days, _ period: DrinksByDayChoice.Period)
                -> DrinksByDayReader.Outcome { fixture.read(DrinksByDayChoice(type: type, days: days, period: period)) }

            #expect(read(nil, .everyDay, .last90Days) == Self.expected(weekdays: 0...6, daysAgo: 0...89))
            #expect(read(.beerCider, .weekends, .last90Days)
                == Self.expected(categories: [.beer, .cider], weekdays: 4...6, daysAgo: 0...89))
            #expect(read(.wine, .mondayToThursday, .last30Days)
                == Self.expected(categories: [.wine, .champagne, .fortifiedWine], weekdays: 0...3, daysAgo: 0...29))
            #expect(read(nil, .weekends, .thisMonth) == Self.expected(weekdays: 4...6, daysAgo: 0...17))
            #expect(read(nil, .everyDay, .thisYear) == Self.expected(weekdays: 0...6, daysAgo: 0...199))
            #expect(try fixture.changes(since: before, afterOpen: true) == [], "a read changed or created a file")
        }
    }

    // MARK: - Batches

    /// All at the same moment, so that the date alone gives no order between the batches.
    @Test(arguments: [3, 7, 21, 500]) func drinksOfOneMoment_areCountedOnce(batchSize: Int) throws {
        let drinks = (1...21).map { StoredDrink(date: Self.date(12, 5), quantity: $0) }
        try Fixture.with(drinks) { fixture in
            var reader = fixture.reader
            reader.batchSize = batchSize
            #expect(fixture.read(using: reader) == .count(231, on: 1))
        }
    }

    /// 1001 drinks of one moment in the batches of the app.
    @Test func manyDrinksOfOneMoment_areCountedOnce() throws {
        let drinks = (0...1000).map { StoredDrink(date: Self.date(12, 5), quantity: 1 + $0 % 7) }
        try Fixture.with(drinks) { fixture in
            #expect(fixture.read() == .count(drinks.reduce(0) { $0 + $1.quantity }, on: 1))
        }
    }

    @Test func aBatch_holds500Drinks_andTakesOnlyWhatIsCounted() {
        let descriptor = DrinksByDayReader(location: StoreLocation(groupRoot: .temporaryDirectory, appSupport: .temporaryDirectory))
            .batch(from: Self.now, offset: 500)
        #expect(descriptor.fetchLimit == 500)
        #expect(descriptor.fetchOffset == 500)
        #expect(Set(descriptor.propertiesToFetch) == [
            \.consumptionDate, \.timeZoneIdentifier, \.category, \.abv, \.volumeMl, \.quantity
        ])
        // SQLite returns drinks of one moment in a stable order today, but promises none without the second key.
        let byDate = SortDescriptor<ConsumptionEvent>(\.consumptionDate)
        let byID = SortDescriptor<ConsumptionEvent>(\.uuid)
        #expect(descriptor.sortBy == [byDate, byID])
    }

    private static let now = Fixture.now

    // MARK: - A real 0

    @Test func anEmptyStore_isARealZero() throws {
        try Fixture.with([]) { fixture in
            #expect(fixture.read() == .count(0, on: 0))
        }
    }

    // MARK: - The own day of a drink

    /// Around midnight of the first day of the period. The instants lie up to a day outside the same day here.
    @Test func aDrinkFromAnotherZone_belongsToItsOwnDay() throws {
        let drinks = [
            StoredDrink(date: Self.date(12, 1, 0, zone: "Pacific/Kiritimati"), zone: "Pacific/Kiritimati", quantity: 1),
            StoredDrink(date: Self.date(11, 30, 23, zone: "Pacific/Pago_Pago"), zone: "Pacific/Pago_Pago", quantity: 10),
            StoredDrink(date: Self.date(12, 1, 0, zone: "Pacific/Pago_Pago"), zone: "Pacific/Pago_Pago", quantity: 100),
            StoredDrink(date: Self.date(12, 1, 0), zone: nil, quantity: 500)
        ]
        try Fixture.with(drinks) { fixture in
            #expect(fixture.read(DrinksByDayChoice(type: nil, days: .everyDay, period: .thisMonth)) == .count(601, on: 1))
        }
    }

    /// It is already Saturday the 19th in Auckland. A date years ahead is wrong and does not count.
    @Test func aDrinkOfTomorrow_fromAZoneFurtherEast_counts() throws {
        let drinks = [
            StoredDrink(date: Self.date(12, 19, 8, zone: "Pacific/Auckland"), zone: "Pacific/Auckland"),
            StoredDrink(date: TestZone.date("Europe/Warsaw", 2030, 1, 5), quantity: 100)
        ]
        try Fixture.with(drinks) { fixture in
            for period in DrinksByDayChoice.Period.allCases {
                #expect(fixture.read(DrinksByDayChoice(type: nil, days: .weekends, period: period)) == .count(1, on: 1))
            }
        }
    }
}
