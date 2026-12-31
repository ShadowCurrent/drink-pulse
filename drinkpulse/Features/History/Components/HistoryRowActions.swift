import SwiftUI
import SwiftData

/// "Save as Template" looks the same in the History rows and in Edit Drink.
enum SaveAsTemplateLook {
    static let symbol = "bookmark"
    /// A neutral slate under the white symbol, so that Log Again keeps the only accent of the row.
    static let swipeTint = Color(light: 0x5B6B82, dark: 0x64748B, lightHigh: 0x3F4C60, darkHigh: 0x4F5D73)
}

/// Row actions of a History event (plan 0045, D0045-4 / D0045-5; prototype round 6):
/// - leading swipe Log Again, then Template (plan 0057), no full swipe (an accidental full swipe
///   would log a drink);
/// - trailing swipe Delete, full swipe, no confirmation (Mail / Notes pattern);
/// - context menu Log Again, Save as Template, then Delete in its own section, confirmed (HIG
///   Context menus);
/// - the same three actions for VoiceOver.
private struct HistoryRowActionsModifier: ViewModifier {
    let event: ConsumptionEvent
    let context: ModelContext
    let healthService: HealthService?
    let reduceMotion: Bool
    let drinkLogged: DrinkLoggedAction

    @State private var isPresentingDeleteConfirmation = false
    /// A value, so the sheet does not need the drink any more.
    @State private var newTemplate: TemplateFormStart?

    func body(content: Content) -> some View {
        content
            .swipeActions(edge: .leading, allowsFullSwipe: false) {
                Button(String(localized: "action.duplicate"), systemImage: "repeat") {
                    logAgain()
                }
                .tint(Brand.accentFill)
                .accessibilityIdentifier("history.row.logAgain")
                Button(TemplateText.shortAction, systemImage: SaveAsTemplateLook.symbol) {
                    saveAsTemplate()
                }
                .tint(SaveAsTemplateLook.swipeTint)
                .accessibilityIdentifier("history.row.template")
            }
            .swipeActions(edge: .trailing) {
                Button(String(localized: "action.delete"), systemImage: "trash", role: .destructive) {
                    delete()
                }
                .accessibilityIdentifier("history.row.delete")
            }
            .contextMenu {
                Button(String(localized: "action.duplicate"), systemImage: "repeat") {
                    logAgain()
                }
                Button(TemplateText.saveAction, systemImage: SaveAsTemplateLook.symbol) {
                    saveAsTemplate()
                }
                Section {
                    Button(String(localized: "action.delete"), systemImage: "trash", role: .destructive) {
                        isPresentingDeleteConfirmation = true
                    }
                }
            }
            // Kept until a VoiceOver check shows the swipe actions as custom actions (docs are
            // silent; the simulator rotor is not reachable, CHK-00). Device check in plan 0045.
            .accessibilityActions {
                Button(String(localized: "action.duplicate")) {
                    logAgain()
                }
                Button(TemplateText.saveAction) {
                    saveAsTemplate()
                }
                Button(String(localized: "action.delete")) {
                    isPresentingDeleteConfirmation = true
                }
            }
            .confirmationDialog(
                String(localized: "history.row.deleteConfirm.title"),
                isPresented: $isPresentingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button(String(localized: "action.delete"), role: .destructive) {
                    delete()
                }
                .accessibilityIdentifier("confirmContextDeleteButton")

                Button(String(localized: "action.cancel"), role: .cancel) {}
            } message: {
                Text(String(localized: "history.row.deleteConfirm.message"))
            }
            .sheet(item: $newTemplate) { TemplateFormSheet(start: $0) }
    }

    private func logAgain() {
        EventActions.logAgain(
            event, in: context, healthService: healthService,
            reduceMotion: reduceMotion, drinkLogged: drinkLogged
        )
    }

    /// Fetches the profile on the tap: a query in every row would be costly, and only a damaged drink
    /// needs its settings.
    private func saveAsTemplate() {
        guard !event.isDetached else { return }
        let profile = PersistenceFetch.all(UserProfile.self, in: context).first
        newTemplate = .drink(
            category: event.category, icon: event.icon, volumeMl: event.volumeMl, abv: event.abv,
            name: event.customName, unitSystem: profile?.unitSystem ?? .metric,
            abvStepPermille: profile?.abvStepPermille ?? 5
        )
    }

    private func delete() {
        EventActions.delete(event, in: context, healthService: healthService, reduceMotion: reduceMotion)
    }
}

extension View {
    func historyRowActions(
        for event: ConsumptionEvent,
        in context: ModelContext,
        healthService: HealthService?,
        reduceMotion: Bool,
        drinkLogged: DrinkLoggedAction
    ) -> some View {
        modifier(
            HistoryRowActionsModifier(
                event: event,
                context: context,
                healthService: healthService,
                reduceMotion: reduceMotion,
                drinkLogged: drinkLogged
            )
        )
    }
}
