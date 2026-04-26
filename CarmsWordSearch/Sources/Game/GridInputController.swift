import Foundation
import Combine

/// Pure-Swift state machine for grid input. The view feeds raw events
/// (`began(at:)`, `moved(to:)`, `ended()`) and reads `selectionPath`
/// + `latchedStart` to render highlights. On finalize, calls back into
/// the supplied closure with the start/end cells; the view's host
/// translates that into a `GameState.markFound` (via existing
/// `SelectionValidator.match` in the host).
///
/// Implements all three `InputMode` values with parity to
/// `GridScene.swift` (touchesBegan/Moved/Ended logic at lines 195–272).
final class GridInputController: ObservableObject {

    private let inputMode: InputMode
    private let allowedDirections: [Direction]
    private let gridSize: Int
    private let onFinalize: (_ from: GridCell, _ to: GridCell) -> Void

    /// In `.tapTap` mode (always) and `.both` mode (after a no-movement release),
    /// holds the first-tap cell awaiting a second tap.
    @Published private(set) var latchedStart: GridCell?

    /// The current live drag path (snapped to an allowed direction). Nil between drags.
    @Published private(set) var selectionPath: [GridCell]?

    private var dragStart: GridCell?
    private var didMove: Bool = false

    init(inputMode: InputMode,
         allowedDirections: [Direction],
         gridSize: Int,
         onFinalize: @escaping (GridCell, GridCell) -> Void) {
        self.inputMode = inputMode
        self.allowedDirections = allowedDirections
        self.gridSize = gridSize
        self.onFinalize = onFinalize
    }

    // MARK: events

    func began(at cell: GridCell) {
        switch inputMode {
        case .tapTap:
            handleTap(cell)

        case .drag:
            dragStart = cell
            didMove = false
            selectionPath = [cell]

        case .both:
            // If a previous release left a latched start, this touch is the second tap of a pair.
            if let prev = latchedStart {
                if prev == cell {
                    latchedStart = nil
                } else {
                    onFinalize(prev, cell)
                    latchedStart = nil
                }
                dragStart = nil
                didMove = false
                selectionPath = nil
                return
            }
            // Otherwise: start a drag that may be promoted to first-tap on `ended()`.
            dragStart = cell
            didMove = false
            selectionPath = [cell]
        }
    }

    func moved(to cell: GridCell) {
        guard inputMode != .tapTap, let start = dragStart else { return }
        didMove = didMove || cell != start
        let snapped = SelectionValidator.snappedEnd(
            from: start, toward: cell,
            allowedDirections: allowedDirections,
            gridSize: gridSize
        )
        selectionPath = SelectionValidator.line(from: start, to: snapped) ?? [start]
    }

    func ended() {
        guard inputMode != .tapTap else { return }
        defer {
            dragStart = nil
            didMove = false
            selectionPath = nil
        }
        guard let start = dragStart else { return }
        let end = selectionPath?.last ?? start

        if inputMode == .both && !didMove {
            // Promote: this was a single tap. Latch it and wait for the second tap.
            latchedStart = start
            return
        }
        onFinalize(start, end)
    }

    // MARK: tap-tap helper

    private func handleTap(_ cell: GridCell) {
        if let prev = latchedStart {
            if prev == cell {
                latchedStart = nil
            } else {
                onFinalize(prev, cell)
                latchedStart = nil
            }
        } else {
            latchedStart = cell
        }
    }
}
