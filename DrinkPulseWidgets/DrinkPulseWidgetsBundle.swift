import SwiftUI
import WidgetKit

@main
struct DrinkPulseWidgetsBundle: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        DrinksByDayWidget()
    }
}
