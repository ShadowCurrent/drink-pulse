import CoreGraphics
import Testing
import UIKit
@testable import drinkpulse

/// Pins the flattened-template-bitmap technique behind the outline/filled tab icons
/// (ADR-0014): the tab bar only swaps in a fill variant for SF Symbol images.
@MainActor
@Suite struct TabSymbolImageTests {

    private static let shellSymbols = ["house", "chart.bar", "clock", "gearshape"]

    private func traits(
        _ category: UIContentSizeCategory = .large, scale: CGFloat = 2
    ) -> UITraitCollection {
        UITraitCollection { mutable in
            mutable.preferredContentSizeCategory = category
            mutable.displayScale = scale
        }
    }

    // MARK: fill name

    @Test func test_fillName_appendsFillSuffix() {
        #expect(TabSymbolImage.fillName("house") == "house.fill")
    }

    @Test func test_fillName_keepsNameThatAlreadyEndsInFill() {
        #expect(TabSymbolImage.fillName("house.fill") == "house.fill")
    }

    @Test func test_shellSymbols_andTheirFillVariants_resolveToSymbols() {
        for name in Self.shellSymbols {
            #expect(UIImage(systemName: name) != nil, "missing \(name)")
            #expect(UIImage(systemName: TabSymbolImage.fillName(name)) != nil, "missing \(name).fill")
        }
    }

    // MARK: render

    @Test func test_image_isTemplateAndNotSymbolImage() throws {
        let image = try #require(TabSymbolImage.image(symbol: "house", traits: traits()))
        #expect(image.renderingMode == .alwaysTemplate)
        #expect(image.isSymbolImage == false)
    }

    @Test func test_image_returnsNil_forUnknownSymbol() {
        #expect(TabSymbolImage.image(symbol: "not.a.real.symbol.name", traits: traits()) == nil)
    }

    @Test(arguments: [CGFloat(2), CGFloat(3)])
    func test_image_scaleFollowsDisplayScale(scale: CGFloat) throws {
        let image = try #require(TabSymbolImage.image(symbol: "house", traits: traits(scale: scale)))
        #expect(image.scale == scale)
    }

    @Test(arguments: [CGFloat(0), CGFloat(-1)])
    func test_image_scaleIsAlwaysPositive_whenDisplayScaleIsUnspecified(scale: CGFloat) throws {
        let unspecified = UITraitCollection(preferredContentSizeCategory: .large)
        let image = try #require(TabSymbolImage.image(symbol: "house", traits: unspecified))
        #expect(image.scale > 0)
        #expect(TabSymbolImage.resolvedScale(for: UITraitCollection(displayScale: scale)) > 0)
    }

    // MARK: point size

    @Test func test_pointSize_isTheBaseSize_atLarge() {
        #expect(TabSymbolImage.pointSize(for: traits(.large)) == 21)
    }

    @Test func test_pointSize_neverDecreases_asTextGrows_andNeverExceedsTheCap() {
        let ordered: [UIContentSizeCategory] = [
            .extraSmall, .small, .medium, .large, .extraLarge, .extraExtraLarge,
            .extraExtraExtraLarge, .accessibilityMedium, .accessibilityLarge,
            .accessibilityExtraLarge, .accessibilityExtraExtraLarge,
            .accessibilityExtraExtraExtraLarge,
        ]
        let sizes = ordered.map { TabSymbolImage.pointSize(for: traits($0)) }
        #expect(sizes == sizes.sorted())
        #expect(sizes.allSatisfy { $0 <= 26 })
        #expect(sizes.last == 26)
    }

    // MARK: fill variant

    @Test(arguments: ["house", "chart.bar", "clock", "gearshape"])
    func test_fillRender_hasMoreOpaqueCoverage_thanOutline(symbol: String) throws {
        let outline = try #require(TabSymbolImage.image(symbol: symbol, traits: traits()))
        let fill = try #require(TabSymbolImage.selectedImage(symbol: symbol, traits: traits()))
        #expect(Self.alphaCoverage(of: fill) > Self.alphaCoverage(of: outline))
    }

    @Test func test_selectedImage_fallsBackToOutline_whenNoFillVariantExists() throws {
        let name = "arrow.clockwise"
        try #require(UIImage(systemName: name) != nil)
        try #require(
            UIImage(systemName: TabSymbolImage.fillName(name)) == nil,
            "this SDK now has \(name).fill: pick another symbol without a fill variant"
        )
        let outline = try #require(TabSymbolImage.image(symbol: name, traits: traits()))
        let selected = try #require(TabSymbolImage.selectedImage(symbol: name, traits: traits()))
        #expect(Self.alphaCoverage(of: selected) == Self.alphaCoverage(of: outline))
    }

    // MARK: helper

    /// Sum of the alpha bytes of the image, drawn into an 8-bit alpha-only context.
    static func alphaCoverage(of image: UIImage) -> Int {
        guard let cgImage = image.cgImage else { return 0 }
        let width = cgImage.width, height = cgImage.height
        var bytes = [UInt8](repeating: 0, count: width * height)
        let drew = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue
            ) else { return false }
            context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return drew ? bytes.reduce(0) { $0 + Int($1) } : 0
    }
}
