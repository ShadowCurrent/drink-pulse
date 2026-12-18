import SwiftUI
import Testing
@testable import drinkpulse

/// Every search result row draws the match in bold. Bold glyphs are wider, so a row with a match
/// has a wider ideal size; XCUITest cannot read a font weight.
@MainActor @Suite struct SearchMatchRowRenderingTests {

    private func width(_ view: some View) throws -> CGFloat {
        try #require(ImageRenderer(content: view.fixedSize()).uiImage).size.width
    }

    /// Longer than the serving line, so the name sets the width of the row.
    private let name = "Wheat Beer From The Mountain Brewery Wheat Beer"

    @Test func recentDrinkRow_drawsTheMatchInBold() throws {
        let drink = RecentDrink(category: .beer, icon: "🍺", volumeMl: 500, abv: 0.05, customName: name)
        let plain = try width(RecentDrinkRow(drink: drink, unitSystem: .metric))
        let match = try width(RecentDrinkRow(drink: drink, unitSystem: .metric, searchQuery: name))
        #expect(match > plain)
    }

    @Test func drinkTypeLabel_drawsTheMatchInBold() throws {
        let preset = DrinkTypePreset.preset(for: .brandy)
        let plain = try width(DrinkTypeLabel(preset: preset))
        let match = try width(DrinkTypeLabel(preset: preset, searchQuery: preset.name))
        #expect(match > plain)
    }

    @Test func eventRow_drawsTheMatchInBold() throws {
        let event = ConsumptionEvent(volumeMl: 500, abv: 0.05, category: .beer, icon: "🍺", customName: name)
        let plain = try width(EventRow(event: event, unitContext: RowUnitContext(nil)))
        let match = try width(EventRow(event: event, unitContext: RowUnitContext(nil), searchQuery: name))
        #expect(match > plain)
    }
}
