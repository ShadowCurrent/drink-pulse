import Foundation

#if DEBUG
/// Reads the store in the App Group a while after the tap, so that the iPhone can be locked meanwhile, and
/// sets the protection class again (ADR 0025, checklist A4 of plan 0059). It changes no record.
struct StoreLockedCheck {
    let location: StoreLocation
    var wait: Duration = .seconds(20)
    var protectedData: any ProtectedDataProviding = SystemProtectedData()
    var backgroundTasks: any BackgroundTaskProviding = SystemBackgroundTasks.shared
    var setClass: (URL) -> Void = FileProtection.setUntilFirstUnlock

    /// What to show. `isAvailable` is false only while the iPhone is locked and has a passcode.
    func run() async -> String {
        await backgroundTasks.run("Locked check") {
            // `try?`: only a cancellation ends the wait early, and nobody cancels this.
            try? await Task.sleep(for: wait)
            let isLocked = !protectedData.isAvailable
            // A second connection, read-only, beside the one of the app.
            let counts = StoreRecordCounts.read(at: location.storeURL)
            FileProtection.apply(to: location, setClass: setClass)
            return (isLocked ? "locked, " : "not locked, ") + (counts.map { "\($0.drinks) drinks" } ?? "unreadable")
        }
    }
}
#endif
