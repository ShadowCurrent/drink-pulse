import Foundation
import SwiftData
import SwiftUI
import Testing
@testable import drinkpulse

/// WHO female, grams mode: daily limit 10 g; 250 ml at 4 % = 7.89 g (density 0.789).
@MainActor
@Suite struct LogFeedbackTests {

    private let calendar = Calendar(identifier: .gregorian)
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private var femaleWHOGrams: UserProfile {
        UserProfile(biologicalSex: .female, guidelineChoice: .who, alcoholUnit: .grams)
    }

    private func beer(ml: Double = 250, abv: Double = 0.04, hoursAgo: Double = 0) -> ConsumptionEvent {
        ConsumptionEvent(
            consumptionDate: now.addingTimeInterval(-hoursAgo * 3600),
            volumeMl: ml, abv: abv, category: .beer, icon: "🍺"
        )
    }

    private func feedback(
        today: [ConsumptionEvent], logged: ConsumptionEvent, profile: UserProfile?
    ) -> SensoryFeedback {
        LogFeedback.feedback(
            todayEvents: today, logged: logged, profile: profile, now: now, calendar: calendar
        )
    }

    @Test func test_feedback_isSuccess_whenTodayStaysWithinLimit() {
        let logged = beer()
        #expect(feedback(today: [logged], logged: logged, profile: femaleWHOGrams) == .success)
    }

    @Test func test_feedback_isWarning_whenLoggedDrinkCrossesDailyLimit() {
        let first = beer(hoursAgo: 1)
        let logged = beer()
        #expect(feedback(today: [first, logged], logged: logged, profile: femaleWHOGrams) == .warning)
    }

    @Test func test_feedback_isSuccess_whenTodayWasAlreadyOverLimit() {
        let earlier = [beer(hoursAgo: 2), beer(hoursAgo: 1)]
        let logged = beer()
        #expect(feedback(today: earlier + [logged], logged: logged, profile: femaleWHOGrams) == .success)
    }

    @Test func test_feedback_isSuccess_whenLoggedDrinkIsBeforeToday() {
        let todayDrink = beer(hoursAgo: 0)
        let yesterday = beer(ml: 1000, hoursAgo: 48)
        #expect(feedback(today: [todayDrink], logged: yesterday, profile: femaleWHOGrams) == .success)
    }

    @Test func test_feedbackFromTheStore_countsTheUnsavedDrink() throws {
        let container = try ModelContainer(
            for: ConsumptionEvent.self, DrinkTemplate.self, UserProfile.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        context.autosaveEnabled = false
        let drinks = (0..<2).map { _ in
            ConsumptionEvent(consumptionDate: .now, volumeMl: 250, abv: 0.04, category: .beer, icon: "🍺")
        }
        context.insert(femaleWHOGrams)
        context.insert(drinks[0])
        #expect(LogFeedback.feedback(for: drinks[0], in: context) == .success)
        context.insert(drinks[1])
        #expect(LogFeedback.feedback(for: drinks[1], in: context) == .warning)
    }

    /// Plan 0055: 02:00 on Wednesday in Istanbul, logged with the phone in New York on Tuesday evening.
    @Test func test_feedback_isSuccess_whenLoggedDrinkIsDatedTomorrow() {
        let logged = ConsumptionEvent(
            consumptionDate: TestZone.date("Europe/Istanbul", 2026, 12, 23, 2),
            volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺", timeZoneIdentifier: "Europe/Istanbul"
        )
        let feedback = LogFeedback.feedback(
            todayEvents: [logged], logged: logged, profile: femaleWHOGrams,
            now: TestZone.date("America/New_York", 2026, 12, 22, 18), calendar: TestZone.calendar("America/New_York")
        )
        #expect(feedback == .success)
    }

    /// Plan 0055: 02:00 on 25 December in Tokyo is 12:00 on the 24th in New York, before the midnight of the phone.
    @Test func test_drinkOfTodayBeforeThePhonesMidnight_isFetched_andCrossesTheLimit() {
        let newYork = TestZone.calendar("America/New_York")
        let now = TestZone.date("America/New_York", 2026, 12, 25, 10)
        let logged = ConsumptionEvent(
            consumptionDate: TestZone.date("Asia/Tokyo", 2026, 12, 25, 2),
            volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺", timeZoneIdentifier: "Asia/Tokyo"
        )
        #expect(logged.consumptionDate < newYork.startOfDay(for: now))
        #expect(logged.consumptionDate >= LogFeedback.fetchStart(now: now, calendar: newYork))
        let feedback = LogFeedback.feedback(
            todayEvents: [logged], logged: logged, profile: femaleWHOGrams, now: now, calendar: newYork
        )
        #expect(feedback == .warning)
    }

    /// No profile: there is no limit to cross (15 D-16), for one drink or for ten.
    @Test(arguments: [1, 10]) func test_feedback_isSuccess_withoutProfile(count: Int) {
        let drinks = (0..<count).map { _ in beer(ml: 500, abv: 0.05) }
        #expect(feedback(today: drinks, logged: drinks[count - 1], profile: nil) == .success)
        // The drink that would cross a 20 g limit.
        let two = [beer(ml: 500, abv: 0.05, hoursAgo: 1), beer(ml: 500, abv: 0.05)]
        #expect(feedback(today: two, logged: two[1], profile: nil) == .success)
    }

    /// WHO female, standard drinks (0.8): 250 ml at 5 % = 10.0 g, exactly the 10 g limit.
    @Test func test_feedback_exactlyAtLimit_isSuccess() {
        let profile = UserProfile(biologicalSex: .female, guidelineChoice: .who, alcoholUnit: .standardDrinks)
        let logged = beer(ml: 250, abv: 0.05)
        #expect(feedback(today: [logged], logged: logged, profile: profile) == .success)
    }

    // MARK: - US, standard drinks (density 0.789): 355 ml at 5 % = 14.00475 g, 100.034 % of 14 g

    private func usProfile(_ sex: BiologicalSex) -> UserProfile {
        UserProfile(biologicalSex: sex, guidelineChoice: .us, alcoholUnit: .standardDrinks)
    }

    /// One nominal US drink at a one-drink limit is at the limit, not over it.
    @Test func test_feedback_usFemale_oneNominalDrink_isSuccess() {
        let logged = beer(ml: 355, abv: 0.05)
        #expect(feedback(today: [logged], logged: logged, profile: usProfile(.female)) == .success)
    }

    /// 356 ml is 100.316 % of 14 g: a real overage.
    @Test func test_feedback_usFemale_oneMillilitreOver_isWarning() {
        let logged = beer(ml: 356, abv: 0.05)
        #expect(feedback(today: [logged], logged: logged, profile: usProfile(.female)) == .warning)
    }

    /// Male daily limit 28 g: two nominal drinks are 100.034 %, still at the limit.
    @Test func test_feedback_usMale_secondNominalDrink_isSuccess() {
        let first = beer(ml: 355, abv: 0.05, hoursAgo: 1)
        let second = beer(ml: 355, abv: 0.05)
        #expect(feedback(today: [first, second], logged: second, profile: usProfile(.male)) == .success)
    }

    /// The third drink crosses from 100.034 % to 150 %.
    @Test func test_feedback_usMale_thirdNominalDrink_isWarning() {
        let earlier = [beer(ml: 355, abv: 0.05, hoursAgo: 2), beer(ml: 355, abv: 0.05, hoursAgo: 1)]
        let third = beer(ml: 355, abv: 0.05)
        #expect(feedback(today: earlier + [third], logged: third, profile: usProfile(.male)) == .warning)
    }
}
