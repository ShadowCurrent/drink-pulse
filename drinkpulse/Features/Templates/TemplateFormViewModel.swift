import Foundation
import Observation
import SwiftData

/// The template form: its values and what Save and Delete do. After a success nothing runs a second
/// time, so a double tap on Save creates one template. After a failure the form stays as it is.
@Observable @MainActor
final class TemplateFormViewModel {
    var values: TemplateFormValues
    /// Shows the alert. `TemplateActions` has logged the failure.
    var saveFailed = false
    /// Saved or deleted; the form can close.
    private(set) var isFinished = false

    @ObservationIgnored private let origin: TemplateFormStart.Origin
    @ObservationIgnored private let opened: TemplateFormValues

    init(start: TemplateFormStart) {
        origin = start.origin
        // The form sets the currency of the profile as soon as it is on screen.
        opened = TemplateFormValues(start, profileCurrency: CurrencyCatalog.defaultCode)
        values = opened
    }

    var isNew: Bool { savedID == nil }

    var hasChanges: Bool { !isFinished && !values.isUnchanged(from: opened) }

    func save(in context: ModelContext, save: TemplateActions.Save = { try $0.save() }) {
        guard values.canSave else { return }
        finish {
            if let savedID {
                try TemplateActions.update(savedID, with: values.content, in: context, save: save)
            } else {
                try TemplateActions.create(values.content, in: context, save: save)
            }
        }
    }

    func delete(in context: ModelContext, save: TemplateActions.Save = { try $0.save() }) {
        guard let savedID else { return }
        finish { try TemplateActions.delete(savedID, in: context, save: save) }
    }

    private var savedID: UUID? {
        if case .template(let uuid) = origin { uuid } else { nil }
    }

    private func finish(_ action: () throws -> Void) {
        guard !isFinished else { return }
        do {
            try action()
            isFinished = true
        } catch {
            saveFailed = true
        }
    }
}
