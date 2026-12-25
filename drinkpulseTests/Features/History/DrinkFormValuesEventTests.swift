import Foundation
import Testing
@testable import drinkpulse

/// What saving Edit Drink stores. A field that counts as unchanged keeps its stored value exactly.
@MainActor
struct DrinkFormValuesEventTests {

    /// 12:00:42 of a fixed day: the date picker has no seconds.
    private let storedDate = Date(timeIntervalSinceReferenceDate: 800_020_842)

    private func storedEvent() -> ConsumptionEvent {
        ConsumptionEvent(
            consumptionDate: storedDate, volumeMl: 345, abv: 0.0525.nextUp, quantity: 2,
            category: .beer, icon: "🍻", customName: " Hazy IPA ", notes: "With dinner\n",
            price: 12345.67, priceCurrency: "JPY"
        )
    }

    /// The form of `event`, with the price text the form shows.
    private func form(of event: ConsumptionEvent) -> DrinkFormValues {
        DrinkFormValues(
            category: event.category, volumeMl: event.volumeMl, abv: event.abv, lastNormalABV: nil,
            count: event.quantity, date: event.consumptionDate, customName: event.customName ?? "",
            notes: event.notes ?? "", priceText: event.price.map { String(format: "%g", $0) } ?? "",
            currency: event.priceCurrency, profileCurrency: "EUR"
        )
    }

    /// Saves the form of a stored event after `change`.
    private func saved(_ change: (inout DrinkFormValues) -> Void = { _ in }) -> ConsumptionEvent {
        let event = storedEvent()
        let start = form(of: event)
        var values = start
        change(&values)
        values.write(to: event, startingFrom: start, icon: event.icon)
        return event
    }

    private func saved(zone: String?, _ change: (inout DrinkFormValues) -> Void) -> ConsumptionEvent {
        let event = storedEvent()
        event.timeZoneIdentifier = zone
        let start = form(of: event)
        var values = start
        change(&values)
        values.write(to: event, startingFrom: start, icon: event.icon)
        return event
    }

    // MARK: - Unchanged

    @Test func test_anUnchangedForm_storesEverythingAsItWas() {
        #expect(form(of: storedEvent()).priceText == "12345.7", "The form shows a shortened price")
        let event = saved()
        let stored = storedEvent()
        #expect(event.category == stored.category)
        #expect(event.icon == stored.icon)
        #expect(event.volumeMl == stored.volumeMl)
        #expect(event.quantity == stored.quantity)
        #expect(event.abv == stored.abv)
        #expect(event.consumptionDate == stored.consumptionDate)
        #expect(event.customName == stored.customName)
        #expect(event.notes == stored.notes)
        #expect(event.price == stored.price)
        #expect(event.priceCurrency == stored.priceCurrency)
    }

    @Test func test_theSameMinutePickedAgain_keepsTheStoredSeconds() {
        let event = saved { $0.date = storedDate.addingTimeInterval(-42) }
        #expect(event.consumptionDate == storedDate)
    }

    @Test func test_aStrengthThatDiffersByNoise_keepsTheStoredOne() {
        #expect(saved { $0.abv = 0.0525 }.abv == 0.0525.nextUp)
    }

    // MARK: - Zone

    @Test func write_withoutADateChange_keepsInstantAndZone() {
        let event = saved(zone: "Pacific/Kiritimati") { $0.notes = "Edited" }
        #expect(event.notes == "Edited")
        #expect(event.consumptionDate == storedDate)
        #expect(event.timeZoneIdentifier == "Pacific/Kiritimati")
    }

    @Test(arguments: ["Pacific/Kiritimati", nil])
    func write_withADateChange_keepsTheZone(zone: String?) {
        let picked = storedDate.addingTimeInterval(-86_400)
        let event = saved(zone: zone) { $0.date = picked }
        #expect(event.consumptionDate == picked)
        #expect(event.timeZoneIdentifier == zone)
    }

    // MARK: - Changed

    @Test func test_changedServing_isStored() {
        let event = storedEvent()
        let start = form(of: event)
        var values = start
        values.category = .wine
        values.volumeMl = 150
        values.abv = 0.13
        values.count = 1
        values.write(to: event, startingFrom: start, icon: "🍷")
        #expect(event.category == .wine)
        #expect(event.icon == "🍷")
        #expect(event.volumeMl == 150)
        #expect(event.abv == 0.13)
        #expect(event.quantity == 1)
    }

    @Test func test_anotherMinute_isStored() {
        let picked = storedDate.addingTimeInterval(-102)
        #expect(saved { $0.date = picked }.consumptionDate == picked)
    }

    @Test func test_changedPriceAndCurrency_areStored() {
        let event = saved { $0.priceText = "7,5"; $0.currency = "USD" }
        #expect(event.price == 7.5)
        #expect(event.priceCurrency == "USD")
    }

    @Test func test_anotherCurrencyAlone_keepsTheStoredPrice() {
        let event = saved { $0.currency = "USD" }
        #expect(event.price == 12345.67)
        #expect(event.priceCurrency == "USD")
    }

    @Test(arguments: ["", "abc"])
    func test_noPrice_storesNoPriceAndNoCurrency(text: String) {
        let event = saved { $0.priceText = text }
        #expect(event.price == nil)
        #expect(event.priceCurrency == nil)
    }

    /// Edit shows an unusable stored price as an empty field, so Save stores what the form shows.
    @Test(arguments: [-5, 5e9])
    func test_unusableStoredPrice_isRemovedWithItsCurrency(price: Double) {
        let event = storedEvent()
        event.price = price
        var start = form(of: event)
        start.priceText = DrinkPrice.text(for: price)
        var values = start
        values.notes = "Edited"

        values.write(to: event, startingFrom: start, icon: event.icon)

        #expect(event.price == nil)
        #expect(event.priceCurrency == nil)
    }

    @Test func test_minusSignStillInTheField_storesTheAmount() {
        #expect(saved { $0.priceText = "-12" }.price == 12)
    }

    @Test func test_changedNameAndNotes_areStoredTrimmed() {
        let event = saved { $0.customName = " Porter "; $0.notes = "\nAlone " }
        #expect(event.customName == "Porter")
        #expect(event.notes == "Alone")
    }

    @Test func test_onlyWhitespace_storesNoNameAndNoNotes() {
        let event = saved { $0.customName = "  "; $0.notes = "\n" }
        #expect(event.customName == nil)
        #expect(event.notes == nil)
    }
}
