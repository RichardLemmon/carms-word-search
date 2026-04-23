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

    func testStartPuzzleAutoDowngradesWhenPoolTooSmall() {
        // 7-word custom subject, user requested Full (wants 12). Should play on Small (6).
        let grandkids = Subject(
            id: "grandkids", name: "Grandkids",
            words: ["EMMA","LUCAS","AIDEN","OLIVIA","SOPHIA","NOAH","LIAM"],
            isCustom: true
        )
        let state = GameState()
        state.startNewPuzzle(subject: grandkids, directionSet: .eightWay, gridSize: .full, seed: 1)
        XCTAssertEqual(state.placements.count, 6)
        XCTAssertEqual(state.grid.count, 8)
    }

    func testLargestFittingSizeTable() {
        XCTAssertEqual(GameState.largestFittingSize(for: 6, requested: .full), .small)
        XCTAssertEqual(GameState.largestFittingSize(for: 8, requested: .full), .small)
        XCTAssertEqual(GameState.largestFittingSize(for: 9, requested: .full), .medium)
        XCTAssertEqual(GameState.largestFittingSize(for: 11, requested: .full), .medium)
        XCTAssertEqual(GameState.largestFittingSize(for: 12, requested: .full), .full)
        XCTAssertEqual(GameState.largestFittingSize(for: 100, requested: .small), .small)
        XCTAssertEqual(GameState.largestFittingSize(for: 100, requested: .medium), .medium)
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

    func testHintAutoExpiresAfterDuration() {
        let state = GameState(hintDuration: 0.2)
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        state.requestHint()
        XCTAssertNotNil(state.currentHint)

        let expired = expectation(description: "hint auto-clears")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            XCTAssertNil(state.currentHint)
            expired.fulfill()
        }
        wait(for: [expired], timeout: 1.5)
    }

    func testRepeatedHintRestartsTimer() {
        let state = GameState(hintDuration: 0.3)
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)

        state.requestHint()
        // Wait less than hintDuration, then request again — should NOT clear yet.
        let stillThere = expectation(description: "still showing after second request")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            state.requestHint()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            XCTAssertNotNil(state.currentHint, "second tap should have extended the timer past the first's expiry")
            stillThere.fulfill()
        }
        wait(for: [stillThere], timeout: 1.5)
    }
}
