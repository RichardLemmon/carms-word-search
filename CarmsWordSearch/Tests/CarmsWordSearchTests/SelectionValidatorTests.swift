import XCTest
@testable import CarmsWordSearch

final class SelectionValidatorTests: XCTestCase {

    func testHorizontalLine() {
        let line = SelectionValidator.line(from: GridCell(row: 0, col: 0), to: GridCell(row: 0, col: 3))
        XCTAssertEqual(line, [GridCell(row: 0, col: 0), GridCell(row: 0, col: 1), GridCell(row: 0, col: 2), GridCell(row: 0, col: 3)])
    }

    func testDiagonalLine() {
        let line = SelectionValidator.line(from: GridCell(row: 1, col: 1), to: GridCell(row: 3, col: 3))
        XCTAssertEqual(line, [GridCell(row: 1, col: 1), GridCell(row: 2, col: 2), GridCell(row: 3, col: 3)])
    }

    func testSingleCellLine() {
        let line = SelectionValidator.line(from: GridCell(row: 2, col: 2), to: GridCell(row: 2, col: 2))
        XCTAssertEqual(line, [GridCell(row: 2, col: 2)])
    }

    func testNonStraightReturnsNil() {
        XCTAssertNil(SelectionValidator.line(from: GridCell(row: 0, col: 0), to: GridCell(row: 1, col: 2)))
    }

    func testBackwardsHorizontal() {
        let line = SelectionValidator.line(from: GridCell(row: 0, col: 3), to: GridCell(row: 0, col: 0))
        XCTAssertEqual(line, [GridCell(row: 0, col: 3), GridCell(row: 0, col: 2), GridCell(row: 0, col: 1), GridCell(row: 0, col: 0)])
    }

    func testMatchForward() {
        let grid: [[Character]] = [
            Array("CATXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
        ]
        let placements = [WordPlacement(word: "CAT", start: GridCell(row: 0, col: 0), direction: .right)]
        let hit = SelectionValidator.match(
            from: GridCell(row: 0, col: 0),
            to: GridCell(row: 0, col: 2),
            grid: grid,
            placements: placements,
            allowBackwards: true
        )
        XCTAssertEqual(hit?.word, "CAT")
    }

    func testMatchReverseWhenAllowed() {
        let grid: [[Character]] = [
            Array("CATXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
        ]
        let placements = [WordPlacement(word: "CAT", start: GridCell(row: 0, col: 0), direction: .right)]
        let hit = SelectionValidator.match(
            from: GridCell(row: 0, col: 2),
            to: GridCell(row: 0, col: 0),
            grid: grid,
            placements: placements,
            allowBackwards: true
        )
        XCTAssertEqual(hit?.word, "CAT")
    }

    func testReverseRejectedWhenBackwardsDisallowed() {
        let grid: [[Character]] = [
            Array("CATXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
        ]
        let placements = [WordPlacement(word: "CAT", start: GridCell(row: 0, col: 0), direction: .right)]
        let hit = SelectionValidator.match(
            from: GridCell(row: 0, col: 2),
            to: GridCell(row: 0, col: 0),
            grid: grid,
            placements: placements,
            allowBackwards: false
        )
        XCTAssertNil(hit)
    }

    func testNoMatchReturnsNil() {
        let grid: [[Character]] = [
            Array("CATXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
        ]
        let placements = [WordPlacement(word: "CAT", start: GridCell(row: 0, col: 0), direction: .right)]
        let hit = SelectionValidator.match(
            from: GridCell(row: 1, col: 0),
            to: GridCell(row: 1, col: 2),
            grid: grid,
            placements: placements,
            allowBackwards: true
        )
        XCTAssertNil(hit)
    }

    func testSnapPrefersNearestAllowedDirection() {
        let snapped = SelectionValidator.snappedEnd(from: GridCell(row: 5, col: 5),
                                                    toward: GridCell(row: 5, col: 10),
                                                    allowedDirections: DirectionSet.eightWay.allowed,
                                                    gridSize: 16)
        XCTAssertEqual(snapped, GridCell(row: 5, col: 10))
    }

    func testSnapOffAxisDragSnapsToNearest() {
        let snapped = SelectionValidator.snappedEnd(from: GridCell(row: 5, col: 5),
                                                    toward: GridCell(row: 6, col: 10),
                                                    allowedDirections: DirectionSet.eightWay.allowed,
                                                    gridSize: 16)
        XCTAssertEqual(snapped, GridCell(row: 5, col: 10))
    }

    func testSnapClampedToGrid() {
        let snapped = SelectionValidator.snappedEnd(from: GridCell(row: 0, col: 0),
                                                    toward: GridCell(row: -3, col: -3),
                                                    allowedDirections: DirectionSet.eightWay.allowed,
                                                    gridSize: 16)
        XCTAssertEqual(snapped, GridCell(row: 0, col: 0))
    }

    // Hardening: empty allowedDirections must not crash.
    func testSnapWithEmptyDirectionsReturnsStart() {
        let snapped = SelectionValidator.snappedEnd(from: GridCell(row: 3, col: 3),
                                                    toward: GridCell(row: 5, col: 5),
                                                    allowedDirections: [],
                                                    gridSize: 16)
        XCTAssertEqual(snapped, GridCell(row: 3, col: 3))
    }

    // Under a restricted direction set, a diagonal-looking drag snaps to the nearest orthogonal.
    func testSnapUnderFourWayDiagonalDragSnapsToOrthogonal() {
        let snapped = SelectionValidator.snappedEnd(from: GridCell(row: 4, col: 4),
                                                    toward: GridCell(row: 7, col: 7),
                                                    allowedDirections: DirectionSet.fourWay.allowed,
                                                    gridSize: 16)
        let validEnds = [GridCell(row: 4, col: 7), GridCell(row: 7, col: 4)]
        XCTAssertTrue(validEnds.contains(snapped), "got \(snapped)")
    }

    func testNegativeDiagonalLine() {
        let line = SelectionValidator.line(from: GridCell(row: 3, col: 3), to: GridCell(row: 0, col: 0))
        XCTAssertEqual(line, [
            GridCell(row: 3, col: 3), GridCell(row: 2, col: 2),
            GridCell(row: 1, col: 1), GridCell(row: 0, col: 0),
        ])
    }

    // Hardening: match must not crash when the line runs off the grid.
    func testMatchReturnsNilWhenLineLeavesGrid() {
        let grid: [[Character]] = [
            Array("CATXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
            Array("XXXXX"),
        ]
        let placements = [WordPlacement(word: "CAT", start: GridCell(row: 0, col: 0), direction: .right)]
        let hit = SelectionValidator.match(
            from: GridCell(row: -1, col: 0),
            to: GridCell(row: -1, col: 2),
            grid: grid,
            placements: placements,
            allowBackwards: true
        )
        XCTAssertNil(hit)
    }
}
