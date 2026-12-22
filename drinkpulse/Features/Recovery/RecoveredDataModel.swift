import Foundation
import SwiftData
import SwiftUI
import OSLog

/// The recovered copies and what happens to them, for every screen that shows them (REC-07 to
/// REC-10). It lives above the screens, so an operation goes on when its screen is left.
@MainActor @Observable
final class RecoveredDataModel {
    static let logger = Logger(subsystem: "com.drinkpulse.app", category: "RecoveredData")

    /// Newest first. Includes copies whose content is not known yet and empty ones.
    private(set) var copies: [RecoveredCopyState] = []

    @ObservationIgnored let catalog: RecoveredCopyCatalog?
    @ObservationIgnored let now: () -> Date
    @ObservationIgnored let announce: (AttributedString) -> Void
    @ObservationIgnored private let loader: RecoveredCopyLoader?
    @ObservationIgnored private let scratchRoot: URL

    init(
        catalog: RecoveredCopyCatalog?, loader: RecoveredCopyLoader?, scratchRoot: URL = .temporaryDirectory,
        now: @escaping () -> Date = { .now },
        announce: @escaping (AttributedString) -> Void = { AccessibilityNotification.Announcement($0).post() }
    ) {
        self.catalog = catalog
        self.loader = loader
        self.scratchRoot = scratchRoot
        self.now = now
        self.announce = announce
    }

    var unhandled: [RecoveredCopyState] { [] }
    var handled: [RecoveredCopyState] { [] }

    func state(_ id: String) -> RecoveredCopyState? { copies.first { $0.id == id } }

    func update(_ id: String, _ change: (inout RecoveredCopyState) -> Void) {
        guard let index = copies.firstIndex(where: { $0.id == id }) else { return }
        change(&copies[index])
    }

    func start() async {}
    func reload() async {}
}
