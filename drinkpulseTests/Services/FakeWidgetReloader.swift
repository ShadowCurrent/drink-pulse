@testable import drinkpulse

@MainActor
final class FakeWidgetReloader: WidgetReloading {
    private(set) var reloads = 0

    var onReload: () -> Void = {}

    func reload() {
        reloads += 1
        onReload()
    }
}
