import UIKit

/// Whether protected data (the store under Data Protection) can be read now, and a stream of
/// "became available" events (Phase 14, REC-03, D-02, D-06).
@MainActor
protocol ProtectedDataProviding: AnyObject {
    var isAvailable: Bool { get }
    func becameAvailable() -> AsyncStream<Void>
}

/// System adapter. The only `import UIKit` outside the three ADR UIKit areas: owner-approved
/// UIKit API use behind a `Services/` protocol, not a UIKit component (research A8, owner
/// decision 2026-12-11; ADR-0017 in plan 14-05).
///
/// Apple sources (Xcode DocumentationSearch, 2026-12-11/12):
/// - `UIApplication.isProtectedDataAvailable` (UIKit, iOS 4+).
/// - `UIApplication.protectedDataDidBecomeAvailableNotification` (UIKit, iOS 4+, no `userInfo`).
/// - `UIApplication.ProtectedDataDidBecomeAvailableMessage` (UIKit, iOS 26+) with
///   `NotificationCenter.MessageIdentifier.protectedDataDidBecomeAvailable`, observed through
///   `NotificationCenter.addObserver(of:for:using:)`.
final class SystemProtectedData: ProtectedDataProviding {

    var isAvailable: Bool {
        UIApplication.shared.isProtectedDataAvailable
    }

    func becameAvailable() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        let token = NotificationCenter.default.addObserver(
            of: UIApplication.self, for: .protectedDataDidBecomeAvailable
        ) { _ in
            continuation.yield()
        }
        continuation.onTermination = { _ in
            Task { @MainActor in NotificationCenter.default.removeObserver(token) }
        }
        return stream
    }
}
