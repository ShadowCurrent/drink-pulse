import Foundation

/// The copies whose read has started and not finished.
nonisolated struct RecoveredReadMarker: Sendable {
    static let fileName = "reading.json"
    let root: URL

    func interruptedReads() -> Set<String> { [] }
    func begin(_ id: String) throws {}
    func end(_ id: String) {}
}
