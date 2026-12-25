import Foundation
import Testing
@testable import drinkpulse

/// Plan 0055: a drink stays on the day it had where it was logged, wherever the phone is now.
@MainActor
struct ConsumptionEventDayTests {

    private func beer(at date: Date, zone: String?) -> ConsumptionEvent {
        ConsumptionEvent(
            consumptionDate: date, volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺", timeZoneIdentifier: zone
        )
    }

    @Test func day_isTheDayOfTheDrinksZone() {
        let drink = beer(at: TestZone.date("Europe/Warsaw", 2026, 12, 24, 23, 30), zone: "Europe/Warsaw")
        for phone in ["Europe/Warsaw", "Europe/Istanbul", "America/New_York"] {
            #expect(drink.day(in: TestZone.calendar(phone)) == TestZone.date(phone, 2026, 12, 24, 0))
        }
    }

    @Test(arguments: [nil, "", "Nope/Zone"] as [String?])
    func unknownZone_usesThePhonesDay(id: String?) {
        let drink = beer(at: TestZone.date("Europe/Warsaw", 2026, 12, 24, 23, 30), zone: id)
        let phone = TestZone.calendar("Europe/Istanbul")
        #expect(drink.timeZone(in: phone) == phone.timeZone)
        #expect(drink.day(in: phone) == TestZone.date("Europe/Istanbul", 2026, 12, 25, 0))
    }

    @Test func timeZone_isTheZoneOfTheDrink() {
        let drink = beer(at: .now, zone: "Asia/Tokyo")
        #expect(drink.timeZone(in: TestZone.calendar("America/New_York")).identifier == "Asia/Tokyo")
    }

    @Test func duplicated_getsThePhonesZone() {
        let copy = beer(at: .now, zone: "Asia/Tokyo").duplicated()
        #expect(copy.timeZoneIdentifier == Calendar.current.timeZone.identifier)
    }

    /// New York, Tuesday 22 December 18:00; the drink was logged in Istanbul on Wednesday 02:00.
    @Test func lastDay_isTomorrow_whenADrinkIsDatedTomorrow() {
        let phone = TestZone.calendar("America/New_York")
        let now = TestZone.date("America/New_York", 2026, 12, 22, 18)
        let drink = beer(at: TestZone.date("Europe/Istanbul", 2026, 12, 23, 2), zone: "Europe/Istanbul")
        #expect(phone.lastDay(now: now, drinkDays: [drink.day(in: phone)])
            == TestZone.date("America/New_York", 2026, 12, 23, 0))
    }

    /// The zones that are furthest apart: 25 hours, and the day differs by two.
    @Test func lastDay_reachesTheFurthestRealDrink() {
        let phone = TestZone.calendar("Pacific/Pago_Pago")
        let now = TestZone.date("Pacific/Pago_Pago", 2026, 12, 22, 23, 30)
        let drink = beer(at: now, zone: "Pacific/Kiritimati")
        #expect(phone.lastDay(now: now, drinkDays: [drink.day(in: phone)])
            == TestZone.date("Pacific/Pago_Pago", 2026, 12, 24, 0))
    }
}
