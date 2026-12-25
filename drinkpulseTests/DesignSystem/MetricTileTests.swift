import SwiftUI
import Testing
import UIKit
@testable import drinkpulse

/// The value of a tile starts below its title row, so tiles of the same content have their values at
/// the same height only when the icon does not change the height of that row.
@MainActor
struct MetricTileTests {

    @Test(arguments: [DynamicTypeSize.large, .xxxLarge, .accessibility5])
    func height_doesNotDependOnTheIcon(size: DynamicTypeSize) {
        let flame = height(systemImage: "flame.fill", size: size)
        #expect(flame > 0)
        for icon in ["wineglass.fill", "trophy.fill", "moon.fill"] {
            #expect(abs(height(systemImage: icon, size: size) - flame) < 0.1, "\(icon)")
        }
    }

    private func height(systemImage: String, size: DynamicTypeSize) -> CGFloat {
        let tile = MetricTile(title: "Drinks", systemImage: systemImage, tint: .pink, value: "0")
            .fixedSize(horizontal: false, vertical: true)
            .dynamicTypeSize(size)
        return UIHostingController(rootView: tile)
            .sizeThatFits(in: CGSize(width: 180, height: CGFloat.greatestFiniteMagnitude)).height
    }
}
