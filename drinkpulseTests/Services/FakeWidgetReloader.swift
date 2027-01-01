@testable import drinkpulse

@MainActor
final class FakeWidgetReloader: WidgetReloading {
    private(set) var reloads = 0

    func reload() { reloads += 1 }
}
