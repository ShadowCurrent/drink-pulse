import Testing
@testable import drinkpulse

struct UnitSystemTotalVolumeTests {
    @Test(arguments: [
        (0.0, "0", "ml"), (233.5, "234", "ml"), (999.4, "999", "ml"), (999.6, "1.0", "liters"),
        (3040, "3.0", "liters"), (99_940, "99.9", "liters"), (99_960, "100", "liters"), (177_300, "177", "liters"),
    ])
    func metric_usesMillilitresBelowOneLitre(ml: Double, value: String, unit: String) {
        let total = UnitSystem.metric.totalVolume(ml: ml)
        #expect(total.value == value)
        #expect(total.unit == unit)
    }

    @Test func otherSystems_useTheirFluidOunces() {
        // 3040 / 29.5735 = 102.8; 3040 / 28.4131 = 107.0; 233.5 / 29.5735 = 7.9
        #expect(UnitSystem.usCustomary.totalVolume(ml: 3040) == .init(value: "103", unit: "fl oz"))
        #expect(UnitSystem.imperial.totalVolume(ml: 3040) == .init(value: "107", unit: "fl oz"))
        #expect(UnitSystem.usCustomary.totalVolume(ml: 233.5) == .init(value: "7.9", unit: "fl oz"))
    }
}
