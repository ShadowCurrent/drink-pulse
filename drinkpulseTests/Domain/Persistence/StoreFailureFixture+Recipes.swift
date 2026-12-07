import Foundation

// Per-category recipes. Each recipe writes only into the fixture directory it is given.
extension StoreFailureFixture {

    /// Number of bytes in the garbage fixture's main file.
    static let garbageByteCount = 4096

    /// Builds the fixture for `category` inside `directory` (which must already exist).
    static func make(_ category: StoreFailureCategory, in directory: URL) throws -> Fixture {
        let storeURL = directory.appendingPathComponent(storeFileName)
        switch category {
        case .garbage:
            try writeGarbage(to: storeURL)
            return Fixture(directory: directory, storeURL: storeURL, category: category, sourceWalBytes: nil)
        default:
            throw BuildError.recipeMissing(category)
        }
    }

    // MARK: - Public helpers

    /// Seeds a valid V5 store with one profile, one template and `events` events.
    static func seedValidStore(at url: URL, events: Int) throws {
        throw BuildError.seedFailed
    }

    // MARK: - Recipes

    /// A deterministic 4096-byte pattern (byte `i` is `i % 251`), no sidecars. No random source,
    /// so every run sees the same bytes.
    private static func writeGarbage(to url: URL) throws {
        let bytes = Data((0..<garbageByteCount).map { UInt8($0 % 251) })
        try bytes.write(to: url)
    }
}
