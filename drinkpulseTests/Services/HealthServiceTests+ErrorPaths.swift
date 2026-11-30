import Foundation
import Testing
@testable import drinkpulse

@MainActor
extension HealthServiceTests {

    // MARK: - Error paths (swallowed, never thrown; event stays consistent)

    @Test func write_swallowsSaveError_andLeavesUUIDNil() async {
        let fake = FakeHealthStore()
        fake.throwOnSave = true
        let service = HealthService(store: fake)
        let event = makeEvent()

        await service.write(event)

        #expect(fake.saveCount == 1)
        #expect(event.healthKitUUID == nil)
    }

    @Test func remove_swallowsDeleteError_andStillClearsField() async {
        let event = makeEvent()
        let sample = UUID()
        let fake = FakeHealthStore(seed: [event.uuid: sample])
        fake.throwOnDelete = true
        event.healthKitUUID = sample
        let service = HealthService(store: fake)

        await service.remove(event)

        #expect(fake.deleteCount == 1)
        #expect(event.healthKitUUID == nil)
    }

    @Test func write_swallowsQueryError_andLeavesUUIDNil() async {
        let fake = FakeHealthStore()
        fake.throwOnQuery = true
        let service = HealthService(store: fake)
        let event = makeEvent()

        await service.write(event)

        #expect(event.healthKitUUID == nil)
    }
}
