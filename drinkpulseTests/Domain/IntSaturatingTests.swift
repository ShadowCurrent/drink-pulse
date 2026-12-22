import Testing
@testable import drinkpulse

struct IntSaturatingTests {
    @Test(arguments: [(0, 0), (140.99, 140), (-1.9, -1)])
    func ordinaryValue_dropsTheFraction(value: Double, expected: Int) {
        #expect(Int(saturating: value) == expected)
    }

    @Test(arguments: [.nan, .infinity, -.infinity] as [Double])
    func valueThatIsNotFinite_isZero(value: Double) {
        #expect(Int(saturating: value) == 0)
    }

    @Test(arguments: [(1e300, Int.max), (-1e300, .min), (0x1p63, .max), (-0x1p63, .min)])
    func valueOutsideTheRange_isTheNearestBound(value: Double, expected: Int) {
        #expect(Int(saturating: value) == expected)
    }
}
