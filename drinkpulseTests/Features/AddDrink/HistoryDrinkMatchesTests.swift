import Foundation
import Testing
@testable import drinkpulse

@MainActor
struct HistoryDrinkMatchesTests {

    private func event(
        _ name: String?,
        _ volumeMl: Double = 500,
        _ abv: Double = 0.05,
        category: DrinkCategory = .beer,
        quantity: Int = 1,
        notes: String? = nil,
        price: Double? = nil,
        daysAgo: Double
    ) -> ConsumptionEvent {
        ConsumptionEvent(
            consumptionDate: Date(timeIntervalSince1970: 100_000_000 - daysAgo * 86_400),
            volumeMl: volumeMl, abv: abv, quantity: quantity,
            category: category, icon: DrinkTypePreset.preset(for: category).icon,
            customName: name, notes: notes, price: price
        )
    }

    // MARK: - What makes one drink

    @Test func test_make_nameCaseAndWhitespace_isOneRow_namedAsTheNewest() {
        let drinks = HistoryDrinkMatches.make(from: [
            event(" Tyskie", daysAgo: 1),
            event("tyskie ", daysAgo: 2),
            event("TYSKIE\n", daysAgo: 3),
        ], query: "")
        #expect(drinks.map(\.customName) == ["Tyskie"])
    }

