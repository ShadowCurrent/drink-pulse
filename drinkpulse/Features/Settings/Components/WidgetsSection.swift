import SwiftUI

/// Whether the widgets on the Lock Screen show amounts. Off at first, because anybody who looks at the iPhone
/// can read them (ADR 0027). The shell sees the change and updates the widget (`WidgetSummaryRefresh`).
struct WidgetsSection: View {
    @AppStorage(AppStorageKeys.lockScreenAmounts) private var showsAmounts = false

    var body: some View {
        Section {
            Toggle(String(localized: "settings.lockScreenAmounts"), isOn: $showsAmounts)
        } header: {
            Text(String(localized: "settings.section.widgets"))
                .foregroundStyle(Color.dpSecondaryText)
        } footer: {
            Text(String(localized: showsAmounts ? "settings.lockScreenAmounts.footer.on"
                                                : "settings.lockScreenAmounts.footer.off"))
                .foregroundStyle(Color.dpSecondaryText)
        }
    }
}

#Preview {
    Form { WidgetsSection() }
}
