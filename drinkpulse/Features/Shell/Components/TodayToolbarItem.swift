import SwiftUI

/// The "Today" button that returns Insights and the History calendar to the current date.
/// A horizontal bar shows the word. iPhone Duo's vertical bar takes no text-only items (they would
/// cover the large title), so there it shows a calendar with today's day number.
struct TodayToolbarItem: ToolbarContent {
    let title: String
    let identifier: String
    let action: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Group {
                if #available(iOS 27.1, *) {
                    TodayBarButton(title: title, action: action)
                } else {
                    Button(title, action: action)
                }
            }
            .accessibilityIdentifier(identifier)
        }
    }

    /// The SF Symbol of a calendar page with the day number of `date` (`1.calendar` to `31.calendar`).
    static func symbol(for date: Date, calendar: Calendar = .current) -> String {
        "\(calendar.component(.day, from: date)).calendar"
    }
}

/// `toolbarVerticalEdge` is `nil` wherever the system never places a vertical bar.
@available(iOS 27.1, *)
private struct TodayBarButton: View {
    @Environment(\.toolbarVerticalEdge) private var verticalEdge

    let title: String
    let action: () -> Void

    var body: some View {
        if verticalEdge == nil {
            Button(title, action: action)
        } else {
            Button(title, systemImage: TodayToolbarItem.symbol(for: .now), action: action)
        }
    }
}

#Preview {
    NavigationStack {
        Color.clear
            .navigationTitle("Preview")
            .toolbar { TodayToolbarItem(title: "Today", identifier: "preview.today") {} }
    }
}
