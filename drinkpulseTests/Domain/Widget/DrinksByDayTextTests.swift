import Foundation
import Testing
@testable import drinkpulse

struct DrinksByDayTextTests {
    private static let beer = DrinksByDayChoice(type: .beerCider, days: .weekends, period: .last90Days)

    private func result(_ drinks: Int, _ days: Int) -> DrinksByDayResult { DrinksByDayResult(drinks: drinks, days: days) }

    @Test(arguments: [(nil, "All"), (.beerCider, "Beer"), (.wine, "Wine"), (.spirits, "Spirits"), (.mixed, "Mixed")]
        as [(DrinkTypeGroup?, String)])
    func types_haveTheNamesOfYourDrinks(type: DrinkTypeGroup?, name: String) {
        let text = DrinksByDayText(DrinksByDayChoice(type: type, days: .everyDay, period: .thisMonth))
        #expect(text.type == name)
        #expect(text.title == "\(name) · Every Day")
    }

    @Test(arguments: [(.everyDay, "Every Day"), (.weekends, "Weekends"), (.mondayToThursday, "Monday to Thursday")]
        as [(DrinksByDayChoice.Days, String)])
    func days_haveTheNamesOfTheChoice(days: DrinksByDayChoice.Days, name: String) {
        let text = DrinksByDayText(DrinksByDayChoice(type: .wine, days: days, period: .thisMonth))
        #expect(text.days == name)
        #expect(text.title == "Wine · \(name)")
    }

    @Test(arguments: [
        (.thisMonth, "This Month"), (.last30Days, "Last 30 Days"), (.last90Days, "Last 90 Days"), (.thisYear, "This Year")
    ] as [(DrinksByDayChoice.Period, String)])
    func periods_haveTheNamesOfTheChoice(period: DrinksByDayChoice.Period, name: String) {
        #expect(DrinksByDayText(DrinksByDayChoice(type: nil, days: .everyDay, period: period)).period == name)
    }

    @Test func numbers_haveAPlural() {
        #expect(DrinksByDayText.drinks(result(18, 12)) == "18 drinks")
        #expect(DrinksByDayText.days(result(18, 12)) == "on 12 days")
        #expect(DrinksByDayText.drinks(result(1, 1)) == "1 drink")
        #expect(DrinksByDayText.days(result(1, 1)) == "on 1 day")
    }

    /// The widget draws the number larger than the word, so it has to find it in the text.
    @Test(arguments: [0, 1, 18, 1234, 12_345]) func theNumber_isPartOfTheText(drinks: Int) {
        #expect(DrinksByDayText.drinks(result(drinks, 1)).contains(DrinksByDayText.number(result(drinks, 1))))
    }

    /// Large text shows the word smaller than the number, beside it or in the last line.
    @Test(arguments: [(0, "drinks"), (1, "drink"), (18, "drinks"), (123, "drinks"), (1234, "drinks")])
    func theWord_isTheTextWithoutTheNumber(drinks: Int, word: String) {
        #expect(DrinksByDayText.word(result(drinks, 1)) == word)
    }

    @Test func theWordInTheLastLine_comesBeforeThePeriod() {
        #expect(DrinksByDayText(Self.beer).wordAndPeriod(result(123, 60)) == "drinks · Last 90 Days")
        let thisYear = DrinksByDayText(DrinksByDayChoice(type: nil, days: .everyDay, period: .thisYear))
        #expect(thisYear.wordAndPeriod(result(1234, 208)) == "drinks · This Year")
        #expect(thisYear.wordAndPeriod(result(1, 1)) == "drink · This Year")
    }

    @Test func zero_isANumber_withoutDays() {
        #expect(DrinksByDayText.drinks(result(0, 0)) == "0 drinks")
        #expect(DrinksByDayText.days(result(0, 0)) == nil)
    }

    @Test func spoken_isOneSentence() {
        let text = DrinksByDayText(Self.beer)
        #expect(text.spoken(.result(result(18, 12))) == "Beer, Weekends, Last 90 Days: 18 drinks on 12 days")
        #expect(text.spoken(.result(result(1, 1))) == "Beer, Weekends, Last 90 Days: 1 drink on 1 day")
        #expect(text.spoken(.result(result(0, 0))) == "Beer, Weekends, Last 90 Days: 0 drinks")
        #expect(text.spoken(.openApp) == "Open DrinkPulse to update")
    }

    /// The placeholder stands for the widget of a locked iPhone, so it does not even tell the choice.
    @Test func spokenPlaceholder_isOnlyTheNameOfTheWidget() {
        #expect(DrinksByDayText(Self.beer).spoken(.placeholder) == "Drinks by Day")
    }
}
