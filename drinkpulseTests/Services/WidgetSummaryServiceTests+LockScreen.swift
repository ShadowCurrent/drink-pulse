import Foundation
import Testing
@testable import drinkpulse

extension WidgetSummaryServiceTests {
    @Test func refresh_writesTheLockScreenSetting_andReloadsWhenItChanges() {
        var showsAmounts = false
        let service = WidgetSummaryService(file: file, reloader: reloader, delay: .milliseconds(20),
                                           showsLockScreenAmounts: { showsAmounts })
        refresh(service)
        #expect(written?.showsLockScreenAmounts == false)
        let reloads = reloader.reloads

        showsAmounts = true
        refresh(service)
        #expect(written?.showsLockScreenAmounts == true)
        #expect(reloader.reloads == reloads + 1)

        refresh(service)
        #expect(reloader.reloads == reloads + 1)
    }

    /// A file that an earlier version of the app wrote is still usable, and hides the amounts.
    @Test func read_fileWithoutTheSetting_keepsTheDays() throws {
        var summary = WidgetSummary.sample(now: now)
        summary.showsLockScreenAmounts = true
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(summary)) as? [String: Any])
        object["showsLockScreenAmounts"] = nil
        try JSONSerialization.data(withJSONObject: object).write(to: file.url)

        #expect(written?.days.count == WidgetSummary.dayCount)
        #expect(written?.showsLockScreenAmounts == nil)
    }
}
