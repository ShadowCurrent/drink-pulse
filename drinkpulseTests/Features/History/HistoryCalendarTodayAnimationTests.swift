import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

/// The Today button of the calendar must fade in and out. The calendar changes the shown month and
/// day without an animation, so the page itself has to animate the change of its toolbar.
@MainActor
@Suite struct HistoryCalendarTodayAnimationTests {
    @Observable final class Model {
        var day = Calendar.current.startOfDay(for: .now)
        var month = Date.now
    }

    /// Hosted in a UIKit navigation controller, as in the app (ADR-0015).
    private struct Page: View {
        @Bindable var model: Model
        let range: DateInterval

        var body: some View {
            HistoryCalendarList(
                selectedDay: $model.day, visibleMonth: $model.month, marks: [:],
                availableRange: range, dayEvents: [], dayTitle: "Today", unitContext: RowUnitContext(nil),
                calendar: .current
            )
        }
    }

    @Test(.enabled("Reduce Motion turns the fade off") {
        await MainActor.run { !UIAccessibility.isReduceMotionEnabled }
    })
    func test_todayButton_fadesInAndOut() async throws {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        )
        let earlier = try #require(Calendar.current.date(byAdding: .month, value: -1, to: .now))
        let start = try #require(Calendar.current.date(byAdding: .month, value: -3, to: .now))
        let model = Model()
        let window = UIWindow(windowScene: scene)
        let navigation = UINavigationController(rootViewController: UIHostingController(
            rootView: Page(model: model, range: DateInterval(start: start, end: .now))
        ))
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        try await Task.sleep(for: .seconds(1))
        let bar = navigation.navigationBar
        #expect(!showsToday(bar), "Today is hidden at today")

        model.month = earlier
        let fadesIn = try await fades(bar)
        #expect(showsToday(bar), "An earlier month shows Today")
        #expect(fadesIn, "Today should not appear in one frame")

        model.month = .now
        let fadesOut = try await fades(bar)
        #expect(!showsToday(bar), "Today hides again at today")
        #expect(fadesOut, "Today should not disappear in one frame")
    }

    private func showsToday(_ bar: UINavigationBar) -> Bool {
        bar.topItem?.leadingItemGroups.contains { !$0.barButtonItems.isEmpty } ?? false
    }

    /// Watches the bar for about a second: does any layer in it fade? SwiftUI sets the opacity on
    /// each frame instead of adding a `CAAnimation`, so a fade is a layer with several partial values.
    private func fades(_ bar: UINavigationBar) async throws -> Bool {
        var partialOpacities: [CALayer: Set<Float>] = [:]
        for _ in 0 ..< 60 {
            try await Task.sleep(for: .milliseconds(16))
            collectPartialOpacities(of: bar.layer, into: &partialOpacities)
        }
        return partialOpacities.values.contains { $0.count >= 2 }
    }

    private func collectPartialOpacities(of layer: CALayer, into result: inout [CALayer: Set<Float>]) {
        if (0.05 ... 0.95).contains(layer.opacity) {
            result[layer, default: []].insert(layer.opacity)
        }
        for sublayer in layer.sublayers ?? [] { collectPartialOpacities(of: sublayer, into: &result) }
    }
}
