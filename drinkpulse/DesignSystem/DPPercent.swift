import Foundation

/// Compile-only skeleton (RED step).
nonisolated enum DPPercent {
    static func limitPercent(_ fraction: Double) -> Int { 0 }
    static func limitText(_ fraction: Double) -> String { "0%" }
    static func sharePercent(_ fraction: Double) -> Int { 0 }
    static func shareText(_ fraction: Double) -> String { "0%" }
}
