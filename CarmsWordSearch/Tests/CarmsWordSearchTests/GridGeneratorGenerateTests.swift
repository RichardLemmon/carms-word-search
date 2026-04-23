import XCTest
@testable import CarmsWordSearch

final class GridGeneratorGenerateTests: XCTestCase {

    static let pool = [
        "LION", "TIGER", "BEAR", "WOLF", "FOX", "DEER", "HORSE", "RABBIT",
        "ZEBRA", "MONKEY", "GIRAFFE", "ELEPHANT", "PANDA", "KOALA", "OTTER",
        "BADGER", "BEAVER", "RACCOON"
    ]

    func testGenerateProduces12Placements() throws {
        let result = GridGenerator.generate(
            wordPool: Self.pool, size: 16,
            directions: DirectionSet.eightWay.allowed,
            seed: 42
        )
        XCTAssertEqual(result.placements.count, 12)
        XCTAssertEqual(result.grid.count, 16)
        XCTAssertEqual(result.grid[0].count, 16)
    }

    func testEveryPlacedWordReadsOnTheGrid() throws {
        let result = GridGenerator.generate(
            wordPool: Self.pool, size: 16,
            directions: DirectionSet.eightWay.allowed,
            seed: 42
        )
        for placement in result.placements {
            let cells = placement.cells()
            let readBack = String(cells.map { result.grid[$0.row][$0.col] })
            XCTAssertEqual(readBack, placement.word, "Placement of \(placement.word) doesn't read back")
        }
    }

    func testSameSeedIsDeterministic() {
        let a = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.eightWay.allowed, seed: 1234)
        let b = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.eightWay.allowed, seed: 1234)
        XCTAssertEqual(a.grid, b.grid)
        XCTAssertEqual(a.placements, b.placements)
    }

    func testDifferentSeedsProduceDifferentGrids() {
        let a = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.eightWay.allowed, seed: 1)
        let b = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.eightWay.allowed, seed: 2)
        XCTAssertNotEqual(a.grid, b.grid)
    }

    func testFourWayProducesNoDiagonals() {
        let result = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.fourWay.allowed, seed: 7)
        for p in result.placements {
            XCTAssertTrue([.right, .down].contains(p.direction), "Placement used \(p.direction) under fourWay")
        }
    }

    func testNoEmptyCellsInFinalGrid() {
        let result = GridGenerator.generate(wordPool: Self.pool, size: 16, directions: DirectionSet.eightWay.allowed, seed: 99)
        for row in result.grid {
            for ch in row {
                XCTAssertNotEqual(ch, " ")
                XCTAssertTrue(ch.isLetter)
                XCTAssertTrue(ch.isUppercase)
            }
        }
    }
}
