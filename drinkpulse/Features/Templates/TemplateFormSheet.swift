import SwiftUI
import SwiftData

/// The form for a new or a saved template. Present it with `.sheet(item:)`.
struct TemplateFormSheet: View {
    private enum Page: Hashable { case type, icon }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var profiles: [UserProfile]

    @State private var vm: TemplateFormViewModel
    @State private var page: Page?
    @State private var asksToDiscard = false
    @State private var asksToDelete = false
    @FocusState private var isTyping: Bool

    init(start: TemplateFormStart) {
        _vm = State(initialValue: TemplateFormViewModel(start: start))
    }

    private var unitSystem: UnitSystem { profiles.first.ifNotRemoved?.unitSystem ?? .metric }
    private var abvStepPermille: Int { profiles.first.ifNotRemoved?.abvStepPermille ?? 5 }
    private var profileCurrency: String { profiles.first.ifNotRemoved?.currency ?? CurrencyCatalog.defaultCode }

    var body: some View {
        NavigationStack {
            form
                .navigationTitle(vm.isNew ? TemplateText.new : TemplateText.edit)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { cancelButton }
                    ToolbarItem(placement: .confirmationAction) { saveButton }
                }
                .navigationDestination(item: $page) { destination($0) }
                // On the content inside the stack, as in `AddDrinkView`.
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        // A swipe cannot ask, so with changes it does nothing, as in Add Drink. On the stack, so that it
        // holds on the pushed pages too.
        .interactiveDismissDisabled(vm.hasChanges)
        .countsAsOpenForm()
        .onChange(of: profileCurrency, initial: true) { _, currency in vm.values.profileCurrency = currency }
        .onChange(of: vm.isFinished) { _, isFinished in if isFinished { dismiss() } }
        .alert(TemplateText.saveFailedTitle, isPresented: $vm.saveFailed) {
            Button(String(localized: "action.ok"), role: .cancel) {}
        } message: {
            Text(TemplateText.saveFailedMessage)
        }
    }

    // MARK: - Bar

    private var cancelButton: some View {
        Button(role: .cancel) {
            // At AX5 the message does not fit above the keyboard.
            isTyping = false
            if vm.hasChanges { asksToDiscard = true } else { dismiss() }
        }
        .accessibilityIdentifier("templateForm.cancel")
        .confirmationDialog(UnsavedChangesText.editTitle, isPresented: $asksToDiscard, titleVisibility: .visible) {
            Button(UnsavedChangesText.discard, role: .destructive) { dismiss() }
        } message: {
            Text(UnsavedChangesText.templateMessage)
        }
    }

    private var saveButton: some View {
        Button(role: .confirm) { vm.save(in: modelContext) }
            .tint(Brand.accentFill)
            .disabled(!vm.values.canSave)
            .accessibilityIdentifier("templateForm.save")
    }

    // MARK: - Form

    private var form: some View {
        Form {
            Group {
                CustomNameSuggestionSection(
                    customName: $vm.values.name, title: TemplateText.name,
                    placeholder: TemplateText.namePlaceholder, fieldIdentifier: "templateForm.name")

                Section {
                    TemplateFormRow(title: String(localized: "editDrink.type"), value: vm.values.preset.name) {
                        page = .type
                    }
                    .accessibilityIdentifier("templateForm.type")
                    TemplateFormRow(
                        title: TemplateText.icon, value: TemplateIcons.name(of: vm.values.icon), icon: vm.values.icon
                    ) {
                        page = .icon
                    }
                    .accessibilityIdentifier("templateForm.icon")
                }

                DrinkServingSection(
                    volumeMl: $vm.values.volumeMl,
                    abv: $vm.values.abv,
                    count: nil,
                    lowAlcohol: $vm.values.lowAlcohol,
                    volumeOptions: vm.values.volumeOptions(in: unitSystem),
                    abvValues: vm.values.abvValues(stepPermille: abvStepPermille),
                    unitSystem: unitSystem,
                    defaultABV: vm.values.preset.defaultABV
                )
                // New wheels for another type, as in `EditEventView`: changed options crashed the old ones.
                .id(vm.values.category)

                PriceCurrencySection(
                    priceText: $vm.values.priceText, currencyCode: currency, fieldIdentifier: "templateForm.price")
                EditNotesSection(
                    notes: $vm.values.notes, placeholder: TemplateText.notesPlaceholder,
                    footer: TemplateText.optionalFooter, fieldIdentifier: "templateForm.notes")

                if !vm.isNew { savedTemplateSections }
            }
            .brandRowBackground()
            // On the rows, as in `EditEventView`.
            .focused($isTyping)
        }
        .brandListBackground()
        .scrollDismissesKeyboard(.interactively)
    }

    @ViewBuilder
    private var savedTemplateSections: some View {
        Section {
            Toggle(TemplateText.show, isOn: Binding(
                get: { !vm.values.isHidden }, set: { vm.values.isHidden = !$0 }))
                .accessibilityIdentifier("templateForm.show")
        }
        Section {
            Button(role: .destructive) {
                isTyping = false
                asksToDelete = true
            } label: {
                DestructiveLabel(title: TemplateText.delete)
            }
            .accessibilityIdentifier("templateForm.delete")
            .confirmationDialog(TemplateText.deleteTitle, isPresented: $asksToDelete, titleVisibility: .visible) {
                Button(TemplateText.delete, role: .destructive) { vm.delete(in: modelContext) }
                    .accessibilityIdentifier("templateForm.delete.confirm")
            } message: {
                Text(TemplateText.deleteMessage)
            }
        }
    }

    /// From the profile directly, so that the first render already shows its currency.
    private var currency: Binding<String> {
        Binding(get: { vm.values.currency ?? profileCurrency }, set: { vm.values.currency = $0 })
    }

    @ViewBuilder
    private func destination(_ page: Page) -> some View {
        switch page {
        case .type:
            DrinkTypeSelectionView(current: vm.values.category) { tapped in
                if let tapped {
                    vm.values.changeType(to: tapped, unitSystem: unitSystem, abvStepPermille: abvStepPermille)
                }
                self.page = nil
            }
        case .icon:
            TemplateIconPicker(current: vm.values.icon) { icon in
                vm.values.pickIcon(icon)
                self.page = nil
            }
        }
    }
}
