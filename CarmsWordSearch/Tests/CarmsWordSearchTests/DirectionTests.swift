import XCTest
@testable import CarmsWordSearch

final class DirectionTests: XCTestCase {
    func testRightOffset() {
        XCTAssertEqual(Direction.right.offset, (dRow: 0, dCol: 1))
    }

    func testDownRightOffset() {
        XCTAssertEqual(Direction.downRight.offset, (dRow: 1, dCol: 1))
    }

    func testUpLeftOffset() {
        XCTAssertEqual(Direction.upLeft.offset, (dRow: -1, dCol: -1))
    }

    func testFourWayAllowsOnlyForwardOrthogonal() {
        let allowed = DirectionSet.fourWay.allowed
        XCTAssertEqual(Set(allowed), Set([Direction.right, .down]))
    }

    func testSixWayAllowsForwardOrthogonalAndForwardDiagonals() {
        let allowed = DirectionSet.sixWay.allowed
        XCTAssertEqual(Set(allowed), Set([Direction.right, .down, .downRight, .downLeft]))
    }

    func testEightWayAllowsEverything() {
        XCTAssertEqual(Set(DirectionSet.eightWay.allowed), Set(Direction.allCases))
    }
}

private func XCTAssertEqual(
    _ lhs: (dRow: Int, dCol: Int),
    _ rhs: (dRow: Int, dCol: Int),
    file: StaticString = #filePath, line: UInt = #line
) {
    XCTAssertEqual(lhs.dRow, rhs.dRow, file: file, line: line)
    XCTAssertEqual(lhs.dCol, rhs.dCol, file: file, line: line)
}