    @Test func test_make_strengthsATenthApart_areTwoRows() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("Tyskie", 500, 0.051, daysAgo: 1),
            event("Tyskie", 500, 0.050, daysAgo: 2),
        ], query: "")
        #expect(drinks.map(\.abv) == [0.051, 0.050])
    }

    @Test func test_make_strengthsEqualOnlyAfterRounding_areTwoRows() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("Tyskie", 500, 0.0525, daysAgo: 1),
            event("Tyskie", 500, 0.053, daysAgo: 2),
        ], query: "")
        #expect(drinks.map(\.abv) == [0.0525, 0.053])
    }

    @Test func test_make_strengthsThatDifferByNoise_areOneRow() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("Tyskie", 500, 0.0525, daysAgo: 1),
            event("Tyskie", 500, 0.0525.nextUp, daysAgo: 2),
        ], query: "")
        #expect(drinks.map(\.abv) == [0.0525])
    }

    @Test func test_make_sameNameInTwoCategories_isTwoRows() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("House", category: .cider, daysAgo: 1),
            event("House", category: .beer, daysAgo: 2),
        ], query: "")
        #expect(drinks.map(\.category) == [.cider, .beer])
        #expect(drinks.map(\.icon) == [DrinkTypePreset.cider.icon, DrinkTypePreset.beer.icon])
    }

    @Test func test_make_notesPriceAndCount_areIgnored() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("Tyskie", quantity: 1, notes: "pub", price: 12, daysAgo: 1),
            event("Tyskie", quantity: 4, notes: "home", price: 5, daysAgo: 2),
            event("Tyskie", daysAgo: 3),
        ], query: "")
        #expect(drinks.count == 1)
    }

    // MARK: - Volume of a row

    @Test func test_make_volume_isTheMostFrequentOne() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("Tyskie", 330, daysAgo: 1),
            event("Tyskie", 500, daysAgo: 2),
            event("Tyskie", 500, daysAgo: 3),
        ], query: "")
        #expect(drinks.map(\.volumeMl) == [500])
    }

    @Test func test_make_volume_countsEntries_notPortions() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("Tyskie", 330, quantity: 6, daysAgo: 1),
            event("Tyskie", 500, daysAgo: 2),
            event("Tyskie", 500, daysAgo: 3),
        ], query: "")
        #expect(drinks.map(\.volumeMl) == [500])
    }

    @Test func test_make_volumeTie_takesTheMostRecentlyUsed() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("Tyskie", 568, daysAgo: 1),
            event("Tyskie", 330, daysAgo: 2),
            event("Tyskie", 500, daysAgo: 3),
            event("Tyskie", 330, daysAgo: 4),
            event("Tyskie", 500, daysAgo: 5),
        ], query: "")
        #expect(drinks.map(\.volumeMl) == [330])
    }

    // MARK: - Order and limit

    @Test func test_make_rows_areOrderedByTheirNewestEntry() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("B", daysAgo: 1),
            event("A", daysAgo: 2),
            event("C", daysAgo: 3),
            event("A", daysAgo: 4),
            event("A", daysAgo: 5),
        ], query: "")
        #expect(drinks.map(\.customName) == ["B", "A", "C"])
    }

    @Test func test_make_defaultLimit_keepsTheTenNewest() {
        let events = (1...12).map { event("Beer \($0)", daysAgo: Double($0)) }
        let drinks = HistoryDrinkMatches.make(from: events, query: "")
        #expect(drinks.map(\.customName) == (1...10).map { "Beer \($0)" })
    }

    @Test func test_make_entriesPastTheLimit_stillCountForAListedRow() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("A", 330, daysAgo: 1),
            event("B", daysAgo: 2),
            event("A", 500, daysAgo: 3),
            event("A", 500, daysAgo: 4),
        ], query: "", limit: 1)
        #expect(drinks.map(\.customName) == ["A"])
        #expect(drinks.map(\.volumeMl) == [500])
    }

    // MARK: - Exact names first

    @Test func test_make_exactNames_comeFirst_eachPartNewestFirst() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("Tyskie Klasyczne", daysAgo: 1),
            event("Tyskie", 500, 0.051, daysAgo: 2),
            event("Tyskie Gronie", daysAgo: 3),
            event("tyskie", 500, 0.05, daysAgo: 4),
        ], query: "tyskie")
        #expect(drinks.map(\.customName) == ["Tyskie", "tyskie", "Tyskie Klasyczne", "Tyskie Gronie"])
    }

    @Test func test_make_anExactNamePastTheLimit_isListedFirst() {
        let events = (1...12).map { event("Tyskie \($0)", daysAgo: Double($0)) } + [event("Tyskie", daysAgo: 13)]
        let drinks = HistoryDrinkMatches.make(from: events, query: "tyskie")
        #expect(drinks.map(\.customName) == ["Tyskie"] + (1...9).map { "Tyskie \($0)" })
    }

    @Test func test_make_withoutAnExactName_staysNewestFirst() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("Tyskie Klasyczne", daysAgo: 1),
            event("Tyskie", daysAgo: 2),
            event("Tyskie Gronie", daysAgo: 3),
        ], query: "tys")
        #expect(drinks.map(\.customName) == ["Tyskie Klasyczne", "Tyskie", "Tyskie Gronie"])
    }

    @Test func test_make_whitespaceAroundTheQueryAndTheName_isIgnored() {
        let drinks = HistoryDrinkMatches.make(from: [
            event("Żywiec Porter", daysAgo: 1),
            event(" Żywiec ", daysAgo: 2),
        ], query: " zywiec\n")
        #expect(drinks.map(\.customName) == ["Żywiec", "Żywiec Porter"])
    }

    // MARK: - Excluded drinks

    @Test func excluding_dropsTheEqualRow_beforeTheLimit() {
        let excluded: Set = [DrinkIdentity(category: .beer, volumeMl: 500, abv: 0.05, name: "tyskie")]
        let drinks = HistoryDrinkMatches.make(from: [
            event("Tyskie ", daysAgo: 1),
            event("Tyskie", 500, 0.051, daysAgo: 2),
            event("Tyskie Klasyczne", daysAgo: 3),
        ], query: "tyskie", limit: 2, excluding: excluded)
        #expect(drinks.map(\.customName) == ["Tyskie", "Tyskie Klasyczne"])
        #expect(drinks.map(\.abv) == [0.051, 0.05])
    }

    /// The row counts, not the single entries: its volume is the most frequent one.
    @Test func excluding_comparesTheVolumeTheRowShows() {
        let excluded: Set = [DrinkIdentity(category: .beer, volumeMl: 330, abv: 0.05, name: "Tyskie")]
        let drinks = HistoryDrinkMatches.make(from: [
            event("Tyskie", 330, daysAgo: 1),
            event("Tyskie", 500, daysAgo: 2),
            event("Tyskie", 500, daysAgo: 3),
        ], query: "tyskie", excluding: excluded)
        #expect(drinks.map(\.volumeMl) == [500])
    }

    // MARK: - Nothing to offer

    @Test func test_make_blankAndMissingNames_areSkipped() {
        let drinks = HistoryDrinkMatches.make(from: [
            event(nil, daysAgo: 1),
            event("", daysAgo: 2),
            event(" \n", daysAgo: 3),
            event("Tyskie", daysAgo: 4),
        ], query: "")
        #expect(drinks.map(\.customName) == ["Tyskie"])
    }

    @Test func test_make_noEvents_isEmpty() {
        #expect(HistoryDrinkMatches.make(from: [], query: "").isEmpty)
    }
}
