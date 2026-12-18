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
            abvValues: [0.05], defaultVolumeMl: 250, defaultABVIndex: 0
        )
        let options = DrinkServingOptions.volumeOptions(for: preset, in: .imperial, keeping: nil)
        #expect(options.map(\.volumeMl) == [250])
    }

    // MARK: - abvValues

    @Test func test_abvValues_followStep() {
        let fine = DrinkServingOptions.abvValues(for: .wine, stepPermille: 5)
        let coarse = DrinkServingOptions.abvValues(for: .wine, stepPermille: 10)
        #expect(fine.count == 200)
        #expect(fine.prefix(2) == [0.005, 0.010])
        #expect(coarse.count == 100)
        #expect(coarse.prefix(2) == [0.005, 0.015])
    }

    // MARK: - abvValues(keeping:)

    @Test func test_abvValues_offGridStrength_isAddedInOrder() {
        let grid = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5)
        let values = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: 0.051)
        #expect(values.contains(0.051))
        #expect(values.count == grid.count + 1)
        #expect(values == values.sorted())
    }

    @Test func test_abvValues_keptStrength_isRoundedToATenth() {
        let values = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: 0.0512)
        #expect(values.contains(0.051))
        #expect(!values.contains(0.0512))
    }

    @Test(arguments: [0.05, 0.0502])
    func test_abvValues_onGridStrength_addsNothing(abv: Double) {
        let grid = DrinkServingOptions.abvValues(for: .beer, stepPermille: 5)
        #expect(DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: abv) == grid)
    }

    @Test func test_abvValues_strengthOutsideThePresetRange_isAddedAtTheEnd() {
        let preset = DrinkTypePreset(
            category: .beer, name: "Test", icon: "🍺",
            volumes: [.init(descriptor: "Can", volumeMl: 500, regions: [.metric])],
            abvValues: [0.04, 0.045, 0.05], defaultVolumeMl: 500, defaultABVIndex: 0
        )
        let values = DrinkServingOptions.abvValues(for: preset, stepPermille: 5, keeping: 0.08)
        #expect(values == [0.04, 0.045, 0.05, 0.08])
    }

    @Test func test_abvValues_noKeptStrength_isTheGrid() {
        #expect(DrinkServingOptions.abvValues(for: .beer, stepPermille: 5, keeping: nil)
            == DrinkServingOptions.abvValues(for: .beer, stepPermille: 5))
    }

    // MARK: - startingStrength

    @Test(arguments: [(0.051, 0.051), (0.0537, 0.054), (0.05, 0.05)])
    func test_startingStrength_prefill_isKeptAtATenth(stored: Double, expected: Double) {
        let value = DrinkServingOptions.startingStrength(prefill: stored, for: .beer, stepPermille: 5)
        #expect(value == expected)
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

    @Test func test_nearest_emptyGrid_returnsInput() {
        #expect(DrinkServingOptions.nearest(0.0537, in: []) == 0.0537)
    }

    // MARK: - strength(_:for:stepPermille:) — final review fixes (Important 1 and 3)

    @Test func test_strength_keepsStoredABV_onFineGrid() {
        // A Recent 5.3 % beer at 0.1 % precision stays 5.3 %, not the 0.5 % grid's 5.5 %.
        #expect(DrinkServingOptions.strength(0.053, for: .beer, stepPermille: 1) == 0.053)
    }

    @Test func test_strength_snapsToCoarseGrid() {
        #expect(DrinkServingOptions.strength(0.0537, for: .beer, stepPermille: 5) == 0.055)
    }

    @Test func test_strength_newTypeDefault_landsOnItsGrid() {
        // Changing an event to Beer starts at Beer's default strength on the user's grid.
        let beer = DrinkTypePreset.beer
        let value = DrinkServingOptions.strength(
            beer.abvValues[beer.defaultABVIndex], for: beer, stepPermille: 5)
        #expect(value == 0.05)
    }
}
