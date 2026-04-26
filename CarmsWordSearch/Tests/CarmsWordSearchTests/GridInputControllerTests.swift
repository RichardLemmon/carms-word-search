import XCTest
@testable import CarmsWordSearch

final class GridInputControllerTests: XCTestCase {

    private func makeController(mode: InputMode) -> (GridInputController, FinalizeRecorder) {
        let recorder = FinalizeRecorder()
        let controller = GridInputController(
            inputMode: mode,
            allowedDirections: DirectionSet.eightWay.allowed,
            gridSize: 4,
            onFinalize: { from, to in recorder.record(from: from, to: to) }
        )
        return (controller, recorder)
    }

    // MARK: .drag mode

    func test_drag_mode_begin_move_end_finalizes_with_drag_extent() {
        let (controller, recorder) = makeController(mode: .drag)
        controller.began(at: GridCell(row: 0, col: 0))
        controller.moved(to: GridCell(row: 0, col: 2))
        controller.ended()
        XCTAssertEqual(recorder.calls.count, 1)
        XCTAssertEqual(recorder.calls[0].from, GridCell(row: 0, col: 0))
        XCTAssertEqual(recorder.calls[0].to, GridCell(row: 0, col: 2))
    }

    func test_drag_mode_no_movement_finalizes_with_same_cell() {
        // In .drag mode, releasing without movement still finalizes (single-cell selection
        // returns no match, so it's harmless — matches today's GridScene behavior).
        let (controller, recorder) = makeController(mode: .drag)
        controller.began(at: GridCell(row: 1, col: 1))
        controller.ended()
        XCTAssertEqual(recorder.calls.count, 1)
        XCTAssertEqual(recorder.calls[0].from, GridCell(row: 1, col: 1))
        XCTAssertEqual(recorder.calls[0].to, GridCell(row: 1, col: 1))
    }

    func test_drag_mode_selection_path_snaps_to_allowed_directions() {
        let (controller, _) = makeController(mode: .drag)
        controller.began(at: GridCell(row: 0, col: 0))
        controller.moved(to: GridCell(row: 0, col: 3))
        // Selection path should be the snapped horizontal line
        XCTAssertEqual(controller.selectionPath, [
            GridCell(row: 0, col: 0),
            GridCell(row: 0, col: 1),
            GridCell(row: 0, col: 2),
            GridCell(row: 0, col: 3)
        ])
    }

    // MARK: .tapTap mode

    func test_tapTap_mode_first_tap_latches_no_finalize() {
        let (controller, recorder) = makeController(mode: .tapTap)
        controller.began(at: GridCell(row: 0, col: 0))
        controller.ended()
        XCTAssertTrue(recorder.calls.isEmpty)
        XCTAssertEqual(controller.latchedStart, GridCell(row: 0, col: 0))
    }

    func test_tapTap_mode_second_tap_on_different_cell_finalizes() {
        let (controller, recorder) = makeController(mode: .tapTap)
        controller.began(at: GridCell(row: 0, col: 0)); controller.ended()
        controller.began(at: GridCell(row: 0, col: 2)); controller.ended()
        XCTAssertEqual(recorder.calls.count, 1)
        XCTAssertEqual(recorder.calls[0].from, GridCell(row: 0, col: 0))
        XCTAssertEqual(recorder.calls[0].to, GridCell(row: 0, col: 2))
        XCTAssertNil(controller.latchedStart)
    }

    func test_tapTap_mode_second_tap_on_same_cell_clears_latch() {
        let (controller, recorder) = makeController(mode: .tapTap)
        controller.began(at: GridCell(row: 0, col: 0)); controller.ended()
        controller.began(at: GridCell(row: 0, col: 0)); controller.ended()
        XCTAssertTrue(recorder.calls.isEmpty)
        XCTAssertNil(controller.latchedStart)
    }

    // MARK: .both mode

    func test_both_mode_drag_finalizes_when_movement_occurs() {
        let (controller, recorder) = makeController(mode: .both)
        controller.began(at: GridCell(row: 0, col: 0))
        controller.moved(to: GridCell(row: 0, col: 2))
        controller.ended()
        XCTAssertEqual(recorder.calls.count, 1)
        XCTAssertEqual(recorder.calls[0].from, GridCell(row: 0, col: 0))
        XCTAssertEqual(recorder.calls[0].to, GridCell(row: 0, col: 2))
        XCTAssertNil(controller.latchedStart)
    }

    func test_both_mode_tap_with_no_movement_promotes_to_first_tap_of_pair() {
        let (controller, recorder) = makeController(mode: .both)
        controller.began(at: GridCell(row: 0, col: 0))
        controller.ended()  // No movement
        XCTAssertTrue(recorder.calls.isEmpty)
        XCTAssertEqual(controller.latchedStart, GridCell(row: 0, col: 0))
    }

    func test_both_mode_second_tap_completes_the_pair() {
        let (controller, recorder) = makeController(mode: .both)
        controller.began(at: GridCell(row: 0, col: 0)); controller.ended()
        controller.began(at: GridCell(row: 0, col: 2)); controller.ended()
        XCTAssertEqual(recorder.calls.count, 1)
        XCTAssertEqual(recorder.calls[0].from, GridCell(row: 0, col: 0))
        XCTAssertEqual(recorder.calls[0].to, GridCell(row: 0, col: 2))
    }

    func test_both_mode_second_tap_on_same_cell_clears_latch() {
        let (controller, recorder) = makeController(mode: .both)
        controller.began(at: GridCell(row: 0, col: 0)); controller.ended()
        controller.began(at: GridCell(row: 0, col: 0)); controller.ended()
        XCTAssertTrue(recorder.calls.isEmpty)
        XCTAssertNil(controller.latchedStart)
    }
}

// MARK: - Test helper

private final class FinalizeRecorder {
    struct Call { let from: GridCell; let to: GridCell }
    var calls: [Call] = []
    func record(from: GridCell, to: GridCell) { calls.append(Call(from: from, to: to)) }
}
