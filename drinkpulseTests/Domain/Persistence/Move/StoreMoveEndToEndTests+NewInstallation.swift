import Foundation
import SwiftData
import Testing
@testable import drinkpulse

/// First launches as on an iPhone: iOS creates the app container without `Application Support`, which
/// `LaunchFixture` otherwise always has.
extension StoreMoveEndToEndTests {

    @Test func test_newInstallation_getsItsReceipt_andALostStoreThenBlocks() async throws {
        try await LaunchFixture.with { fixture in
            try FileManager.default.removeItem(at: fixture.app)
            let first = try await fixture.launch(onOpened: fixture.addDrink)
            #expect(first.storeURL == fixture.location.storeURL)
            #expect(fixture.receipt?.origin == .created)

            try FileManager.default.removeItem(at: fixture.location.storeFolder)
            let before = try fixture.snapshot()
            let second = try await fixture.launch()
            #expect(second.blockedStep == .storeLost)
            #expect(second.openCalls == 0)
            #expect(try fixture.snapshot() == before, "no empty store in the place of the lost one")
        }
    }

    /// The build before this fix left installations without the folder and the receipt.
    @Test func test_installationWithoutAReceipt_getsItWithTheNextLaunch() async throws {
        try await LaunchFixture.with { fixture in
            _ = try await fixture.launch(onOpened: fixture.addDrink)
            try FileManager.default.removeItem(at: fixture.app)
            let launch = try await fixture.launch()
            #expect(launch.drinks == 1)
            #expect(fixture.receipt?.origin == .created)
        }
    }

    @Test func test_newInstallation_withoutAnAppGroup_keepsItsDrinks() async throws {
        try await LaunchFixture.with { fixture in
            try FileManager.default.removeItem(at: fixture.app)
            let first = try await fixture.launch(hasAppGroup: false, onOpened: fixture.addDrink)
            #expect(first.error == nil)
            #expect(first.storeURL == fixture.location.oldStoreURL)
            #expect(fixture.state(ofStore: fixture.location.oldStoreURL)?.schemaMarker != nil)
            let second = try await fixture.launch(hasAppGroup: false)
            #expect(second.drinks == 1)
        }
    }
}
