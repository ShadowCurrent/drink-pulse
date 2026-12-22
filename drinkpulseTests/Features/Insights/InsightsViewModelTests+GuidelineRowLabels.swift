import Testing
import Foundation
@testable import drinkpulse

/// Guideline Comparison row marker (backlog S5 / plan 0046 review M4): the user's guideline keeps a
/// visible check mark in its title, while VoiceOver hears "<name>, your guideline" instead.
@MainActor
extension InsightsViewModelTests {

    private static let checkMark = "\u{2713}"

    private func viewModel(profileGuideline: GuidelineChoice?) -> InsightsViewModel {
        let vm = InsightsViewModel()
        if let profileGuideline {
            vm.profile = UserProfile(guidelineChoice: profileGuideline)
        }
        return vm
    }

    @Test func test_comparisonRowTitle_appendsCheckMark_onlyForUsersGuideline() {
        let vm = viewModel(profileGuideline: .who)
        let titles = vm.guidelineComparisons.map { vm.comparisonRowTitle(for: $0) }
        #expect(titles == ["WHO \(Self.checkMark)", "NHS (UK)", "DHS (DE)", "US", "AU", "CA"])
    }

    @Test func test_comparisonRowSpokenTitle_saysYourGuideline_withoutCheckMark() {
        let vm = viewModel(profileGuideline: .who)
        let labels = vm.guidelineComparisons.map { vm.comparisonRowSpokenTitle(for: $0) }
        #expect(labels == ["WHO, your guideline", "NHS (UK)", "DHS (DE)", "US", "AU", "CA"])
        #expect(!labels.contains { $0.contains(Self.checkMark) })
    }

    @Test func test_comparisonRowMarker_followsProfileGuideline() {
        let vm = viewModel(profileGuideline: .uk)
        let rows = vm.guidelineComparisons
        #expect(rows.map { vm.comparisonRowTitle(for: $0) }
            == ["WHO", "NHS (UK) \(Self.checkMark)", "DHS (DE)", "US", "AU", "CA"])
        #expect(rows.map { vm.comparisonRowSpokenTitle(for: $0) }
            == ["WHO", "NHS (UK), your guideline", "DHS (DE)", "US", "AU", "CA"])
    }

    @Test func test_comparisonRowMarker_isAbsent_whenGuidelineIsNotCompared() {
        let vm = viewModel(profileGuideline: .custom)
        let rows = vm.guidelineComparisons
        #expect(!rows.contains { vm.comparisonRowTitle(for: $0).contains(Self.checkMark) })
        #expect(!rows.contains { vm.comparisonRowSpokenTitle(for: $0).contains("your guideline") })
    }

    @Test func test_comparisonRowMarker_isAbsent_whenProfileIsNil() {
        let vm = viewModel(profileGuideline: nil)
        let row = GuidelineComparison(guideline: .who, name: "WHO", consumedGrams: 20, limitGrams: 100)
        #expect(vm.comparisonRowTitle(for: row) == "WHO")
        #expect(vm.comparisonRowSpokenTitle(for: row) == "WHO")
    }
}
