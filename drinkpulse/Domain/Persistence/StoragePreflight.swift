import Foundation

/// The free-space bound before a migrating open: max(3 x S, 50 MB), S = summed size of the
/// present store files, decimal MB (REC-16, D-05). An unreadable capacity proceeds (A6).
nonisolated enum StoragePreflight {
    static let floorBytes: Int64 = 50_000_000
    static let bytesPerMB: Int64 = 1_000_000

    enum PreflightResult: Equatable, Sendable {
        case proceed
        case proceedCapacityUnknown
        case insufficient(neededMB: Int)
    }

    /// 3 x S saturating at `Int64.max`, never below the 50 MB floor.
    static func requiredBytes(storeBytes: Int64) -> Int64 {
        let (tripled, overflow) = storeBytes.multipliedReportingOverflow(by: 3)
        return max(overflow ? Int64.max : tripled, floorBytes)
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
