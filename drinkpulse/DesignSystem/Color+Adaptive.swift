import SwiftUI
import UIKit

extension Color {
    /// A colour with the variants that HIG Color asks for: Light, Dark, and both with Increase
    /// Contrast. `elevated` is the Dark value in sheets and popovers (HIG Dark Mode); asset
    /// catalogs cannot hold it, so UIKit resolves the colour from the traits of the view.
    /// The closure is `@Sendable`, because Swift Charts resolves colours off the main actor.
    nonisolated init(
        light: UInt32, dark: UInt32, elevated: UInt32? = nil, lightHigh: UInt32, darkHigh: UInt32
    ) {
        self.init(uiColor: UIColor { @Sendable traits in
            let isHigh = traits.accessibilityContrast == .high
            guard traits.userInterfaceStyle == .dark else { return UIColor(hex: isHigh ? lightHigh : light) }
            if isHigh { return UIColor(hex: darkHigh) }
            return UIColor(hex: traits.userInterfaceLevel == .elevated ? elevated ?? dark : dark)
        })
    }
}

extension UIColor {
    /// An opaque sRGB colour from 0xRRGGBB.
    nonisolated convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
