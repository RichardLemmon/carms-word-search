import XCTest
@testable import CarmsWordSearch

final class GameStateTests: XCTestCase {

    private func animalSubject() -> Subject {
        Subject(id: "t", name: "T", words: GridGeneratorGenerateTests.pool, isCustom: false)
    }

    func testStartPuzzleProduces12Placements() {
        let state = GameState()
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        XCTAssertEqual(state.placements.count, 12)
        XCTAssertEqual(state.foundWords.count, 0)
        XCTAssertFalse(state.isComplete)
    }

    func testColorIndexAssignedPerPlacement() {
        let state = GameState()
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        let words = Set(state.placements.map(\.word))
        XCTAssertEqual(state.colorIndex.keys.sorted(), words.sorted())
        XCTAssertEqual(Set(state.colorIndex.values).count, 12, "color indices should be distinct")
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

    func testIdleTimerFiresAfterInterval() {
        let exp = expectation(description: "idle fires")
        let state = GameState(idleInterval: 0.2)
        state.onIdleHint = { exp.fulfill() }
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        state.resumeIdleTimer()
        wait(for: [exp], timeout: 2.0)
    }

    func testIdleTimerResetsOnTouch() {
        let state = GameState(idleInterval: 0.3)
        var fired = 0
        state.onIdleHint = { fired += 1 }
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        state.resumeIdleTimer()
        // Poke three times within the interval to keep resetting.
        for _ in 0..<3 {
            Thread.sleep(forTimeInterval: 0.15)
            state.noteUserInteraction()
        }
        Thread.sleep(forTimeInterval: 0.1)
        XCTAssertEqual(fired, 0, "Idle should not have fired while user kept interacting")
    }

    func testIdleTimerPaused() {
        let state = GameState(idleInterval: 0.15)
        var fired = 0
        state.onIdleHint = { fired += 1 }
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        state.resumeIdleTimer()
        state.pauseIdleTimer()
        Thread.sleep(forTimeInterval: 0.4)
        XCTAssertEqual(fired, 0)
    }

    func testFireIdleHintPicksShortestUnfound() {
        let exp = expectation(description: "idle fires")
        let state = GameState(idleInterval: 0.15)
        state.onIdleHint = { exp.fulfill() }
        state.startNewPuzzle(subject: animalSubject(), directionSet: .eightWay, seed: 42)
        // Mark all but the shortest word as found.
        let shortest = state.placements.min { $0.word.count < $1.word.count }!
        for p in state.placements where p.word != shortest.word {
            state.markFound(p)
        }
        state.resumeIdleTimer()
        wait(for: [exp], timeout: 2.0)
        XCTAssertEqual(state.currentHint?.word, shortest.word)
    }
}
