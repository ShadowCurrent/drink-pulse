import Foundation
import Testing

@MainActor
struct StoreHandlesTests {

    @Test func openFile_isListed_alsoAfterItWasMoved_untilItCloses() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let file = directory.appendingPathComponent("a")
            try Data("x".utf8).write(to: file)
            #expect(StoreHandles.openFiles(under: directory).isEmpty)

            let handle = try FileHandle(forReadingFrom: file)
            #expect(StoreHandles.openFiles(under: directory).count == 1)
            try FileManager.default.moveItem(at: file, to: directory.appendingPathComponent("b"))
            #expect(StoreHandles.openFiles(under: directory).map { ($0 as NSString).lastPathComponent } == ["b"])

            try handle.close()
            #expect(StoreHandles.openFiles(under: directory).isEmpty)
        }
    }

    @Test func waitUntilClosed_returnsFalse_whenTheFileStaysOpen() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let file = directory.appendingPathComponent("a")
            try Data("x".utf8).write(to: file)
            let handle = try FileHandle(forReadingFrom: file)
            #expect(!StoreHandles.waitUntilClosed(under: directory, timeout: .milliseconds(20)))
            try handle.close()
            #expect(StoreHandles.waitUntilClosed(under: directory, timeout: .milliseconds(20)))
        }
    }
}
