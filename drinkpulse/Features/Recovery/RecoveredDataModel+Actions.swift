import Accessibility
import Foundation
import OSLog
import SwiftData

/// What a screen of a copy asks for. Every operation starts through `begin`, which refuses a
/// second one, and ends through `end`.
extension RecoveredDataModel {

    // MARK: - Screen

    /// `isNew` is true the first time a pushed screen appears: it then starts with the preview,
    /// unless an operation ended while no screen of the copy was visible. False when the copy is
    /// gone; the screen has to close then.
    @discardableResult
    func screenAppeared(_ id: String, isNew: Bool, in context: ModelContext) -> Bool {
        guard let copy = state(id), !copy.isDeleted else { return false }
        visibleScreens.insert(id)
        update(id) {
            // An exporter closes with its screen and then reports nothing.
            if isNew, $0.activity == .exporting { $0.activity = nil }
            if isNew, !$0.hasUnseenEnd, $0.health != .writing {
                $0.result = nil
                $0.status = nil
                $0.health = .hidden
            }
            $0.hasUnseenEnd = false
        }
        refreshPreview(id, in: context)
        return true
    }

    /// Also called when another tab covers the screen. So the question about Apple Health stays: it
    /// goes away with the summary, when a new screen of the copy appears. Leaving writes nothing (D-14).
    func screenDisappeared(_ id: String) {
        visibleScreens.remove(id)
        if state(id)?.isDeleted == true { forget(id) }
    }

    /// Compares the copy with the data that is in the app now. Without that data there is no
    /// honest number, so a failed fetch leaves no preview.
    func refreshPreview(
        _ id: String, in context: ModelContext,
        fetch: (ModelContext) throws -> CurrentData = CurrentData.fetch(from:)
    ) {
        guard let copy = state(id), let records = copy.records, copy.result == nil else { return }
        do {
            let preview = RecoveredPreview(
                records: records, current: try fetch(context),
                handledAt: copy.entry.handledAt, deletedAfter: copy.entry.deletedAfter
            )
            update(id) { $0.preview = preview }
        } catch {
            Self.logger.error("Recovered preview failed: \(String(describing: type(of: error)), privacy: .public)")
            update(id) {
                $0.preview = nil
                $0.status = RecoveredStatus(kind: .failure, text: RecoveredDataText.restoreFailed)
            }
        }
    }

    // MARK: - Restore

    /// Adds what is missing in the app. The model owns the task, so leaving the screen does not
    /// stop it. Nil when nothing was started.
    @discardableResult
    func restore(
        _ id: String, in context: ModelContext, health: HealthService? = nil,
        isHealthEnabled: Bool = HealthWriteHooks.isEnabled, reduceMotion: Bool = false,
        save: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) -> Task<Void, Never>? {
        guard let records = state(id)?.records, begin(.restoring, for: id) else { return nil }
        beginWork()
        return Task {
            defer { endWork() }
            // The merge keeps the main actor busy until it is done, so the button gets the time to
            // show that it runs. Only a cancellation can throw, and nothing cancels this task.
            try? await Task.sleep(for: .milliseconds(50))
            do {
                let result = try RestoreMerge.apply(records, in: context, save: save)
                // Only now: the copy counts as handled when its drinks are saved (D-06).
                writeHandledDate(id)
                withMotion(reduceMotion: reduceMotion) {
                    end(id) {
                        $0.result = result
                        $0.preview = nil
                        $0.health = healthOffer(for: result, from: records, using: health, isEnabled: isHealthEnabled)
                    }
                }
                var spoken = AttributedString(RecoveredDataText().restoreAnnouncement(result))
                spoken.accessibilitySpeechAnnouncementPriority = .high
                announce(spoken)
            } catch {
                withMotion(reduceMotion: reduceMotion) {
                    end(id, failure: RecoveredDataText.restoreFailed)
                    refreshPreview(id, in: context)
                }
            }
        }
    }

    // MARK: - Shared steps

    /// Refuses when the copy is gone, another operation runs or all data is being deleted. A new
    /// operation removes the status of the last one.
    func begin(_ activity: RecoveredCopyState.Activity, for id: String) -> Bool {
        guard !isSuspended, let copy = state(id), !copy.isDeleted, copy.activity == nil else { return false }
        update(id) {
            $0.activity = activity
            $0.status = nil
        }
        return true
    }

    func end(_ id: String, _ change: (inout RecoveredCopyState) -> Void = { _ in }) {
        let isSeen = visibleScreens.contains(id)
        update(id) {
            $0.activity = nil
            $0.hasUnseenEnd = !isSeen
            change(&$0)
        }
    }

    func end(_ id: String, failure text: String) { end(id, status: RecoveredStatus(kind: .failure, text: text)) }

    func end(_ id: String, status: RecoveredStatus) {
        end(id) { $0.status = status }
        announce(AttributedString(status.text))
    }

    /// Starts the 30 days until the copy is deleted, again at every call. False when the date
    /// could not be written: the copy then stays unhandled, or keeps its older date.
    @discardableResult
    func writeHandledDate(_ id: String) -> Bool {
        let date = now()
        do {
            try catalog?.markHandled(id, at: date)
        } catch {
            Self.logger.error("Recovered copy not marked as handled: \(String(describing: type(of: error)), privacy: .public)")
            return false
        }
        update(id) {
            let entry = RecoveredCopyEntry(id: $0.entry.id, setAsideAt: $0.entry.setAsideAt, handledAt: date)
            $0.entry = entry
            $0.preview?.handledAt = entry.handledAt
            $0.preview?.deletedAfter = entry.deletedAfter
        }
        return true
    }
}
