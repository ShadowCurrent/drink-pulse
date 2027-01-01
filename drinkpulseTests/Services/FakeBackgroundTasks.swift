import UIKit
@testable import drinkpulse

/// Writes down each begin and end. `expire()` does what the system does when the time is up.
@MainActor
final class FakeBackgroundTasks: BackgroundTaskProviding {
    enum Event: Equatable { case begin(String), end }

    private(set) var events: [Event] = []
    /// An end for a task that does not run.
    private(set) var wrongEnds = 0
    /// Like a system that has no background time left.
    var refuses = false
    /// Called at each begin and end, to look at the files at that moment.
    var onEvent: (Event) -> Void = { _ in }

    private var handlers: [UIBackgroundTaskIdentifier: @MainActor @Sendable () -> Void] = [:]
    private var last = 0

    var running: Int { handlers.count }

    func begin(_ name: String, onExpiration: @escaping @MainActor @Sendable () -> Void) -> UIBackgroundTaskIdentifier {
        note(.begin(name))
        guard !refuses else { return .invalid }
        last += 1
        let identifier = UIBackgroundTaskIdentifier(rawValue: last)
        handlers[identifier] = onExpiration
        return identifier
    }

    func end(_ identifier: UIBackgroundTaskIdentifier) {
        if handlers.removeValue(forKey: identifier) == nil { wrongEnds += 1 }
        note(.end)
    }

    func expire() {
        for handler in Array(handlers.values) { handler() }
    }

    private func note(_ event: Event) {
        events.append(event)
        onEvent(event)
    }
}
