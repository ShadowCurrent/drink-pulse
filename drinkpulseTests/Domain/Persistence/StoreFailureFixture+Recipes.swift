import Foundation

// Per-category recipes. Each recipe writes only into the fixture directory it is given.
extension StoreFailureFixture {

    /// Builds the fixture for `category` inside `directory` (which must already exist).
    static func make(_ category: StoreFailureCategory, in directory: URL) throws -> Fixture {
        throw BuildError.recipeMissing(category)
    }
}
