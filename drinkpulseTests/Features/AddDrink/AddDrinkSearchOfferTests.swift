import Testing
@testable import drinkpulse

/// What an Add Drink search offers when it does not find exactly the phrase.
@MainActor
struct AddDrinkSearchOfferTests {

    @Test(arguments: ["", "  \n"], [[], ["Beer"]])
    func test_blankQuery_offersNothing(query: String, matchingNames: [String]) {
        #expect(AddDrinkSearchOffer.make(query: query, matchingNames: matchingNames) == .nothing)
    }

    @Test func test_noMatch_offersTheTypeChoice() {
        #expect(AddDrinkSearchOffer.make(query: " Żywiec ", matchingNames: []) == .typeChoice(name: "Żywiec"))
    }

    @Test func test_partialMatch_offersTheAddRow() {
        let offer = AddDrinkSearchOffer.make(query: "Żywiec", matchingNames: ["Żywiec Porter"])
        #expect(offer == .addRow(name: "Żywiec"))
    }

    @Test func test_exactPastDrink_offersNothing() {
        let offer = AddDrinkSearchOffer.make(query: "zywiec", matchingNames: ["Żywiec Porter", " Żywiec "])
        #expect(offer == .nothing)
    }

    @Test func test_exactTypeName_offersNothing() {
        #expect(AddDrinkSearchOffer.make(query: "beer", matchingNames: ["Beer"]) == .nothing)
    }

    @Test func test_partOfATypeName_offersTheAddRow() {
        let offer = AddDrinkSearchOffer.make(query: "cognac", matchingNames: ["Brandy & Cognac"])
        #expect(offer == .addRow(name: "cognac"))
    }
}
