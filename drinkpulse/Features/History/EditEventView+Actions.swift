import SwiftUI
import SwiftData

extension EditEventView {
    static func volumeToPersist(selected: Double, original: Double) -> Double {
        selected != original ? selected : original
    }

    func save() {
        formValues.write(to: event, startingFrom: startValues, icon: serving.icon)
        event.touch()
        HealthWriteHooks.update(event, in: modelContext, using: healthService)
        navigation.pop()
    }

    /// Logs the stored drink again; unsaved edits on the form are discarded (D0047-9).
    func logAgain() {
        EventActions.logAgain(
            event, in: modelContext, healthService: healthService,
            reduceMotion: reduceMotion, drinkLogged: drinkLogged
        )
        navigation.pop()
    }

    func deleteEvent() {
        navigation.pop()
        EventActions.delete(event, in: modelContext, healthService: healthService, reduceMotion: reduceMotion)
    }
}
