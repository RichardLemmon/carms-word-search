import XCTest
@testable import CarmsWordSearch

final class GridGeneratorPlacementTests: XCTestCase {

    func emptyGrid(size: Int) -> [[Character]] {
        Array(repeating: Array(repeating: Character(" "), count: size), count: size)
    }

    func testCanPlaceInEmptyGridHorizontal() {
        let g = emptyGrid(size: 5)
        XCTAssertTrue(GridGenerator.canPlace("CAT", at: GridCell(row: 0, col: 0), direction: .right, in: g))
    }

    func testCannotPlaceOffEdgeRight() {
        let g = emptyGrid(size: 5)
        XCTAssertFalse(GridGenerator.canPlace("HORSE", at: GridCell(row: 0, col: 1), direction: .right, in: g))
    }

    func testCannotPlaceOffEdgeDiagonal() {
        let g = emptyGrid(size: 5)
        XCTAssertFalse(GridGenerator.canPlace("HORSE", at: GridCell(row: 2, col: 2), direction: .downRight, in: g))
    }

    func testCannotPlaceNegative() {
        let g = emptyGrid(size: 5)
        XCTAssertFalse(GridGenerator.canPlace("CAT", at: GridCell(row: 0, col: 0), direction: .upLeft, in: g))
    }

    func testCrossingSameLetterIsAllowed() {
        var g = emptyGrid(size: 5)
        // Place "CAT" horizontally at row 0
        g[0][0] = "C"; g[0][1] = "A"; g[0][2] = "T"
        // "BAT" vertically starting at (0,1) would conflict at (0,1) 'A' vs 'B'
        XCTAssertFalse(GridGenerator.canPlace("BAT", at: GridCell(row: 0, col: 1), direction: .down, in: g))
        // "NAP" vertically starting at (0,1) down — fails ('A' vs 'N')
        XCTAssertFalse(GridGenerator.canPlace("NAP", at: GridCell(row: 0, col: 1), direction: .down, in: g))
        // "AT" going down from (0,1) — 'A' matches 'A', 'T' empty below; should be allowed
        XCTAssertTrue(GridGenerator.canPlace("AT", at: GridCell(row: 0, col: 1), direction: .down, in: g))
    }

    func testConflictingLetterIsRejected() {
        var g = emptyGrid(size: 5)
        g[0][0] = "C"
        XCTAssertFalse(GridGenerator.canPlace("AT", at: GridCell(row: 0, col: 0), direction: .right, in: g))
    }

    func testEmptyWordIsRejected() {
        let g = emptyGrid(size: 5)
        XCTAssertFalse(GridGenerator.canPlace("", at: GridCell(row: 0, col: 0), direction: .right, in: g))
    }

    func testSingleCharWord() {
        let g = emptyGrid(size: 5)
        XCTAssertTrue(GridGenerator.canPlace("A", at: GridCell(row: 2, col: 2), direction: .right, in: g))
        XCTAssertTrue(GridGenerator.canPlace("A", at: GridCell(row: 0, col: 0), direction: .upLeft, in: g))
    }

    func testWordExactlyFillsGridDimension() {
        let g = emptyGrid(size: 5)
        XCTAssertTrue(GridGenerator.canPlace("HELLO", at: GridCell(row: 0, col: 0), direction: .right, in: g))
        XCTAssertTrue(GridGenerator.canPlace("HELLO", at: GridCell(row: 0, col: 0), direction: .down, in: g))
        XCTAssertTrue(GridGenerator.canPlace("HELLO", at: GridCell(row: 0, col: 0), direction: .downRight, in: g))
        // One cell past is a failure
        XCTAssertFalse(GridGenerator.canPlace("HELLOS", at: GridCell(row: 0, col: 0), direction: .right, in: g))
    }
}
