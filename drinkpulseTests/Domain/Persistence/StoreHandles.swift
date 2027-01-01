import Foundation

/// The regular files of a store directory that this process still has open. SwiftData may close
/// its SQLite connections shortly after a container is released or its `init` has thrown, so a test
/// that moves or measures store files waits here first. Open directories do not count: the disk
/// meter opens them itself.
nonisolated enum StoreHandles {

    /// Paths of the open files under `directory`, which needs a unique name. A file that was moved
    /// inside the directory while open is listed at its new path.
    static func openFiles(under directory: URL) -> [String] {
        let name = "/\(directory.lastPathComponent)/"
        var paths: [String] = []
        var buffer = [CChar](repeating: 0, count: Int(MAXPATHLEN))
        for descriptor in 0..<min(getdtablesize(), 10_240) {
            var info = stat()
            guard fstat(descriptor, &info) == 0, info.st_mode & S_IFMT == S_IFREG,
                  fcntl(descriptor, F_GETPATH, &buffer) == 0 else { continue }
            let path = buffer.withUnsafeBufferPointer { $0.baseAddress.map { String(cString: $0) } } ?? ""
            if path.contains(name) { paths.append(path) }
        }
        return paths
    }

    /// Blocks until no file under `directory` is open; false when `timeout` passes first.
    static func waitUntilClosed(under directory: URL, timeout: Duration = .seconds(10)) -> Bool {
        let deadline = ContinuousClock.now + timeout
        while !openFiles(under: directory).isEmpty {
            guard ContinuousClock.now < deadline else { return false }
            usleep(1_000)
        }
        return true
    }
}
