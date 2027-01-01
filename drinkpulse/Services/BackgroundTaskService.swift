import OSLog
import UIKit

private let log = Logger(subsystem: "com.drinkpulse.app", category: "background")

/// Asks the system to let work finish after the app went to the background. An app that is suspended while
/// it holds a file lock in the App Group is ended with `0xdead10cc` (ADR 0025, decision 15).
///
/// Apple sources (Xcode DocumentationSearch, 2027-01-02), UIKit, iOS 4+:
/// `UIApplication.beginBackgroundTask(withName:expirationHandler:)` and `endBackgroundTask(_:)`. Begin as early
/// as possible, before the app is in the background; each begin needs an end, also after the expiration.
@MainActor
protocol BackgroundTaskProviding: AnyObject {
    /// `.invalid` when the system allows no background time.
    func begin(_ name: String, onExpiration: @escaping @MainActor @Sendable () -> Void) -> UIBackgroundTaskIdentifier
    func end(_ identifier: UIBackgroundTaskIdentifier)
}

final class SystemBackgroundTasks: BackgroundTaskProviding {
    static let shared = SystemBackgroundTasks()

    func begin(_ name: String, onExpiration: @escaping @MainActor @Sendable () -> Void) -> UIBackgroundTaskIdentifier {
        UIApplication.shared.beginBackgroundTask(withName: name, expirationHandler: onExpiration)
    }

    func end(_ identifier: UIBackgroundTaskIdentifier) {
        UIApplication.shared.endBackgroundTask(identifier)
    }
}

extension BackgroundTaskProviding {
    /// Begins before `work` and ends after it, also when it throws.
    func run<Value, Failure: Error>(
        _ name: String, _ work: () async throws(Failure) -> Value
    ) async throws(Failure) -> Value {
        let task = BackgroundTask(name, provider: self)
        defer { task.end() }
        return try await work()
    }
}

/// One begun task that ends exactly once: by `end()` or by the expiration, whichever comes first.
@MainActor
final class BackgroundTask {
    private(set) var isEnded = false
    private let provider: any BackgroundTaskProviding
    private var identifier = UIBackgroundTaskIdentifier.invalid

    init(_ name: String, provider: any BackgroundTaskProviding) {
        self.provider = provider
        // Keeps `self` until the end, so that the expiration ends the task also when its owner is gone.
        let identifier = provider.begin(name) {
            log.notice("Background time is up: \(name, privacy: .public)")
            self.end()
        }
        self.identifier = identifier
        // The time can be up before `begin` returned.
        if isEnded, identifier != .invalid { provider.end(identifier) }
    }

    func end() {
        guard !isEnded else { return }
        isEnded = true
        if identifier != .invalid { provider.end(identifier) }
    }
}

/// The time around the background: from the moment a scene stops being active until the last save and the
/// refresh of the widget after it.
@MainActor
final class SceneBackgroundTask {
    private let provider: any BackgroundTaskProviding
    private let grace: Duration
    private var task: BackgroundTask?
    private var ending: Task<Void, Never>?

    /// `grace`: SwiftData saves by itself when a scene changes its state, at a moment that Apple does not
    /// document, and the save brings one more refresh. Both come right after the scene is in the background.
    init(provider: any BackgroundTaskProviding, grace: Duration = .seconds(2)) {
        self.provider = provider
        self.grace = grace
    }

    /// The scene is not active any more. Apple asks to begin before the background.
    func willLeave() {
        guard task?.isEnded ?? true else { return }
        task = BackgroundTask("Save and refresh", provider: provider)
    }

    /// The scene is in the background, and the last refresh is done.
    func didLeave() {
        willLeave()
        ending?.cancel()
        ending = Task { [grace, task] in
            // `try?`: the only error is the cancellation, and then the scene is back.
            try? await Task.sleep(for: grace)
            guard !Task.isCancelled else { return }
            task?.end()
        }
    }

    func didReturn() {
        ending?.cancel()
        ending = nil
        task?.end()
        task = nil
    }
}
