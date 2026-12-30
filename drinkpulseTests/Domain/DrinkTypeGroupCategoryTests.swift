import Testing
@testable import drinkpulse

@MainActor
struct DrinkTypeGroupCategoryTests {
    @Test(arguments: DrinkCategory.allCases)
    func everyCategory_isInTheGroupOfItsAddDrinkRow(category: DrinkCategory) {
        let row = DrinkTypeGroup.pickerCategory(for: category)
        let groups = DrinkTypeGroup.allCases.filter { $0.presets.contains { $0.category == row } }
        #expect(groups == [DrinkTypeGroup(category: category)])
    }

    @Test func chartOrder_holdsEveryGroupOnce() {
        #expect(DrinkTypeGroup.chartOrder == [.beerCider, .wine, .mixed, .spirits])
    }

    @Test func test_pickerCategory_mapsCognacToBrandy_andKeepsOthers() {
        #expect(DrinkTypeGroup.pickerCategory(for: .cognac) == .brandy)
        for category in DrinkCategory.allCases where category != .cognac {
            #expect(DrinkTypeGroup.pickerCategory(for: category) == category)
        }
    }
}
