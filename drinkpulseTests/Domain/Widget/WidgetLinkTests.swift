import Foundation
import Testing
@testable import drinkpulse

struct WidgetLinkTests {
    @Test func test_addDrinkURL_isTheAgreedLink() {
        #expect(WidgetLink.addDrinkURL?.absoluteString == "drinkpulse://add-drink")
    }

    @Test func test_isAddDrink_isTrue_forTheLinkOfTheWidget() throws {
        let url = try #require(WidgetLink.addDrinkURL)
        #expect(WidgetLink.isAddDrink(url))
    }

    @Test(arguments: [
        "drinkpulse://other",
        "https://add-drink",
        "drinkpulse:add-drink",
        "drinkpulse://add-drink.example",
    ])
    func test_isAddDrink_isFalse_forAnotherURL(_ text: String) throws {
        let url = try #require(URL(string: text))
        #expect(!WidgetLink.isAddDrink(url))
    }
}
