import Foundation
import Testing

@MainActor
struct DiskUsageMeterTests {

    /// The poller measures a large file and is slow to record it. `whileSampling` must not return
    /// before that, or the old size counts as a peak of the next window.
    @Test func lateSample_doesNotReachTheNextWindow() throws {
        try StoreFailureFixture.withTemporaryDirectory { directory in
            let large = directory.appendingPathComponent("large")
            try Data(count: 1_000_000).write(to: large)
            let meter = DiskUsageMeter(directory: directory, excludedNames: [])
            let measured = DispatchSemaphore(value: 0)
            meter.beforeRecording = {
                guard !Thread.isMainThread else { return }
                measured.signal()
                usleep(100_000)
            }
            try meter.whileSampling {
                #expect(measured.wait(timeout: .now() + 10) == .success, "the poller never sampled")
                try FileManager.default.removeItem(at: large)
            }
            meter.resetPeak()
            usleep(300_000)
            #expect(meter.peakBytes == 0, "a sample of the previous window was counted")
        }
    }
}
