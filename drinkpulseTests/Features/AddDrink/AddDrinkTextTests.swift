import Testing
@testable import drinkpulse

/// The texts that carry the searched phrase.
@MainActor
struct AddDrinkTextTests {

    @Test func test_texts_showThePhraseLiterally() {
        let phrase = "5% *Vol* %@"
        #expect(AddDrinkText.logAs(phrase) == "Log “5% *Vol* %@” as")
        #expect(AddDrinkText.addNamed(phrase) == "Add “5% *Vol* %@”…")
    }
}
