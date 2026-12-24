import Foundation
import Testing
import UIKit
@testable import drinkpulse

@MainActor
@Suite struct TodayDateImageTests {
    private func image(day: Int) throws -> UIImage {
        let date = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 12)))
        return try #require(TodayDateImage.make(for: date, scale: 3))
    }

    /// Template: the bar tints it for light and dark. 36 pt: the content size of a bar button.
    @Test func test_image_isTemplateThatFitsBarButton() throws {
        let image = try image(day: 30)
        #expect(image.renderingMode == .alwaysTemplate)
        #expect(image.size.width <= 36 && image.size.height <= 36)
    }

    /// 17 and 24 December 2026 are both Thursdays, 24 December 2027 is a Friday.
    @Test func test_image_showsDayNumberAndWeekday() throws {
        let thursday24 = try image(day: 24).pngData()
        let friday = try #require(Calendar.current.date(from: DateComponents(year: 2027, month: 12, day: 24, hour: 12)))
        #expect(try image(day: 17).pngData() != thursday24)
        #expect(TodayDateImage.make(for: friday, scale: 3)?.pngData() != thursday24)
        #expect(try image(day: 24).pngData() == thursday24)
    }
}
