import Foundation
import Testing
@testable import drinkpulse

/// The simulator does not keep a protection class (it reads back as nil), so only an iPhone can show that
/// the class arrives.
@MainActor
struct FileProtectionTests {
    @Test func test_setUntilFirstUnlock_keepsTheContents() throws {
        try StoreFailureFixture.withTemporaryDirectory { folder in
            let file = folder.appending(path: "default.store")
            try Data("main".utf8).write(to: file)

            FileProtection.setUntilFirstUnlock(file)
            FileProtection.setUntilFirstUnlock(folder)

            #expect(try MoveFixture.files(in: folder) == ["default.store": Data("main".utf8)])
        }
    }
}
