import XCTest
@testable import CarmsWordSearch

final class GridGeneratorGenerateTests: XCTestCase {

    static let pool = [
        "LION", "TIGER", "BEAR", "WOLF", "FOX", "DEER", "HORSE", "RABBIT",
        "ZEBRA", "MONKEY", "GIRAFFE", "ELEPHANT", "PANDA", "KOALA", "OTTER",
        "BADGER", "BEAVER", "RACCOON"
    ]

    private func generateOrFail(
        wordPool: [String] = GridGeneratorGenerateTests.pool,
        size: Int = 16,
        directions: [Direction] = DirectionSet.eightWay.allowed,
        seed: UInt64,
        targetWordCount: Int = 12,
        file: StaticString = #filePath, line: UInt = #line
    ) throws -> GridGenerator.GenerateResult {
        try XCTUnwrap(
            GridGenerator.generate(wordPool: wordPool, size: size, directions: directions, seed: seed, targetWordCount: targetWordCount),
            "expected generate() to succeed for seed \(seed)",
            file: file, line: line
        )
    }

    func testGenerateProduces12Placements() throws {
        let result = try generateOrFail(seed: 42)
        XCTAssertEqual(result.placements.count, 12)
        XCTAssertEqual(result.grid.count, 16)
        XCTAssertEqual(result.grid[0].count, 16)
    }

    func testEveryPlacedWordReadsOnTheGrid() throws {
        let result = try generateOrFail(seed: 42)
        for placement in result.placements {
            let cells = placement.cells()
            let readBack = String(cells.map { result.grid[$0.row][$0.col] })
            XCTAssertEqual(readBack, placement.word, "Placement of \(placement.word) doesn't read back")
        }
    }

    func testSameSeedIsDeterministic() throws {
        let a = try generateOrFail(seed: 1234)
        let b = try generateOrFail(seed: 1234)
        XCTAssertEqual(a.grid, b.grid)
        XCTAssertEqual(a.placements, b.placements)
    }

    func testDifferentSeedsProduceDifferentGrids() throws {
        let a = try generateOrFail(seed: 1)
        let b = try generateOrFail(seed: 2)
        XCTAssertNotEqual(a.grid, b.grid)
    }

    func testFourWayProducesNoDiagonals() throws {
        let result = try generateOrFail(directions: DirectionSet.fourWay.allowed, seed: 7)
        for p in result.placements {
            XCTAssertTrue([.right, .down].contains(p.direction), "Placement used \(p.direction) under fourWay")
        }
    }

    func testNoEmptyCellsInFinalGrid() throws {
        let result = try generateOrFail(seed: 99)
        for row in result.grid {
            for ch in row {
                XCTAssertNotEqual(ch, " ")
                XCTAssertTrue(ch.isLetter)
                XCTAssertTrue(ch.isUppercase)
            }
        }
    }

    // Exercises the skip-word fallback path and the nil-return when the pool + grid cannot
    // fit the target count.
    func testReturnsNilWhenPoolCannotFitTargetCount() {
        // 10-letter words in a 4x4 grid can't fit at any orientation — every placement attempt
        // fails, the inner `continue` is taken for every candidate, and we fail to place
        // the target count.
        let unfittablePool = (0..<15).map { _ in String(repeating: "A", count: 10) }
        let result = GridGenerator.generate(
            wordPool: unfittablePool,
            size: 4,
            directions: DirectionSet.eightWay.allowed,
            seed: 1,
            targetWordCount: 12,
            placementAttempts: 50
        )
        XCTAssertNil(result)
    }

    // Smaller grid + realistic pool — the generator should still succeed on the happy path
    // and exercise the skip branch for some long words. We don't assert *which* words were
    // skipped; we assert the final result is still coherent.
    func testSkipsUnplaceableWordsAndStillSucceeds() throws {
        // 6-letter words only, grid is 6x6 — 8 words max placed, so targetWordCount: 6 is tight.
        let pool = ["BANANA", "POTATO", "TOMATO", "CANADA", "COTTON", "PEANUT", "SUMMER", "WINTER"]
        let result = try XCTUnwrap(
            GridGenerator.generate(
                wordPool: pool,
                size: 6,
                directions: DirectionSet.eightWay.allowed,
                seed: 12345,
                targetWordCount: 6,
                placementAttempts: 200
            )
        )
        XCTAssertEqual(result.placements.count, 6)
        // Every placed word reads back correctly.
        for p in result.placements {
            let readBack = String(p.cells().map { result.grid[$0.row][$0.col] })
            XCTAssertEqual(readBack, p.word)
        }
    }
}
