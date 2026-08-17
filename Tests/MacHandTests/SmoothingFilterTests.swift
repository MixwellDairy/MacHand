import XCTest
import CoreGraphics
@testable import MacHand

final class SmoothingFilterTests: XCTestCase {

    func testPointSmoothingFilter() {
        var filter = SmoothingFilter(smoothingFactor: 0.5)

        let p1 = CGPoint(x: 100, y: 100)
        let first = filter.filter(point: p1)
        XCTAssertEqual(first, p1, "First point should return verbatim")

        let p2 = CGPoint(x: 200, y: 200)
        let second = filter.filter(point: p2)

        // 0.5 * 200 + 0.5 * 100 = 150
        XCTAssertEqual(second.x, 150.0, accuracy: 0.001)
        XCTAssertEqual(second.y, 150.0, accuracy: 0.001)
    }

    func testValueSmoothingFilter() {
        var filter = ValueSmoothingFilter(smoothingFactor: 0.4)

        let v1 = filter.filter(value: 10.0)
        XCTAssertEqual(v1, 10.0)

        let v2 = filter.filter(value: 20.0)
        // 0.4 * 20 + 0.6 * 10 = 14.0
        XCTAssertEqual(v2, 14.0, accuracy: 0.001)
    }

    func testFilterReset() {
        var filter = SmoothingFilter(smoothingFactor: 0.5)
        filter.filter(point: CGPoint(x: 100, y: 100))
        XCTAssertNotNil(filter.currentPoint)

        filter.reset()
        XCTAssertNil(filter.currentPoint)
    }
}
