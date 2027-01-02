import Foundation
import Testing
@testable import drinkpulse

struct DrinksByDayEntryPlanTests {
    private static let warsaw = "Europe/Warsaw"
    private static let refusals: [DrinksByDayReader.Reason] = [
        .notReady, .otherSchema, .lockBusy, .lockFailed, .filesMissing, .cancelled, .tooSlow, .storeChanged, .readFailed
    ]

    private func plan(_ outcome: DrinksByDayReader.Outcome, zone: String = warsaw, now: Date) -> DrinksByDayEntryPlan {
        DrinksByDayEntryPlan(outcome, now: now, calendar: TestZone.calendar(zone))
    }

    /// 0 too: after a read that succeeded it is a real number.
    @Test(arguments: [(18, 12), (1, 1), (0, 0)]) func aResult_isShown_untilMidnight(drinks: Int, days: Int) {
        let plan = plan(.count(drinks, on: days), now: TestZone.date(Self.warsaw, 2026, 12, 16, 15))
        #expect(plan.content == .result(DrinksByDayResult(drinks: drinks, days: days)))
        #expect(plan.reloadDate == TestZone.date(Self.warsaw, 2026, 12, 17, 0))
    }

    @Test(arguments: refusals) func withoutANumber_asksToOpenTheApp_andTriesAgainIn15Minutes(reason: DrinksByDayReader.Reason) {
        let now = TestZone.date(Self.warsaw, 2026, 12, 16, 15)
        let plan = plan(.openApp(reason), now: now)
        #expect(plan.content == .openApp)
        #expect(plan.reloadDate == now.addingTimeInterval(15 * 60))
    }

    @Test func withoutANumber_shortlyBeforeMidnight_triesAgainAtMidnight() {
        let midnight = TestZone.date(Self.warsaw, 2026, 12, 17, 0)
        #expect(plan(.openApp(.lockBusy), now: midnight - 60).reloadDate == midnight)
        #expect(plan(.openApp(.lockBusy), now: midnight - 15 * 60).reloadDate == midnight)
        #expect(plan(.openApp(.lockBusy), now: midnight).reloadDate == midnight + 15 * 60)
    }

    /// At midnight itself the next one counts: a date in the past would reload without end.
    @Test func atMidnight_waitsForTheNextOne() {
        let midnight = TestZone.date(Self.warsaw, 2026, 12, 17, 0)
        #expect(plan(.count(1, on: 1), now: midnight).reloadDate == midnight + 86_400)
    }

    /// Days of 23 and of 25 hours, and a day in Lebanon that begins at 1:00.
    @Test func theNextMidnight_isRight_whenTheClocksChange() {
        let spring = TestZone.date(Self.warsaw, 2026, 3, 29, 0)
        #expect(plan(.count(1, on: 1), now: spring).reloadDate == spring + 23 * 3600)
        let autumn = TestZone.date(Self.warsaw, 2026, 10, 25, 0)
        #expect(plan(.count(1, on: 1), now: autumn).reloadDate == autumn + 25 * 3600)
        let evening = TestZone.date("Asia/Beirut", 2026, 3, 28, 22)
        #expect(plan(.count(1, on: 1), zone: "Asia/Beirut", now: evening).reloadDate == evening + 2 * 3600)
    }
}
