import Foundation
import SwiftData
import OSLog

/// Every change of a template. The view passes its `modelContext` in (ADR-0004). Failures are logged by
/// type only, because names, notes and prices are user data.
@MainActor
enum TemplateActions {
    enum Failure: Error { case saveFailed }
    typealias Save = (ModelContext) throws -> Void

    private struct MissingTemplate: Error {}

    private static let logger = Logger(subsystem: "com.drinkpulse.app", category: "TemplateActions")

    // MARK: - Changes that are saved

    static func create(
        _ content: TemplateContent, in context: ModelContext, save: Save = { try $0.save() }
    ) throws(Failure) {
        try perform("create", in: context, save: save) {
            context.insert(DrinkTemplate(content.normalized))
        }
    }

    /// Drinks logged from the template stay as they are. A template that is gone is a failure, so that
    /// the form keeps what the user entered.
    static func update(
        _ uuid: UUID, with content: TemplateContent, in context: ModelContext, save: Save = { try $0.save() }
    ) throws(Failure) {
        try perform("update", in: context, save: save) {
            guard let template = try find(uuid, in: context) else { throw MissingTemplate() }
            template.apply(content.normalized)
        }
    }

    static func setHidden(
        _ isHidden: Bool, _ uuid: UUID, in context: ModelContext, save: Save = { try $0.save() }
    ) throws(Failure) {
        try perform("setHidden", in: context, save: save) {
            guard let template = try find(uuid, in: context) else { throw MissingTemplate() }
            template.setHidden(isHidden)
        }
    }

    /// The drinks stay and lose only their link. A template that is already gone is no failure.
    static func delete(
        _ uuid: UUID, in context: ModelContext, save: Save = { try $0.save() }
    ) throws(Failure) {
        try perform("delete", in: context, save: save) {
            if let template = try find(uuid, in: context) { context.delete(template) }
        }
    }

    // MARK: - Add Drink

    /// Inserts the template, shows a hidden equal one again, or does nothing when an equal one is
    /// visible. Does not save and never rolls back: the new drink is pending in the same context, and a
    /// rollback would drop it.
    static func addOrShow(_ content: TemplateContent, in context: ModelContext) throws {
        let content = content.normalized
        do {
            let equal = try context.fetch(FetchDescriptor<DrinkTemplate>())
                .filter { TemplateValues($0).identity == content.identity }
            guard let first = equal.first else {
                context.insert(DrinkTemplate(content))
                return
            }
            if equal.allSatisfy(\.isArchived) { first.setHidden(false) }
        } catch {
            log("addOrShow", error)
            throw error
        }
    }

    /// Nil when the template is gone.
    static func template(_ uuid: UUID, in context: ModelContext) throws -> DrinkTemplate? {
        do {
            return try find(uuid, in: context)
        } catch {
            log("template", error)
            throw error
        }
    }

    // MARK: - Private

    private static func perform(
        _ action: StaticString, in context: ModelContext, save: Save, change: () throws -> Void
    ) throws(Failure) {
        do {
            // Saves earlier edits first, so that a rollback reverts only this change. When this fails,
            // they stay pending: no rollback here.
            if context.hasChanges { try save(context) }
        } catch {
            log(action, error)
            throw .saveFailed
        }
        do {
            try change()
            if context.hasChanges { try save(context) }
        } catch {
            context.rollback()
            log(action, error)
            throw .saveFailed
        }
    }

    private static func find(_ uuid: UUID, in context: ModelContext) throws -> DrinkTemplate? {
        try context.fetch(FetchDescriptor<DrinkTemplate>(predicate: #Predicate { $0.uuid == uuid })).first
    }

    private static func log(_ action: StaticString, _ error: any Error) {
        logger.error("Template \(action, privacy: .public) failed: \(String(describing: type(of: error)), privacy: .public)")
    }
}

@MainActor private extension DrinkTemplate {
    convenience init(_ content: TemplateContent) {
        self.init(
            name: content.name, category: content.category, defaultVolumeMl: content.volumeMl, abv: content.abv,
            icon: content.icon, price: content.price, priceCurrency: content.priceCurrency, notes: content.notes,
            isArchived: content.isHidden
        )
    }

    func apply(_ content: TemplateContent) {
        guard TemplateContent(TemplateValues(self)) != content else { return }
        name = content.name
        category = content.category
        defaultVolumeMl = content.volumeMl
        abv = content.abv
        icon = content.icon
        price = content.price
        priceCurrency = content.priceCurrency
        notes = content.notes
        isArchived = content.isHidden
        touch()
    }

    func setHidden(_ isHidden: Bool) {
        guard isArchived != isHidden else { return }
        isArchived = isHidden
        touch()
    }
}
