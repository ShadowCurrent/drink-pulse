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

    @Test(arguments: ["-5", "-0,01", "1e300", "1000000001"])
    func test_parse_priceOutsideTheLimits_isNoPrice(text: String) {
        #expect(DrinkPrice.parse(text) == nil)
    }

    @Test(arguments: ["-5", "\u{2212}5", "5-", "5"])
    func test_withoutMinusSign_keepsTheNumber(text: String) {
        #expect(DrinkPrice.withoutMinusSign(text) == "5")
    }

    @Test(arguments: [nil, -5, 5e9] as [Double?])
    func test_text_unusablePrice_isEmpty(price: Double?) {
        #expect(DrinkPrice.text(for: price) == "")
    }

    @Test func test_text_usablePrice_isTheNumber() {
        #expect(DrinkPrice.text(for: 4.5) == "4.5")
    }

    @Test(arguments: [("0", 0.0), ("1000000000", 1_000_000_000)])
    func test_parse_priceAtTheLimits_isAccepted(text: String, price: Double) {
        #expect(DrinkPrice.parse(text) == price)
    }
}
