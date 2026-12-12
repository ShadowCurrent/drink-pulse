import Foundation
@testable import drinkpulse

/// Returns a scripted free-space reading; `nil` means the capacity could not be read.
struct FakeStorageCapacity: StorageCapacityProviding {
    let available: Int64?

    func availableForImportantUsage(at url: URL) -> Int64? { available }
}
