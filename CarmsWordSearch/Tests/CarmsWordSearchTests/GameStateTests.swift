import XCTest
@testable import CarmsWordSearch

final class GameStateTests: XCTestCase {

    private func animalSubject() -> Subject {
        Subject(id: "t", name: "T", words: GridGeneratorGenerateTests.pool, isCustom: false)
    }

    func testStartPuzzleFullGridProduces12Placements() {
        let state = GameState()
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, gridSize: .full, seed: 42)
        XCTAssertEqual(state.placements.count, 12)
        XCTAssertEqual(state.grid.count, 16)
        XCTAssertFalse(state.isComplete)
    }

    func testStartPuzzleMediumGrid() {
        let state = GameState()
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, gridSize: .medium, seed: 42)
        XCTAssertEqual(state.placements.count, 9)
        XCTAssertEqual(state.grid.count, 12)
    }

    func testStartPuzzleSmallGrid() {
        let state = GameState()
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, gridSize: .small, seed: 42)
        XCTAssertEqual(state.placements.count, 6)
        XCTAssertEqual(state.grid.count, 8)
    }

    func testColorIndexAssignedPerPlacement() {
        let state = GameState()
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        let words = Set(state.placements.map(\.word))
        XCTAssertEqual(Set(state.colorIndex.keys), words)
        XCTAssertEqual(Set(state.colorIndex.values).count, state.placements.count, "color indices should be distinct")
    }

    func testMarkFoundAddsToSet() {
        let state = GameState()
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        let firstPlacement = state.placements[0]
        state.markFound(firstPlacement)
        XCTAssertTrue(state.foundWords.contains(firstPlacement.word))
    }

    func testIsCompleteWhenAllWordsFound() {
        let state = GameState()
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        for p in state.placements {
            state.markFound(p)
        }
        XCTAssertTrue(state.isComplete)
    }

    func testRequestHintPicksShortestUnfound() {
        let state = GameState()
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        let shortest = state.placements.min { $0.word.count < $1.word.count }!
        for p in state.placements where p.word != shortest.word {
            state.markFound(p)
        }
        let hinted = state.requestHint()
        XCTAssertEqual(hinted?.word, shortest.word)
        XCTAssertEqual(state.currentHint?.word, shortest.word)
    }

    func testRequestHintReturnsNilWhenComplete() {
        let state = GameState()
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        for p in state.placements {
            state.markFound(p)
        }
        XCTAssertNil(state.requestHint())
        XCTAssertNil(state.currentHint)
    }

    func testMarkingHintedWordClearsHint() {
        let state = GameState()
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        let hinted = state.requestHint()!
        XCTAssertNotNil(state.currentHint)
        state.markFound(hinted)
        XCTAssertNil(state.currentHint)
    }
}
