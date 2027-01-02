import Foundation
import SwiftData

#if DEBUG
/// Looks at the store in the App Group a while after the tap, so that the iPhone can be locked meanwhile, and
/// then also saves (ADR 0025, checklist A4 of plan 0059). It measures the protection classes and never sets
/// one: a repair would hide what it is for. It touches no drink.
struct StoreLockedCheck {
    /// The user can delete it in Settings > Drink List when a kill or a failed delete leaves it there.
    static let templateName = "Locked Check (delete me)"

    let location: StoreLocation
    /// The one of the app, because its saves are the question.
    let context: ModelContext
    var wait: Duration = .seconds(20)
    var protectedData: any ProtectedDataProviding = SystemProtectedData()
    var backgroundTasks: any BackgroundTaskProviding = SystemBackgroundTasks.shared
    var readClass: (URL) -> FileProtectionType? = FileProtection.currentClass
    var save: (ModelContext) throws -> Void = { try $0.save() }

    /// What to show. `isAvailable` is false only while the iPhone is locked and has a passcode.
    func run() async -> String {
        await backgroundTasks.run("Locked check") {
            // `try?`: only a cancellation ends the wait early, and nobody cancels this.
            try? await Task.sleep(for: wait)
            // No `await` from here on, so nothing else of the app runs in between.
            let isLocked = !protectedData.isAvailable
            let classes = measuredClasses()
            // A second connection, read-only, beside the one of the app.
            let counts = StoreRecordCounts.read(at: location.storeURL)
            return [
                isLocked ? "locked" : "not locked",
                counts.map { "\($0.drinks) drinks" } ?? "unreadable",
                isLocked ? saveAndDelete() : "nothing saved",
                classes,
            ].joined(separator: ", ")
        }
    }

    private func measuredClasses() -> String {
        let files = StoreFileSet(storeURL: location.storeURL)
        return StoreFileSet.suffixes.map { suffix in
            (suffix.isEmpty ? "main" : suffix) + " "
                + StoreStatus.protection(of: files.url(suffix: suffix), readClass: readClass)
        }.joined(separator: ", ")
    }

    private func saveAndDelete() -> String {
        // The rollback below would drop them.
        guard !context.hasChanges else { return "save not tried (other changes wait)" }
        let template = DrinkTemplate(
            name: Self.templateName, category: .custom, defaultVolumeMl: 100, abv: 0, icon: "🔒"
        )
        context.insert(template)
        if let failure = saveOrRollBack() { return "save failed (\(failure)), delete not tried" }
        context.delete(template)
        if let failure = saveOrRollBack() { return "save ok, delete failed (\(failure))" }
        return "save ok, delete ok"
    }

    /// The type of the error, or nil after a save.
    private func saveOrRollBack() -> String? {
        do {
            try save(context)
            return nil
        } catch {
            context.rollback()
            return String(describing: type(of: error))
        }
    }
}
#endif
