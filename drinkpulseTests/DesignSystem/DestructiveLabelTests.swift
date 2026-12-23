import CoreGraphics
import SwiftUI
import Testing
@testable import drinkpulse

/// The red of the system is below 4.5:1 on a row, so buttons that delete data use the red of the app.
@MainActor
@Suite struct DestructiveLabelTests {

    /// Full blocks, so that the ink covers whole pixels.
    private func ink(isEnabled: Bool, _ scheme: ColorScheme) throws -> [UInt8] {
        let label = DestructiveLabel(title: "\u{2588}\u{2588}")
            .disabled(!isEnabled)
            .environment(\.colorScheme, scheme)
        let image = try #require(ImageRenderer(content: label).cgImage)
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(
            data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        let centre = CGRect(x: image.width / 2, y: image.height / 2, width: 1, height: 1)
        context.draw(try #require(image.cropping(to: centre)), in: CGRect(x: 0, y: 0, width: 1, height: 1))
        let data = try #require(context.data).assumingMemoryBound(to: UInt8.self)
        return [data[0], data[1], data[2]]
    }

    @Test(arguments: zip([ColorScheme.light, .dark], [[179, 38, 30], [255, 105, 97]] as [[UInt8]]))
    func enabled_usesTheRedOfTheApp(scheme: ColorScheme, red: [UInt8]) throws {
        let ink = try ink(isEnabled: true, scheme)
        #expect(zip(ink, red).allSatisfy { abs(Int($0) - Int($1)) <= 2 }, "\(ink)")
    }

    @Test(arguments: [ColorScheme.light, .dark])
    func disabled_isNotRed(scheme: ColorScheme) throws {
        let ink = try ink(isEnabled: false, scheme)
        #expect(ink[0] == ink[1] && ink[1] == ink[2], "\(ink)")
    }

    @Test(arguments: [ColorScheme.light, .dark])
    func red_meetsSmallTextContrast_onARow(scheme: ColorScheme) {
        let row = resolved(Brand.surface(scheme: scheme, contrast: .standard), scheme)
        let ratio = contrastRatio(resolved(Color.dpDeniedText, scheme), row)
        #expect(ratio >= 4.5, "\(ratio)")
    }
}
