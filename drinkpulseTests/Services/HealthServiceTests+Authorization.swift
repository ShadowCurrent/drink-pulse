import Foundation
import Testing
@testable import drinkpulse

@MainActor
extension HealthServiceTests {

    // MARK: - Authorization API

    @Test func requestAuthorization_returnsGranted() async {
        let fake = FakeHealthStore()
        fake.authResult = true
        let service = HealthService(store: fake)

        #expect(await service.requestAuthorization() == true)
    }

    @Test func requestAuthorization_returnsFalse_onError() async {
        let fake = FakeHealthStore()
        fake.authError = FakeHealthError.auth
        let service = HealthService(store: fake)

        #expect(await service.requestAuthorization() == false)
    }

    @Test func authorizationStatus_passesThroughStoreState() async {
        let fake = FakeHealthStore()
        fake.status = .denied
        let service = HealthService(store: fake)

        #expect(service.authorizationStatus() == .denied)
    }

    // MARK: - Production wiring

    @Test func defaultInit_buildsServiceFromFactoryStore() {
        let service = HealthService()

        _ = service.authorizationStatus()
        #expect(Bool(true))
    }
}
