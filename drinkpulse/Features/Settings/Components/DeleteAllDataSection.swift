import SwiftUI
import SwiftData

/// Text-only destructive button in its own section (FINDINGS trade-off 6); the version
/// footer closes the screen (D0043-5). The delete logic lives in `DeleteAllData`, and the question
/// and its alerts in `DeleteAllDataFlow`.
struct DeleteAllDataSection: View {
    @Environment(\.deleteAllData) private var deleteAllData

    var body: some View {
        Section {
            Button(role: .destructive) {
                deleteAllData?()
            } label: {
                DestructiveLabel(title: String(localized: "settings.data.deleteAll"))
            }
            .disabled(deleteAllData?.isDeleting ?? true)
        } footer: {
            AppVersionFooter()
                .padding(.top, 16)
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
        .deletesAllData()
        .modelContainer(container)
}
