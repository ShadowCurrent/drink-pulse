import Testing
@testable import drinkpulse

@MainActor
struct DrinkServingOptionsTests {

    // MARK: - volumeOptions

    @Test func test_volumeOptions_keepsForeignVolume_asCurrent() {
        // 300 ml ("0.3 L") is a metric-only beer serving.
        let options = DrinkServingOptions.volumeOptions(for: .beer, in: .imperial, keeping: 300)
        let kept = options.first { $0.volumeMl == 300 }
        #expect(kept?.name(in: .imperial) == "Current")
        #expect(options.map(\.volumeMl) == options.map(\.volumeMl).sorted())
        #expect(options.count == DrinkTypePreset.beer.volumes(for: .imperial).count + 1)
    }

    @Test func test_volumeOptions_knownVolume_addsNothing() {
        let options = DrinkServingOptions.volumeOptions(for: .beer, in: .metric, keeping: 500)
        #expect(options == DrinkTypePreset.beer.volumes(for: .metric))
    }

    @Test func test_volumeOptions_noKeptVolume_isUnitServings() {
        let options = DrinkServingOptions.volumeOptions(for: .wine, in: .usCustomary, keeping: nil)
        #expect(options == DrinkTypePreset.wine.volumes(for: .usCustomary))
    }

    @Test func test_volumeOptions_custom_usesCustomVolumes() {
        let options = DrinkServingOptions.volumeOptions(for: .custom, in: .metric, keeping: nil)
        #expect(options == DrinkTypePreset.customVolumes(for: .metric))
    }

    @Test func test_volumeOptions_unitWithoutServings_usesAll() {
        let preset = DrinkTypePreset(
            category: .beer, name: "Test", icon: "🍺",
            volumes: [.init(descriptor: "Only metric", volumeMl: 250, regions: [.metric])],
            abvValues: [0.05], defaultVolumeMl: 250, defaultABV: 0.05
        )
        let options = DrinkServingOptions.volumeOptions(for: preset, in: .imperial, keeping: nil)
        #expect(options.map(\.volumeMl) == [250])
    }

    @Test func test_volumeOptions_twoForeignVolumes_areBothAddedInOrder() {
        let options = DrinkServingOptions.volumeOptions(for: .beer, in: .metric, keeping: [345, 150])
        #expect(options.filter { $0.name(in: .metric) == "Current" }.map(\.volumeMl) == [150, 345])
        #expect(options.map(\.volumeMl) == options.map(\.volumeMl).sorted())
    }

    @Test func test_volumeOptions_knownOrRepeatedVolume_addsNothing() {
        let options = DrinkServingOptions.volumeOptions(for: .beer, in: .metric, keeping: [345, 500, 345])
        #expect(options.count == DrinkTypePreset.beer.volumes(for: .metric).count + 1)
    }

    // MARK: - abvValues

    @Test func test_abvValues_followStep() {
        let fine = DrinkServingOptions.abvValues(for: .wine, stepPermille: 5)
        let coarse = DrinkServingOptions.abvValues(for: .wine, stepPermille: 10)
        #expect(fine.count == 201)
        #expect(fine.prefix(2) == [0, 0.005])
        #expect(coarse.count == 101)
        #expect(coarse.prefix(2) == [0, 0.01])
    }

    @Test func test_abvValues_ofEveryType_startAtZero() {
        for preset in DrinkTypePreset.all {
            let coarse = DrinkServingOptions.abvValues(for: preset, stepPermille: 5)
            let fine = DrinkServingOptions.abvValues(for: preset, stepPermille: 1)
            #expect(coarse.prefix(3) == [0, 0.005, 0.01], "\(preset.name)")
            #expect(fine.prefix(6) == [0, 0.001, 0.002, 0.003, 0.004, 0.005], "\(preset.name)")
        }
    }

    // MARK: - abvValues(keeping:)

