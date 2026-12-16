import SwiftUI

/// Day picker under the reminder time: seven round letter buttons with a summary. At accessibility
/// text sizes the summary goes away and the buttons become one column with short day names, so
/// nothing is scaled down, truncated or wrapped (VoiceOver always reads the full name).
struct ReminderDaysRow: View {
    @Binding var days: ReminderWeekdays
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.calendar) private var calendar

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if typeSize.isAccessibilitySize {
                title
                VStack(spacing: 8) {
                    ForEach(weekdays, id: \.self) { day in
                        dayButton(day) { shortNameLabel(day) }
                    }
                }
            } else {
                LabeledContent {
                    Text(days.summary(calendar: calendar)).foregroundStyle(Color.dpSecondaryText)
                } label: {
                    title
                }
                HStack(spacing: 4) {
                    ForEach(weekdays, id: \.self) { day in
                        dayButton(day) {
                            Text(calendar.veryShortStandaloneWeekdaySymbols[day - 1])
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var title: some View {
        Text(String(localized: "settings.reminder.days"))
    }

    private var weekdays: [Int] {
        ReminderWeekdays.orderedWeekdays(calendar: calendar)
    }

    /// The checkmark keeps its space when hidden, so a tap never reflows the name.
    private func shortNameLabel(_ day: Int) -> some View {
        HStack {
            Text(calendar.shortStandaloneWeekdaySymbols[day - 1])
            Spacer(minLength: 8)
            Image(systemName: "checkmark")
                .imageScale(.small)
                .opacity(days.contains(weekday: day) ? 1 : 0)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
    }

    private func dayButton(_ day: Int, @ViewBuilder label: () -> some View) -> some View {
        let isOn = days.contains(weekday: day)
        return Button {
            days = days.toggling(weekday: day)
        } label: {
            label()
                .font(.body.weight(.semibold))
                .foregroundStyle(isOn ? AnyShapeStyle(.background) : AnyShapeStyle(.primary))
                .background(isOn ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary), in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(calendar.standaloneWeekdaySymbols[day - 1])
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

private struct ReminderDaysRowPreview: View {
    @State private var days = ReminderWeekdays(rawValue: 0b110_0000)

    var body: some View {
        Form { ReminderDaysRow(days: $days).brandRowBackground() }
            .brandListBackground()
    }
}

#Preview("Standard") {
    ReminderDaysRowPreview()
}

#Preview("Dark") {
    ReminderDaysRowPreview()
        .preferredColorScheme(.dark)
}

#Preview("Accessibility 5", traits: .fixedLayout(width: 402, height: 1200)) {
    ReminderDaysRowPreview()
        .dynamicTypeSize(.accessibility5)
}
