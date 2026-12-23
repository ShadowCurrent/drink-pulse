import Foundation
import Testing
@testable import drinkpulse

/// Review of phase 15: what the card on Today shows after the app was started again. The second
/// model reads the same folder and shares nothing else with the first.
extension RecoveredDataModelTests {

    enum Handling: String, CaseIterable, Sendable { case dismiss, export, restore }

    private func restarted(_ harness: Harness) async -> RecoveredDataModel {
        let records = Self.twoDrinks
        let model = RecoveredDataModel(
            catalog: harness.fixture.catalog,
            loader: RecoveredCopyLoader(marker: RecoveredReadMarker(root: harness.fixture.root)) { name in
                if name == Harness.oldest { throw RecoveredCopyReadError.openFailed }
                return records
            },
            scratchRoot: harness.fixture.scratchRoot
        )
        await model.start()
        return model
    }

    @Test(arguments: Handling.allCases)
    func afterARestart_aHandledCopyHasNoCard(_ handling: Handling) async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            try harness.fixture.addPlaceholder(Harness.oldest)
            switch handling {
            case .dismiss: #expect(harness.model.dismiss(Harness.newest))
            case .restore: await harness.model.restore(Harness.newest, in: harness.context)?.value
            case .export:
                #expect(harness.model.prepareExport(Harness.newest) != nil)
                harness.model.exportEnded(Harness.newest, leftOut: 0, result: .success(URL(filePath: "/dev/null")))
            }

            let model = await restarted(harness)

            #expect(model.handled.map(\.id) == [Harness.newest])
            #expect(model.unhandled.map(\.id) == [Harness.oldest], "An unreadable copy keeps its card")
        }
    }

    @Test func afterARestart_anUnhandledCopyStillHasItsCard() async throws {
        try await Harness.opened(Self.twoDrinks) { harness in
            harness.model.screenDisappeared(Harness.newest)
            let model = await restarted(harness)
            #expect(model.unhandled.map(\.id) == [Harness.newest])
        }
    }
}