    @Test func test_abvValues_offGridStrength_isAddedInOrder() {
        let grid = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5)
        let values = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: 0.051)
        #expect(values.contains(0.051))
        #expect(values.count == grid.count + 1)
        #expect(values == values.sorted())
    }

    @Test(arguments: [5, 1])
    func test_abvValues_keptStrength_isExact_andInOrder(step: Int) {
        let values = DrinkServingOptions.abvValues(for: .beer, stepPermille: step, keeping: 0.0525)
        #expect(values.contains(0.0525))
        #expect(values.count == DrinkServingOptions.abvValues(for: .beer, stepPermille: step).count + 1)
        #expect(values == values.sorted())
    }

    @Test func test_abvValues_onGridStrength_addsNothing() {
        let grid = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5)
        #expect(DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: 0.05) == grid)
    }

    @Test func test_abvValues_keptStrengthWithNoise_replacesItsGridValue() {
        // Two options with the same text would be confusing, and the stored value is the truth.
        let grid = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5)
        let values = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: 0.05.nextUp)
        #expect(values.contains(0.05.nextUp))
        #expect(values.count == grid.count)
    }

    @Test func test_abvValues_strengthOutsideThePresetRange_isAddedAtTheEnd() {
        let preset = DrinkTypePreset(
            category: .beer, name: "Test", icon: "🍺",
            volumes: [.init(descriptor: "Can", volumeMl: 500, regions: [.metric])],
            abvValues: [0.04, 0.045, 0.05], defaultVolumeMl: 500, defaultABV: 0.04
        )
        let values = DrinkServingOptions.abvValues(for: preset, stepPermille: 5, keeping: 0.08)
        #expect(values == [0.04, 0.045, 0.05, 0.08])
    }

    @Test func test_abvValues_noKeptStrength_isTheGrid() {
        #expect(DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: nil)
            == DrinkServingOptions.abvValues(for: .beer, stepPermille: 5))
    }

    // MARK: - counts

    @Test func test_counts_areOneToTwenty() {
        #expect(DrinkServingOptions.counts() == Array(1...20))
    }

    @Test(arguments: [1, 11, 20])
    func test_counts_offeredCount_addsNothing(count: Int) {
        #expect(DrinkServingOptions.counts(keeping: count) == Array(1...20))
    }

    @Test(arguments: [21, 25, 1000])
    func test_counts_largerCount_isAddedAtTheEnd(count: Int) {
        #expect(DrinkServingOptions.counts(keeping: count) == Array(1...20) + [count])
    }

    // MARK: - startingStrength

    @Test(arguments: [0.051, 0.0537, 0.0525, 0.05, 0.05.nextUp, 0.0, 0.003])
    func test_startingStrength_prefill_isExact(stored: Double) {
        let value = DrinkServingOptions.startingStrength(prefill: stored, for: .beer, stepPermille: 5)
        #expect(value == stored)
        #expect(DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: stored).contains(value),
                "The selected strength must be one of the options")
    }

    @Test func test_startingStrength_noPrefill_isThePresetDefaultOnTheGrid() {
        #expect(DrinkServingOptions.startingStrength(prefill: nil, for: .beer, stepPermille: 5) == 0.05)
    }

    // MARK: - Precision change on step 2

    @Test func test_stepChange_keepsThePrefilledStrength() {
        let coarse = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: 0.051)
        #expect(DrinkServingOptions.nearest(0.051, in: coarse) == 0.051)
    }

    @Test func test_stepChange_doesNotBringBackThePrefill_afterAnotherPick() {
        let coarse = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: 0.051)
        #expect(DrinkServingOptions.nearest(0.068, in: coarse) == 0.07)
    }

    // MARK: - nearest

    @Test func test_nearest_snapsToGrid() {
        let grid = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5)
        #expect(DrinkServingOptions.nearest(0.0537, in: grid) == 0.055)
    }

    /// A drink with alcohol must not become alcohol-free because of a coarser precision.
    @Test(arguments: [0.001, 0.002, 0.004])
    func test_nearest_aboveZero_neverBecomesZero(abv: Double) {
        let grid = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5)
        #expect(DrinkServingOptions.nearest(abv, in: grid) == 0.005)
    }

    @Test func test_nearest_zero_staysZero() {
        let grid = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5)
        #expect(DrinkServingOptions.nearest(0, in: grid) == 0)
    }

    @Test func test_nearest_emptyGrid_returnsInput() {
        #expect(DrinkServingOptions.nearest(0.0537, in: []) == 0.0537)
    }

    // MARK: - strength(_:for:stepPermille:) — final review fixes (Important 1 and 3)

    @Test func test_strength_onFineGrid_keepsATenth() {
        #expect(DrinkServingOptions.strength(0.053, for: .beer, stepPermille: 1) == 0.053)
    }

    @Test func test_strength_snapsToCoarseGrid() {
        #expect(DrinkServingOptions.strength(0.0537, for: .beer, stepPermille: 5) == 0.055)
    }

    @Test func test_strength_presetDefault_landsOnItsGrid() {
        let beer = DrinkTypePreset.beer
        let value = DrinkServingOptions.strength(
            beer.defaultABV, for: beer, stepPermille: 5)
        #expect(value == 0.05)
    }
}
