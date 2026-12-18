import Testing
import UIKit
@testable import drinkpulse

@MainActor
@Suite struct TodayToolbarItemTests {
    /// A misspelled or unavailable symbol name would leave the vertical bar with an empty button.
    @Test func test_symbol_existsInSFSymbols() {
        #expect(UIImage(systemName: TodayToolbarItem.symbol) != nil)
    }
}
