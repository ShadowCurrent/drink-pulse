import Testing
@testable import drinkpulse

@MainActor
struct DrinkPriceTests {

    @Test(arguments: ["5", "5.0", "5,0"])
    func test_parse_acceptsBothDecimalSeparators(text: String) {
        #expect(DrinkPrice.parse(text) == 5)
    }

    @Test(arguments: ["", "abc", ",", "nan", "inf", "-inf"])
    func test_parse_textThatIsNotAFiniteNumber_isNoPrice(text: String) {
        #expect(DrinkPrice.parse(text) == nil)
    }
}
