import Foundation

/// The free-space bound before a migrating open: max(4.5 x S, 50 MB), S = summed size of the
/// present store files, decimal MB (REC-16, D-05). The factor matches the measured peak of a
/// failed-migration retry (owner decision 2026-12-13, plan 14-05). An unreadable capacity
/// proceeds (A6).
nonisolated enum StoragePreflight {
    static let floorBytes: Int64 = 50_000_000
    static let bytesPerMB: Int64 = 1_000_000

    enum PreflightResult: Equatable, Sendable {
        case proceed
        case proceedCapacityUnknown
        case insufficient(neededMB: Int)
    }

    /// 4.5 x S rounded up, saturating at `Int64.max`, never below the 50 MB floor.
    static func requiredBytes(storeBytes: Int64) -> Int64 {
        let (nineTimes, overflow) = storeBytes.multipliedReportingOverflow(by: 9)
        let bound = overflow ? Int64.max : nineTimes / 2 + nineTimes % 2
        return max(bound, floorBytes)
    }

    /// `neededMB` is the shortfall rounded up to whole MB, at least 1.
    static func check(storeBytes: Int64, available: Int64?) -> PreflightResult {
        guard let available else { return .proceedCapacityUnknown }
        let required = requiredBytes(storeBytes: storeBytes)
        guard available < required else { return .proceed }
        let shortfall = required - max(available, 0)
        let megabytes = shortfall / bytesPerMB + (shortfall % bytesPerMB == 0 ? 0 : 1)
        return .insufficient(neededMB: Int(max(megabytes, 1)))
    }
}
