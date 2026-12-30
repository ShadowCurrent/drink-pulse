import Testing
@testable import drinkpulse

/// The price field shows six digits at most, so an untouched text stands for the stored price.
@MainActor
struct TemplateFormPriceTests {

    private func template(price: Double) -> TemplateFormValues {
        let template = DrinkTemplate(
            name: "Pils", category: .beer, defaultVolumeMl: 330, abv: 0.052, icon: "🍺",
            price: price, priceCurrency: "EUR")
        return TemplateFormValues(.template(TemplateValues(template)), profileCurrency: "EUR")
    }

    @Test func untouchedPrice_isKeptExactly() {
        var values = template(price: 1234.5678)
        #expect(values.priceText == "1234.57")
        #expect(values.content.price == 1234.5678)
        values.priceText = "12,5"
        #expect(values.content.price == 12.5)
        values.priceText = ""
        #expect(values.content.price == nil)
    }

    /// The new text is the same number as the shown "1e+06", and still a correction.
    @Test func correctedPrice_isSaved_whenItEqualsTheShownNumber() {
        let start = template(price: 1_000_001)
        #expect(start.priceText == "1e+06")
        #expect(start.content.price == 1_000_001)
        var values = start
        values.priceText = "1000000"
        #expect(values.content.price == 1_000_000)
        #expect(!values.isUnchanged(from: start))
    }

    @Test func unusableStoredPrice_isRemoved() {
        #expect(template(price: -.infinity).content.price == nil)
    }
}
