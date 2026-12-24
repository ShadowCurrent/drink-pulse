import XCTest

/// How sharp the content in one part of a screenshot is: the largest brightness step (0-255)
/// between pixels two apart on a row. Unblurred text gives more than 140, text behind a scroll
/// edge effect about 20 or less (measured on iPhone 18 Pro, iOS 27.3).
enum ScreenSharpness {
    /// Between the two measured groups.
    static let threshold = 60

    /// `region` is in screen points, `width` is the screen width in points.
    @MainActor
    static func measure(in screenshot: XCUIScreenshot, region: CGRect, width: CGFloat) throws -> Int {
        let cgImage = screenshot.image.cgImage
        let image = try XCTUnwrap(cgImage)
        let scale = CGFloat(image.width) / width
        let pixels = region.applying(CGAffineTransform(scaleX: scale, y: scale)).integral
        let crop = try XCTUnwrap(image.cropping(to: pixels), "Region \(region) is outside of the screen")
        let columns = crop.width
        let rows = crop.height
        var bytes = [UInt8](repeating: 0, count: columns * rows)
        try bytes.withUnsafeMutableBytes { raw in
            let context = try XCTUnwrap(CGContext(
                data: raw.baseAddress, width: columns, height: rows, bitsPerComponent: 8, bytesPerRow: columns,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
            ))
            context.draw(crop, in: CGRect(x: 0, y: 0, width: columns, height: rows))
        }
        var largest = 0
        for row in 0 ..< rows {
            for column in 0 ..< max(columns - 2, 0) {
                let index = row * columns + column
                largest = max(largest, abs(Int(bytes[index + 2]) - Int(bytes[index])))
            }
        }
        return largest
    }
}
