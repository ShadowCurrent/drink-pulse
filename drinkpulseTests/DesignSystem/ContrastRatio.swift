import SwiftUI
import Testing
import UIKit

/// Test helpers for colour tokens: resolve a `Color` in a given appearance and measure
/// WCAG 2.x contrast between two resolved colours.

func resolved(_ color: Color, _ scheme: ColorScheme) -> Color.Resolved {
    var environment = EnvironmentValues()
    environment.colorScheme = scheme
    return color.resolve(in: environment)
}

/// sRGB hex constant (0xRRGGBB) as a `Color`.
func hexColor(_ value: UInt32) -> Color {
    Color(red: Double((value >> 16) & 0xFF) / 255,
          green: Double((value >> 8) & 0xFF) / 255,
          blue: Double(value & 0xFF) / 255)
}

/// WCAG 2.x relative luminance, from the gamma-encoded sRGB components.
func relativeLuminance(_ color: Color.Resolved) -> Double {
    func channel(_ value: Float) -> Double {
        let c = Double(value)
        return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * channel(color.red) + 0.7152 * channel(color.green) + 0.0722 * channel(color.blue)
}

func contrastRatio(_ a: Color.Resolved, _ b: Color.Resolved) -> Double {
    let la = relativeLuminance(a)
    let lb = relativeLuminance(b)
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
}

/// True when every RGB component of `color` is within `tolerance` of `rgb`.
func matches(_ color: Color.Resolved, _ rgb: (Double, Double, Double), tolerance: Double = 0.005) -> Bool {
    abs(Double(color.red) - rgb.0) <= tolerance
        && abs(Double(color.green) - rgb.1) <= tolerance
        && abs(Double(color.blue) - rgb.2) <= tolerance
}

/// One appearance in which a colour is drawn: scheme, interface level (sheets are `.elevated`) and
/// Increase Contrast.
struct Look: CustomTestStringConvertible {
    let scheme: ColorScheme
    let level: UIUserInterfaceLevel
    let contrast: UIAccessibilityContrast

    init(_ scheme: ColorScheme, level: UIUserInterfaceLevel = .base, contrast: UIAccessibilityContrast = .normal) {
        self.scheme = scheme
        self.level = level
        self.contrast = contrast
    }

    static let all: [Look] = [ColorScheme.light, .dark].flatMap { scheme in
        [UIUserInterfaceLevel.base, .elevated].flatMap { level in
            [UIAccessibilityContrast.normal, .high].map { Look(scheme, level: level, contrast: $0) }
        }
    }

    var testDescription: String {
        "\(scheme)\(level == .elevated ? ", sheet" : "")\(contrast == .high ? ", increased contrast" : "")"
    }
}

/// `color` as UIKit draws it in `look`.
@MainActor func drawn(_ color: Color, _ look: Look) -> Color.Resolved {
    let traits = UITraitCollection {
        $0.userInterfaceStyle = look.scheme == .dark ? .dark : .light
        $0.accessibilityContrast = look.contrast
        $0.userInterfaceLevel = look.level
    }
    return resolved(Color(uiColor: UIColor(color).resolvedColor(with: traits)), look.scheme)
}

/// `color` as 8-bit sRGB in `look`.
@MainActor func rgb(_ color: Color, _ look: Look) -> [Int] {
    let color = drawn(color, look)
    return [color.red, color.green, color.blue].map { Int(($0 * 255).rounded()) }
}

@MainActor func rgb(_ color: Color, _ scheme: ColorScheme) -> [Int] { rgb(color, Look(scheme)) }
