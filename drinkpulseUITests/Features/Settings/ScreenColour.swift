import XCTest

/// One sRGB pixel read from a screenshot at a point given in screen points.
struct ScreenColour: CustomStringConvertible {
    private let channels: [UInt8]

    init(red: UInt8, green: UInt8, blue: UInt8) {
        channels = [red, green, blue]
    }

    @MainActor
    init(in screenshot: XCUIScreenshot, at point: CGPoint, width: CGFloat) throws {
        let cgImage = screenshot.image.cgImage
        let image = try XCTUnwrap(cgImage)
        let scale = CGFloat(image.width) / width
        let pixel = try XCTUnwrap(image.cropping(to: CGRect(
            x: (point.x * scale).rounded(), y: (point.y * scale).rounded(), width: 1, height: 1
        )))
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        var bytes = [UInt8](repeating: 0, count: 4)
        try bytes.withUnsafeMutableBytes { raw in
            let context = try XCTUnwrap(CGContext(
                data: raw.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ))
            context.draw(pixel, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        }
        channels = Array(bytes.prefix(3))
    }

    /// The largest difference in any channel (0-255).
    func distance(to other: ScreenColour) -> Int {
        zip(channels, other.channels).map { abs(Int($0) - Int($1)) }.max() ?? 0
    }

    var description: String { "\(channels)" }
}
