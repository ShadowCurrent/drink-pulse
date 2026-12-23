import SwiftUI
import SwiftData

/// Text-only destructive button in its own section (FINDINGS trade-off 6); the version
/// footer closes the screen (D0043-5). The delete logic lives in `DeleteAllData`.
struct DeleteAllDataSection: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.healthService) private var healthService
    @Environment(\.recoveredData) private var recoveredData

    @State private var showConfirm = false
    @State private var isDeleting = false
    @State private var notice: Notice?

    private enum Notice {
        case storeFailure
        case healthWarning
    }

    var body: some View {
        Section {
            Button(role: .destructive) {
                showConfirm = true
            } label: {
                DestructiveLabel(title: String(localized: "settings.data.deleteAll"))
            }
            .disabled(isDeleting)
            .alert(
                String(localized: "settings.data.deleteAll.title"),
                isPresented: $showConfirm
            ) {
                Button(String(localized: "action.deleteAll"), role: .destructive) { confirmDelete() }
                Button(String(localized: "action.cancel"), role: .cancel) { }
            } message: {
                Text(String(localized: "settings.data.deleteAll.message"))
            }
            .alert(
                String(localized: "settings.data.deleteAll.error.title"),
                isPresented: Binding(
                    get: { notice == .storeFailure },
                    set: { if !$0 { notice = nil } }
                )
            ) {
                Button(String(localized: "action.ok"), role: .cancel) { notice = nil }
            } message: {
                Text(String(localized: "settings.data.deleteAll.error.message"))
            }
            .alert(
                String(localized: "settings.data.deleteAll.healthWarning.title"),
                isPresented: Binding(
                    get: { notice == .healthWarning },
                    set: { if !$0 { notice = nil } }
                )
            ) {
                Button(String(localized: "action.ok"), role: .cancel) { notice = nil }
            } message: {
                Text(String(localized: "settings.data.deleteAll.healthWarning.message"))
            }
        } footer: {
            AppVersionFooter()
                .padding(.top, 16)
        }
    }

    private func confirmDelete() {
        guard !isDeleting else { return }
        isDeleting = true
        Task {
            let outcome = await DeleteAllData.run(
                in: modelContext,
                healthService: healthService,
                // A temporary folder in UI tests, otherwise nil: the folder of the app.
                recoveryRoot: UITestSeed.recoveryRoot ?? StoreBootstrap.defaultRecoveryRoot(),
                backupRoot: nil,
                tempRoot: .temporaryDirectory,
                suspendRecovery: {},
                didSave: {},
                save: { context in
                    // Debug-only UI-test hook (`-dp_uitest_deleteall_failure store`); nil in production.
                    if UITestSeed.deleteAllFailure == .store { throw UITestForcedDeleteAllFailure() }
                    try context.save()
                }
            )
            switch outcome {
            case .storeFailed:
                notice = .storeFailure
            case .deleted(let healthRemovalIncomplete, _):
                notice = healthRemovalIncomplete ? .healthWarning : nil
            }
            isDeleting = false
            // The recovered copies were deleted, too: their rows go away.
            await recoveredData?.reload()
        }
    }
}

#Preview {
    let config = ModelConfiguration(isStoredInMemoryOnly: true)
    let container = try! ModelContainer(
        for: DrinkTemplate.self, ConsumptionEvent.self, UserProfile.self,
        configurations: config
    )
    container.mainContext.insert(UserProfile.preview)
    return Form { DeleteAllDataSection() }
        .modelContainer(container)
}
