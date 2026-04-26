# Canvas Rewrite — Phase 1: Functional Parity Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the SpriteKit-based grid (`GridScene` + `LetterNode`) with a SwiftUI `Canvas`-based view (`GridCanvasView`), reaching **functional parity** with the current build. No Metal shaders yet — those land in subsequent plans (Phases 2–6 from the spec).

**Architecture:** Three new files split by responsibility — `GridGeometry` (pure-Swift cell math, fully testable), `GridInputController` (pure-Swift state machine for all three input modes, fully testable), `GridCanvasView` (SwiftUI view that draws letters/highlights/hints and forwards SwiftUI gestures into the controller). `GameScreen` swaps `SpriteView` for the new view; old SpriteKit code is deleted in the final task.

**Tech Stack:** SwiftUI (iOS 17+), `Canvas`, `TimelineView(.animation)`, `DragGesture(minimumDistance: 0)`, XCTest.

**Spec:** [`docs/superpowers/specs/2026-04-25-canvas-metal-rewrite-design.md`](../specs/2026-04-25-canvas-metal-rewrite-design.md)

**Branch:** `feat/canvas-rewrite` (already created and contains the spec commit).

---

## File Plan

### Created
- `CarmsWordSearch/Sources/Game/GridGeometry.swift` — pure-Swift cell-size and touch→cell mapping helpers.
- `CarmsWordSearch/Sources/Game/GridInputController.swift` — pure-Swift state machine for `.drag` / `.tapTap` / `.both` input modes; emits typed events for the view to render.
- `CarmsWordSearch/Sources/Game/GridCanvasView.swift` — SwiftUI view that owns the `Canvas`, the `DragGesture`, and the controller; renders letters, transient highlights, lock pills, and the hint glow.
- `CarmsWordSearch/Sources/Game/WordPalette.swift` — extracted from `GridScene.swift` so the palette outlives the deletion of that file.
- `CarmsWordSearch/Tests/CarmsWordSearchTests/GridGeometryTests.swift`
- `CarmsWordSearch/Tests/CarmsWordSearchTests/GridInputControllerTests.swift`

### Modified
- `CarmsWordSearch/Sources/Views/GameScreen.swift` — `gridView` body switches from `SpriteView` to `GridCanvasView`; `GridSceneHostHolder` and `GridSceneHost` removed; celebration call routes through a new closure on the view.

### Deleted (in the final task, after parity is verified)
- `CarmsWordSearch/Sources/Game/GridScene.swift`
- `CarmsWordSearch/Sources/Game/LetterNode.swift`

### Untouched
- All model files (`GameState`, `GridGenerator`, `SelectionValidator`, `WordBank`, `Subject`, `Direction`, `AppSettings`, `Greeting`, `SettingsStore`, `GridTypes`).
- All other view files.
- `ConfettiBurst.swift` (still called from `GameScreen` for the completion celebration).

---

## Task 1: Extract `WordPalette` into its own file

**Files:**
- Create: `CarmsWordSearch/Sources/Game/WordPalette.swift`
- Modify: `CarmsWordSearch/Sources/Game/GridScene.swift` (remove the `WordPalette` enum at the top; leave the rest of the file alone for now)

**Why first:** `GridScene.swift` is going away in the final task, but `WordPalette` is consumed by both old and new code paths during the migration. Move it to its own file so neither code path breaks mid-rewrite.

- [ ] **Step 1: Create the new file with the palette**

```swift
// CarmsWordSearch/Sources/Game/WordPalette.swift
import UIKit

/// Per-word palette used to color found words and idle-hint glows.
/// Twelve soft colors — index modulo count, so larger word lists wrap.
enum WordPalette {
    static let colors: [UIColor] = [
        UIColor(red: 1.00, green: 0.78, blue: 0.80, alpha: 1), // soft pink
        UIColor(red: 0.78, green: 0.91, blue: 1.00, alpha: 1), // sky blue
        UIColor(red: 0.80, green: 1.00, blue: 0.82, alpha: 1), // mint
        UIColor(red: 1.00, green: 0.95, blue: 0.70, alpha: 1), // pale yellow
        UIColor(red: 0.95, green: 0.82, blue: 1.00, alpha: 1), // lavender
        UIColor(red: 1.00, green: 0.87, blue: 0.72, alpha: 1), // peach
        UIColor(red: 0.80, green: 0.95, blue: 0.95, alpha: 1), // aqua
        UIColor(red: 0.95, green: 0.90, blue: 0.80, alpha: 1), // sand
        UIColor(red: 0.90, green: 0.82, blue: 0.80, alpha: 1), // rose
        UIColor(red: 0.82, green: 0.90, blue: 0.80, alpha: 1), // sage
        UIColor(red: 0.88, green: 0.85, blue: 0.95, alpha: 1), // mauve
        UIColor(red: 0.95, green: 0.88, blue: 0.82, alpha: 1), // almond
    ]

    static func color(forIndex i: Int) -> UIColor {
        colors[i % colors.count]
    }
}
```

- [ ] **Step 2: Remove the duplicate from `GridScene.swift`**

In `CarmsWordSearch/Sources/Game/GridScene.swift`, delete lines 4–24 (the `WordPalette` enum block — keep `protocol GridSceneDelegate` and everything after).

- [ ] **Step 3: Build and run the existing tests**

Run:
```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' \
  test
```

Expected: All existing tests pass. The build succeeds (the file split is a pure refactor; XcodeGen picks up new files in `CarmsWordSearch/Sources/Game/` automatically per `project.yml`).

If the build can't find the new file, run `xcodegen generate` and reopen the project, then re-run.

- [ ] **Step 4: Commit**

```bash
git add CarmsWordSearch/Sources/Game/WordPalette.swift CarmsWordSearch/Sources/Game/GridScene.swift
git commit -m "refactor: extract WordPalette into its own file"
```

---

## Task 2: Build `GridGeometry` — pure-Swift cell math

**Files:**
- Create: `CarmsWordSearch/Sources/Game/GridGeometry.swift`
- Test: `CarmsWordSearch/Tests/CarmsWordSearchTests/GridGeometryTests.swift`

**Responsibility:** Given a grid size, view size, and padding, compute the per-cell square dimensions and the grid-origin offset. Also: convert a touch point in view coordinates to a `GridCell?` (nil if outside the grid). Note: this uses **SwiftUI's top-down coordinate space** (y increases downward), unlike the SpriteKit version. Row 0 is the top row.

- [ ] **Step 1: Write the failing tests**

```swift
// CarmsWordSearch/Tests/CarmsWordSearchTests/GridGeometryTests.swift
import XCTest
@testable import CarmsWordSearch

final class GridGeometryTests: XCTestCase {

    func test_layout_centers_grid_in_square_bounds() {
        // 4x4 grid in a 200x200 view with 10pt padding
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 200, height: 200),
                                         padding: 10)
        // Available 180x180; cellSide = 45; total = 180; origin (10, 10)
        XCTAssertEqual(layout.cellSide, 45, accuracy: 0.001)
        XCTAssertEqual(layout.origin.x, 10, accuracy: 0.001)
        XCTAssertEqual(layout.origin.y, 10, accuracy: 0.001)
    }

    func test_layout_centers_grid_in_landscape_bounds() {
        // 4x4 grid in a 400x200 view with 10pt padding — square fits in shorter dim
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 400, height: 200),
                                         padding: 10)
        XCTAssertEqual(layout.cellSide, 45, accuracy: 0.001)
        // Centered horizontally: (400 - 180) / 2 = 110
        XCTAssertEqual(layout.origin.x, 110, accuracy: 0.001)
        XCTAssertEqual(layout.origin.y, 10, accuracy: 0.001)
    }

    func test_cell_at_point_returns_top_left_cell_for_origin() {
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 200, height: 200),
                                         padding: 10)
        // Just inside the top-left cell
        let cell = GridGeometry.cell(at: CGPoint(x: 11, y: 11), layout: layout, gridSize: 4)
        XCTAssertEqual(cell, GridCell(row: 0, col: 0))
    }

    func test_cell_at_point_returns_bottom_right_cell() {
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 200, height: 200),
                                         padding: 10)
        // Just inside the bottom-right cell
        let cell = GridGeometry.cell(at: CGPoint(x: 189, y: 189), layout: layout, gridSize: 4)
        XCTAssertEqual(cell, GridCell(row: 3, col: 3))
    }

    func test_cell_at_point_returns_nil_outside_grid() {
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 200, height: 200),
                                         padding: 10)
        XCTAssertNil(GridGeometry.cell(at: CGPoint(x: 5, y: 5), layout: layout, gridSize: 4))
        XCTAssertNil(GridGeometry.cell(at: CGPoint(x: 195, y: 100), layout: layout, gridSize: 4))
    }

    func test_center_for_cell_returns_geometric_center() {
        let layout = GridGeometry.layout(gridSize: 4,
                                         viewSize: CGSize(width: 200, height: 200),
                                         padding: 10)
        // Cell (0,0): origin (10,10), side 45, center (32.5, 32.5)
        let c = GridGeometry.center(of: GridCell(row: 0, col: 0), layout: layout)
        XCTAssertEqual(c.x, 32.5, accuracy: 0.001)
        XCTAssertEqual(c.y, 32.5, accuracy: 0.001)
    }
}
```

- [ ] **Step 2: Run the tests to verify they fail**

```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' \
  test -only-testing:CarmsWordSearchTests/GridGeometryTests
```

Expected: FAIL — "GridGeometry not found" or similar.

- [ ] **Step 3: Implement `GridGeometry`**

```swift
// CarmsWordSearch/Sources/Game/GridGeometry.swift
import CoreGraphics

/// Pure-Swift helpers for computing grid layout and mapping touch points to cells.
/// Uses SwiftUI's top-down coordinate space — row 0 is the top row, y increases downward.
enum GridGeometry {

    struct Layout: Equatable {
        let cellSide: CGFloat
        let origin: CGPoint   // top-left corner of the (square) grid in view coords
    }

    /// Computes the square grid layout that fits inside `viewSize` minus `padding` on all sides.
    /// The grid is always square — `cellSide` is the smaller of available width/height ÷ gridSize.
    static func layout(gridSize: Int, viewSize: CGSize, padding: CGFloat) -> Layout {
        let n = max(1, gridSize)
        let availableW = max(0, viewSize.width - 2 * padding)
        let availableH = max(0, viewSize.height - 2 * padding)
        let side = min(availableW, availableH) / CGFloat(n)
        let total = side * CGFloat(n)
        let originX = (viewSize.width - total) / 2
        let originY = (viewSize.height - total) / 2
        return Layout(cellSide: side, origin: CGPoint(x: originX, y: originY))
    }

    /// Returns the cell containing `point` in view coords, or nil if outside the grid.
    static func cell(at point: CGPoint, layout: Layout, gridSize: Int) -> GridCell? {
        guard layout.cellSide > 0 else { return nil }
        let relX = point.x - layout.origin.x
        let relY = point.y - layout.origin.y
        let total = layout.cellSide * CGFloat(gridSize)
        guard relX >= 0, relY >= 0, relX < total, relY < total else { return nil }
        let col = Int(relX / layout.cellSide)
        let row = Int(relY / layout.cellSide)
        return GridCell(row: row, col: col)
    }

    /// Returns the geometric center of `cell` in view coords.
    static func center(of cell: GridCell, layout: Layout) -> CGPoint {
        let x = layout.origin.x + (CGFloat(cell.col) + 0.5) * layout.cellSide
        let y = layout.origin.y + (CGFloat(cell.row) + 0.5) * layout.cellSide
        return CGPoint(x: x, y: y)
    }
}
```

- [ ] **Step 4: Run the tests to verify they pass**

```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' \
  test -only-testing:CarmsWordSearchTests/GridGeometryTests
```

Expected: PASS for all six tests.

- [ ] **Step 5: Commit**

```bash
git add CarmsWordSearch/Sources/Game/GridGeometry.swift \
        CarmsWordSearch/Tests/CarmsWordSearchTests/GridGeometryTests.swift
git commit -m "feat: add GridGeometry — pure-Swift cell math with tests"
```

---

## Task 3: Build `GridInputController` — pure-Swift input state machine

**Files:**
- Create: `CarmsWordSearch/Sources/Game/GridInputController.swift`
- Test: `CarmsWordSearch/Tests/CarmsWordSearchTests/GridInputControllerTests.swift`

**Responsibility:** A controller that the view feeds three event types into — `began(at: GridCell)`, `moved(to: GridCell)`, `ended()` — and that exposes the current `selectionPath: [GridCell]?` (the live highlight extent) plus a `finalize` callback for the view to invoke into `GameState`.

The controller encapsulates today's three-mode behavior (`GridScene.swift:195–272`) so it is testable without SwiftUI. It depends on `SelectionValidator.snappedEnd` and `SelectionValidator.line` for path computation but does NOT depend on `SwiftUI` or `UIKit`.

The view's job will be: convert SwiftUI `DragGesture` updates into controller calls, then read `controller.selectionPath` each frame to render highlights.

- [ ] **Step 1: Write the failing tests**

```swift
// CarmsWordSearch/Tests/CarmsWordSearchTests/GridInputControllerTests.swift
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
```

- [ ] **Step 2: Run the tests to verify they fail**

```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' \
  test -only-testing:CarmsWordSearchTests/GridInputControllerTests
```

Expected: FAIL — "GridInputController not found" or similar.

- [ ] **Step 3: Implement `GridInputController`**

```swift
// CarmsWordSearch/Sources/Game/GridInputController.swift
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
```

- [ ] **Step 4: Run the tests to verify they pass**

```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' \
  test -only-testing:CarmsWordSearchTests/GridInputControllerTests
```

Expected: PASS for all 10 tests. If a test fails, the most likely cause is the order of the `defer` and early-return in `ended()` — the `defer` must NOT fire before the `latchedStart = start` promotion line.

- [ ] **Step 5: Commit**

```bash
git add CarmsWordSearch/Sources/Game/GridInputController.swift \
        CarmsWordSearch/Tests/CarmsWordSearchTests/GridInputControllerTests.swift
git commit -m "feat: add GridInputController — input state machine for all three modes"
```

---

## Task 4: Build `GridCanvasView` shell — letter rendering only

**Files:**
- Create: `CarmsWordSearch/Sources/Game/GridCanvasView.swift`

**Responsibility:** Initial scaffold of the SwiftUI view. Renders the felt background, the per-cell rounded background squares, and the letter glyphs using `Canvas`. No interaction yet, no lock colors yet, no hint glow yet — those land in subsequent tasks.

This task includes a `#Preview` that shows a hardcoded 4×4 grid so we can visually inspect the output in Xcode previews before wiring up real state.

- [ ] **Step 1: Create the file with the rendering shell**

```swift
// CarmsWordSearch/Sources/Game/GridCanvasView.swift
import SwiftUI

/// SwiftUI replacement for the SpriteKit `GridScene` + `LetterNode` pair.
/// Phase 1 of the canvas-rewrite: functional parity, no Metal shaders yet.
struct GridCanvasView: View {

    let grid: [[Character]]
    let placements: [WordPlacement]

    /// Per-cell padding inside the view bounds.
    private let padding: CGFloat = 12

    var body: some View {
        GeometryReader { geo in
            let layout = GridGeometry.layout(
                gridSize: max(1, grid.count),
                viewSize: geo.size,
                padding: padding
            )
            Canvas { context, _ in
                drawCells(in: context, layout: layout)
                drawLetters(in: context, layout: layout)
            }
            .background(Color(red: 0.95, green: 0.93, blue: 0.88))  // soft felt
        }
    }

    // MARK: drawing

    private func drawCells(in context: GraphicsContext, layout: GridGeometry.Layout) {
        let n = grid.count
        let stroke = Color(white: 0.85)
        let fill = Color(white: 0.98)
        for r in 0..<n {
            for c in 0..<n {
                let rect = cellRect(GridCell(row: r, col: c), layout: layout)
                let path = Path(roundedRect: rect, cornerRadius: 6)
                context.fill(path, with: .color(fill))
                context.stroke(path, with: .color(stroke), lineWidth: 1)
            }
        }
    }

    private func drawLetters(in context: GraphicsContext, layout: GridGeometry.Layout) {
        let n = grid.count
        for r in 0..<n {
            for c in 0..<n {
                let center = GridGeometry.center(of: GridCell(row: r, col: c), layout: layout)
                let glyph = String(grid[r][c])
                let text = Text(glyph)
                    .font(.system(size: layout.cellSide * 0.55, weight: .bold, design: .default))
                    .foregroundColor(Color(white: 0.15))
                let resolved = context.resolve(text)
                let measured = resolved.measure(in: CGSize(width: layout.cellSide, height: layout.cellSide))
                let drawAt = CGPoint(x: center.x - measured.width / 2,
                                     y: center.y - measured.height / 2)
                context.draw(resolved, at: drawAt, anchor: .topLeading)
            }
        }
    }

    private func cellRect(_ cell: GridCell, layout: GridGeometry.Layout) -> CGRect {
        CGRect(
            x: layout.origin.x + CGFloat(cell.col) * layout.cellSide,
            y: layout.origin.y + CGFloat(cell.row) * layout.cellSide,
            width: layout.cellSide,
            height: layout.cellSide
        )
    }
}

#Preview {
    let grid: [[Character]] = [
        ["C", "A", "T", "S"],
        ["O", "R", "E", "M"],
        ["W", "B", "I", "P"],
        ["Z", "E", "R", "O"],
    ]
    return GridCanvasView(grid: grid, placements: [])
        .frame(width: 400, height: 400)
}
```

- [ ] **Step 2: Build the project**

```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' \
  build
```

Expected: Build succeeds. (The view isn't wired into anything yet, so it has no runtime effect.)

- [ ] **Step 3: Visual smoke test in Xcode preview**

Open `GridCanvasView.swift` in Xcode and activate the preview. You should see a 4×4 grid of soft-fill cells with bold dark letters. If letter centering looks off, double-check the `measure → draw at top-leading` math; SwiftUI's `Canvas.draw(_:at:anchor:)` with `.center` is an alternative if measuring proves brittle.

This step has no automated test — it's a visual inspection. Continue once the preview looks right.

- [ ] **Step 4: Commit**

```bash
git add CarmsWordSearch/Sources/Game/GridCanvasView.swift
git commit -m "feat: add GridCanvasView shell — letter rendering only"
```

---

## Task 5: Add lock-color rendering and hint glow to `GridCanvasView`

**Files:**
- Modify: `CarmsWordSearch/Sources/Game/GridCanvasView.swift`

**Responsibility:** Render the per-word lock pill (the rounded capsule that today's `GridScene.applyLock` draws) and the soft-pulsing hint glow on the start letter of `currentHint`. Both behaviors today live in `GridScene.swift:138–191` and `LetterNode.swift:64–78`.

The pill is a rounded capsule oriented along the word's direction, drawn beneath the letters. The hint glow is a soft alpha-pulsing tint on the first letter only.

The view now needs `foundPlacements: [(WordPlacement, Int)]` (placement + colorIndex) and `hint: (WordPlacement, Int)?` as inputs. Animation comes from a `TimelineView(.animation)` wrapping the `Canvas` so we get per-frame redraws for the hint pulse.

- [ ] **Step 1: Update the view to accept lock + hint inputs and draw them**

Replace the entirety of `GridCanvasView.swift` with:

```swift
// CarmsWordSearch/Sources/Game/GridCanvasView.swift
import SwiftUI

struct GridCanvasView: View {

    let grid: [[Character]]
    let placements: [WordPlacement]
    /// (placement, colorIndex) for every found word.
    let foundPlacements: [(WordPlacement, Int)]
    /// (placement, colorIndex) for the currently-hinted word, if any.
    let hint: (WordPlacement, Int)?

    private let padding: CGFloat = 12

    var body: some View {
        GeometryReader { geo in
            let layout = GridGeometry.layout(
                gridSize: max(1, grid.count),
                viewSize: geo.size,
                padding: padding
            )
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { context, _ in
                    drawCells(in: context, layout: layout)
                    drawLockPills(in: context, layout: layout)
                    drawLetters(in: context, layout: layout)
                    drawHintGlow(in: context, layout: layout, time: t)
                }
            }
            .background(Color(red: 0.95, green: 0.93, blue: 0.88))
        }
    }

    // MARK: drawing — cells & letters (unchanged from Task 4 except letters call)

    private func drawCells(in context: GraphicsContext, layout: GridGeometry.Layout) {
        let n = grid.count
        let stroke = Color(white: 0.85)
        let fill = Color(white: 0.98)
        for r in 0..<n {
            for c in 0..<n {
                let rect = cellRect(GridCell(row: r, col: c), layout: layout)
                let path = Path(roundedRect: rect, cornerRadius: 6)
                context.fill(path, with: .color(fill))
                context.stroke(path, with: .color(stroke), lineWidth: 1)
            }
        }
    }

    private func drawLetters(in context: GraphicsContext, layout: GridGeometry.Layout) {
        let n = grid.count
        for r in 0..<n {
            for c in 0..<n {
                let center = GridGeometry.center(of: GridCell(row: r, col: c), layout: layout)
                let glyph = String(grid[r][c])
                let text = Text(glyph)
                    .font(.system(size: layout.cellSide * 0.55, weight: .bold, design: .default))
                    .foregroundColor(Color(white: 0.15))
                let resolved = context.resolve(text)
                let measured = resolved.measure(in: CGSize(width: layout.cellSide, height: layout.cellSide))
                let drawAt = CGPoint(x: center.x - measured.width / 2,
                                     y: center.y - measured.height / 2)
                context.draw(resolved, at: drawAt, anchor: .topLeading)
            }
        }
    }

    // MARK: drawing — lock pills

    private func drawLockPills(in context: GraphicsContext, layout: GridGeometry.Layout) {
        for (placement, colorIndex) in foundPlacements {
            let uiColor = WordPalette.color(forIndex: colorIndex)
            let color = Color(uiColor: uiColor.withAlphaComponent(0.55))
            let cells = placement.cells()
            guard let first = cells.first, let last = cells.last else { continue }
            let startC = GridGeometry.center(of: first, layout: layout)
            let endC = GridGeometry.center(of: last, layout: layout)
            let dx = endC.x - startC.x
            let dy = endC.y - startC.y
            let span = hypot(dx, dy)
            let length = span + layout.cellSide * 0.85
            let thickness = layout.cellSide * 0.82
            let mid = CGPoint(x: (startC.x + endC.x) / 2, y: (startC.y + endC.y) / 2)
            let angle = span > 0 ? Angle(radians: atan2(dy, dx)) : .zero

            var ctx = context
            ctx.translateBy(x: mid.x, y: mid.y)
            ctx.rotate(by: angle)
            let rect = CGRect(x: -length / 2, y: -thickness / 2, width: length, height: thickness)
            let path = Path(roundedRect: rect, cornerRadius: thickness / 2)
            ctx.fill(path, with: .color(color))
        }
    }

    // MARK: drawing — hint glow

    private func drawHintGlow(in context: GraphicsContext, layout: GridGeometry.Layout, time: TimeInterval) {
        guard let (placement, colorIndex) = hint else { return }
        let uiColor = WordPalette.color(forIndex: colorIndex)
        // Soft pulse: 0.12 → 0.26 → 0.12 over 1.2s, matches LetterNode.swift glow.
        let phase = (sin(time * 2 * .pi / 1.2) + 1) / 2  // 0..1
        let alpha = 0.12 + phase * 0.14
        let color = Color(uiColor: uiColor.withAlphaComponent(alpha))
        let rect = cellRect(placement.start, layout: layout)
        let path = Path(roundedRect: rect, cornerRadius: 6)
        context.fill(path, with: .color(color))
    }

    private func cellRect(_ cell: GridCell, layout: GridGeometry.Layout) -> CGRect {
        CGRect(
            x: layout.origin.x + CGFloat(cell.col) * layout.cellSide,
            y: layout.origin.y + CGFloat(cell.row) * layout.cellSide,
            width: layout.cellSide,
            height: layout.cellSide
        )
    }
}

#Preview("With lock + hint") {
    let grid: [[Character]] = [
        ["C", "A", "T", "S"],
        ["O", "R", "E", "M"],
        ["W", "B", "I", "P"],
        ["Z", "E", "R", "O"],
    ]
    let placement = WordPlacement(
        word: "CATS",
        start: GridCell(row: 0, col: 0),
        direction: .east
    )
    return GridCanvasView(
        grid: grid,
        placements: [placement],
        foundPlacements: [(placement, 1)],
        hint: (placement, 3)
    )
    .frame(width: 400, height: 400)
}
```

- [ ] **Step 2: Build and visually verify in preview**

```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' \
  build
```

Expected: Build succeeds. Open the preview — you should see a sky-blue capsule pill across the top row spanning C-A-T-S with letters rendered on top, and a faintly pulsing pale-yellow tint on the first cell.

If the pill's rotation is wrong for diagonals, double-check the `WordPlacement.direction` → `placement.cells()` mapping. The cells array is the source of truth for endpoints; `placement.direction` is not used directly for rendering.

- [ ] **Step 3: Commit**

```bash
git add CarmsWordSearch/Sources/Game/GridCanvasView.swift
git commit -m "feat: GridCanvasView renders lock pills and hint glow"
```

---

## Task 6: Wire `GridInputController` into `GridCanvasView` via `DragGesture`

**Files:**
- Modify: `CarmsWordSearch/Sources/Game/GridCanvasView.swift`

**Responsibility:** Add a `DragGesture(minimumDistance: 0)` to the view, owned by the view as a `@StateObject` controller. Each `.onChanged` becomes either `began` (first event) or `moved` (subsequent events); `.onEnded` becomes `ended()`. The view also reads `controller.selectionPath` and `controller.latchedStart` to draw transient highlights.

The view exposes `onFinalize: (GridCell, GridCell) -> Void` upward so the host (next task) can run `SelectionValidator.match` and call `GameState.markFound`.

- [ ] **Step 1: Update the view to host the controller, render selection, accept gestures**

Replace the entirety of `GridCanvasView.swift` with:

```swift
// CarmsWordSearch/Sources/Game/GridCanvasView.swift
import SwiftUI

struct GridCanvasView: View {

    let grid: [[Character]]
    let placements: [WordPlacement]
    let foundPlacements: [(WordPlacement, Int)]
    let hint: (WordPlacement, Int)?
    let inputMode: InputMode
    let allowedDirections: [Direction]
    /// Called when the controller finalizes a selection. Host runs SelectionValidator.match
    /// and forwards to GameState.
    let onFinalize: (_ from: GridCell, _ to: GridCell) -> Void

    @StateObject private var controller: GridInputController
    @State private var dragInProgress: Bool = false

    private let padding: CGFloat = 12

    init(grid: [[Character]],
         placements: [WordPlacement],
         foundPlacements: [(WordPlacement, Int)],
         hint: (WordPlacement, Int)?,
         inputMode: InputMode,
         allowedDirections: [Direction],
         onFinalize: @escaping (GridCell, GridCell) -> Void) {
        self.grid = grid
        self.placements = placements
        self.foundPlacements = foundPlacements
        self.hint = hint
        self.inputMode = inputMode
        self.allowedDirections = allowedDirections
        self.onFinalize = onFinalize
        _controller = StateObject(wrappedValue: GridInputController(
            inputMode: inputMode,
            allowedDirections: allowedDirections,
            gridSize: max(1, grid.count),
            onFinalize: onFinalize
        ))
    }

    var body: some View {
        GeometryReader { geo in
            let layout = GridGeometry.layout(
                gridSize: max(1, grid.count),
                viewSize: geo.size,
                padding: padding
            )
            TimelineView(.animation) { timeline in
                let t = timeline.date.timeIntervalSinceReferenceDate
                Canvas { context, _ in
                    drawCells(in: context, layout: layout)
                    drawLockPills(in: context, layout: layout)
                    drawTransientHighlights(in: context, layout: layout)
                    drawLetters(in: context, layout: layout)
                    drawHintGlow(in: context, layout: layout, time: t)
                }
            }
            .background(Color(red: 0.95, green: 0.93, blue: 0.88))
            .contentShape(Rectangle())
            .gesture(dragGesture(layout: layout))
        }
    }

    // MARK: gesture

    private func dragGesture(layout: GridGeometry.Layout) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard let cell = GridGeometry.cell(at: value.location, layout: layout, gridSize: grid.count) else { return }
                if !dragInProgress {
                    dragInProgress = true
                    controller.began(at: cell)
                } else {
                    controller.moved(to: cell)
                }
            }
            .onEnded { _ in
                controller.ended()
                dragInProgress = false
            }
    }

    // MARK: drawing — cells, letters, lock pills, hint glow (unchanged from Task 5)

    private func drawCells(in context: GraphicsContext, layout: GridGeometry.Layout) {
        let n = grid.count
        let stroke = Color(white: 0.85)
        let fill = Color(white: 0.98)
        for r in 0..<n {
            for c in 0..<n {
                let rect = cellRect(GridCell(row: r, col: c), layout: layout)
                let path = Path(roundedRect: rect, cornerRadius: 6)
                context.fill(path, with: .color(fill))
                context.stroke(path, with: .color(stroke), lineWidth: 1)
            }
        }
    }

    private func drawLetters(in context: GraphicsContext, layout: GridGeometry.Layout) {
        let n = grid.count
        for r in 0..<n {
            for c in 0..<n {
                let center = GridGeometry.center(of: GridCell(row: r, col: c), layout: layout)
                let glyph = String(grid[r][c])
                let text = Text(glyph)
                    .font(.system(size: layout.cellSide * 0.55, weight: .bold, design: .default))
                    .foregroundColor(Color(white: 0.15))
                let resolved = context.resolve(text)
                let measured = resolved.measure(in: CGSize(width: layout.cellSide, height: layout.cellSide))
                let drawAt = CGPoint(x: center.x - measured.width / 2,
                                     y: center.y - measured.height / 2)
                context.draw(resolved, at: drawAt, anchor: .topLeading)
            }
        }
    }

    private func drawLockPills(in context: GraphicsContext, layout: GridGeometry.Layout) {
        for (placement, colorIndex) in foundPlacements {
            let uiColor = WordPalette.color(forIndex: colorIndex)
            let color = Color(uiColor: uiColor.withAlphaComponent(0.55))
            let cells = placement.cells()
            guard let first = cells.first, let last = cells.last else { continue }
            let startC = GridGeometry.center(of: first, layout: layout)
            let endC = GridGeometry.center(of: last, layout: layout)
            let dx = endC.x - startC.x
            let dy = endC.y - startC.y
            let span = hypot(dx, dy)
            let length = span + layout.cellSide * 0.85
            let thickness = layout.cellSide * 0.82
            let mid = CGPoint(x: (startC.x + endC.x) / 2, y: (startC.y + endC.y) / 2)
            let angle = span > 0 ? Angle(radians: atan2(dy, dx)) : .zero

            var ctx = context
            ctx.translateBy(x: mid.x, y: mid.y)
            ctx.rotate(by: angle)
            let rect = CGRect(x: -length / 2, y: -thickness / 2, width: length, height: thickness)
            let path = Path(roundedRect: rect, cornerRadius: thickness / 2)
            ctx.fill(path, with: .color(color))
        }
    }

    private func drawHintGlow(in context: GraphicsContext, layout: GridGeometry.Layout, time: TimeInterval) {
        guard let (placement, colorIndex) = hint else { return }
        let uiColor = WordPalette.color(forIndex: colorIndex)
        let phase = (sin(time * 2 * .pi / 1.2) + 1) / 2
        let alpha = 0.12 + phase * 0.14
        let color = Color(uiColor: uiColor.withAlphaComponent(alpha))
        let rect = cellRect(placement.start, layout: layout)
        let path = Path(roundedRect: rect, cornerRadius: 6)
        context.fill(path, with: .color(color))
    }

    // MARK: drawing — transient highlights (selection + latched first tap)

    private func drawTransientHighlights(in context: GraphicsContext, layout: GridGeometry.Layout) {
        let highlightColor = Color(uiColor: UIColor.systemGray3.withAlphaComponent(0.4))
        if let path = controller.selectionPath {
            for cell in path {
                let rect = cellRect(cell, layout: layout)
                let p = Path(roundedRect: rect, cornerRadius: 6)
                context.fill(p, with: .color(highlightColor))
            }
        }
        if let latched = controller.latchedStart {
            let rect = cellRect(latched, layout: layout)
            let p = Path(roundedRect: rect, cornerRadius: 6)
            context.fill(p, with: .color(highlightColor))
        }
    }

    private func cellRect(_ cell: GridCell, layout: GridGeometry.Layout) -> CGRect {
        CGRect(
            x: layout.origin.x + CGFloat(cell.col) * layout.cellSide,
            y: layout.origin.y + CGFloat(cell.row) * layout.cellSide,
            width: layout.cellSide,
            height: layout.cellSide
        )
    }
}
```

(The `#Preview` is dropped because the view now requires more wiring than is worth maintaining a preview for — the host integration in Task 7 is the next visual proof.)

- [ ] **Step 2: Build the project**

```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' \
  build
```

Expected: Build succeeds. The view still isn't wired into `GameScreen`, so no runtime test yet — that comes next.

- [ ] **Step 3: Commit**

```bash
git add CarmsWordSearch/Sources/Game/GridCanvasView.swift
git commit -m "feat: GridCanvasView wires DragGesture to GridInputController"
```

---

## Task 7: Replace `SpriteView` host in `GameScreen`; remove old SpriteKit grid code

**Files:**
- Modify: `CarmsWordSearch/Sources/Views/GameScreen.swift`
- Delete: `CarmsWordSearch/Sources/Game/GridScene.swift`
- Delete: `CarmsWordSearch/Sources/Game/LetterNode.swift`

**Responsibility:** Swap the `SpriteView` rendering of the grid for `GridCanvasView`. Replace the `GridSceneHost`/`GridSceneHostHolder` glue with direct SwiftUI bindings into `GameState` and `AppSettings`. The completion confetti continues to fire from `Feedback.shared.celebrate()` in the existing `.onChange` handler — no SpriteKit involvement remains in `GameScreen`.

The `onFinalize` closure on the view runs `SelectionValidator.match` and either calls `GameState.markFound` (success) or does nothing (failure — today's amber flash is dropped as a Phase 1 simplification; if Mom-test reveals it's missed, restore it in Phase 2 with a SwiftUI animation).

- [ ] **Step 1: Update `GameScreen.swift` to use `GridCanvasView`**

Replace the entirety of `CarmsWordSearch/Sources/Views/GameScreen.swift` with:

```swift
// CarmsWordSearch/Sources/Views/GameScreen.swift
import SwiftUI

struct GameScreen: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var state: GameState
    @Binding var customSubjects: [Subject]
    let onChangeSubject: () -> Void

    @State private var showSettings = false
    @State private var showCompletion = false
    @State private var showGreeting = true
    @State private var banner: ActiveBanner?

    private struct ActiveBanner: Equatable, Identifiable {
        let id = UUID()
        let text: String
        let colorIndex: Int
    }

    var body: some View {
        GeometryReader { geo in
            let isPortrait = geo.size.height > geo.size.width
            ZStack {
                Color(red: 0.95, green: 0.93, blue: 0.88).ignoresSafeArea()
                VStack(spacing: 0) {
                    header
                    WordListView(state: state, columnCount: isPortrait ? 2 : 6)
                        .frame(maxHeight: isPortrait ? 360 : 180)
                    gridView
                }
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        gearButton.padding(24)
                    }
                }
                if let banner = banner {
                    VStack {
                        Spacer().frame(height: 120)
                        BannerView(text: banner.text, colorIndex: banner.colorIndex)
                            .transition(.asymmetric(
                                insertion: .scale(scale: 0.7).combined(with: .opacity),
                                removal: .opacity
                            ))
                        Spacer()
                    }
                    .allowsHitTesting(false)
                    .id(banner.id)
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            FamilySettingsSheet(settings: settings, customSubjects: $customSubjects) {
                showSettings = false
            }
        }
        .sheet(isPresented: $showCompletion) {
            CompletionSheet(
                momsName: settings.momsName,
                wordCount: state.placements.count,
                onNewPuzzleSameSubject: {
                    if let s = state.subject {
                        state.startNewPuzzle(subject: s, directionSet: settings.directionSet, gridSize: settings.gridSize)
                    }
                    showCompletion = false
                },
                onChangeSubject: {
                    showCompletion = false
                    onChangeSubject()
                }
            )
        }
        .onAppear {
            scheduleGreetingFade()
        }
        .onChange(of: state.isComplete) { _, complete in
            if complete {
                Feedback.shared.celebrate()
                showCompletion = true
                withAnimation(.easeOut(duration: 0.2)) { banner = nil }
            }
        }
        .onChange(of: state.lastFound) { _, placement in
            guard let placement, !state.isComplete else { return }
            showBanner(for: placement)
        }
    }

    private func showBanner(for placement: WordPlacement) {
        let colorIndex = state.colorIndex[placement.word] ?? 0
        let new = ActiveBanner(text: BannerMessages.random(), colorIndex: colorIndex)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            banner = new
        }
        let currentID = new.id
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            if banner?.id == currentID {
                withAnimation(.easeOut(duration: 0.5)) {
                    banner = nil
                }
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            if showGreeting {
                Text(Greeting.forDate(Date(), name: settings.momsName))
                    .font(.title.weight(.semibold))
                    .transition(.opacity)
            }
            Spacer()
            Button {
                state.requestHint()
            } label: {
                Label("Hint", systemImage: "lightbulb.fill")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(state.isComplete)

            Button("Change Subject", action: onChangeSubject)
                .buttonStyle(.bordered)
                .controlSize(.large)
        }
        .padding(.horizontal, 20)
        .padding(.top, 16)
    }

    private var gearButton: some View {
        Image(systemName: "gearshape.fill")
            .font(.system(size: 32))
            .padding(14)
            .background(Circle().fill(Color.white.opacity(0.9)))
            .shadow(color: .black.opacity(0.08), radius: 3)
            .contentShape(Circle())
            .onLongPressGesture(minimumDuration: 1.5) {
                showSettings = true
            }
    }

    private var gridView: some View {
        let foundPlacements: [(WordPlacement, Int)] = state.placements
            .filter { state.foundWords.contains($0.word) }
            .map { ($0, state.colorIndex[$0.word] ?? 0) }
        let hint: (WordPlacement, Int)? = state.currentHint.map {
            ($0, state.colorIndex[$0.word] ?? 0)
        }
        return GridCanvasView(
            grid: state.grid,
            placements: state.placements,
            foundPlacements: foundPlacements,
            hint: hint,
            inputMode: settings.inputMode,
            allowedDirections: settings.directionSet.allowed,
            onFinalize: { from, to in
                guard let hit = SelectionValidator.match(
                    from: from, to: to,
                    grid: state.grid,
                    placements: state.placements,
                    allowBackwards: settings.directionSet == .eightWay
                ) else { return }
                state.markFound(hit)
                Feedback.shared.foundWord()
            }
        )
        // Force view (and its @StateObject controller) recreation when inputMode or
        // directionSet changes — otherwise the controller is cached with stale settings.
        .id("\(ObjectIdentifier(state))-\(settings.inputMode.rawValue)-\(settings.directionSet.rawValue)")
    }

    private func scheduleGreetingFade() {
        showGreeting = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            withAnimation(.easeOut(duration: 1.0)) { showGreeting = false }
        }
    }
}
```

- [ ] **Step 2: Delete the old SpriteKit grid files**

```bash
rm CarmsWordSearch/Sources/Game/GridScene.swift
rm CarmsWordSearch/Sources/Game/LetterNode.swift
```

- [ ] **Step 3: Regenerate the Xcode project**

```bash
xcodegen generate
```

Expected: project regenerates with the deleted files dropped from the source list.

- [ ] **Step 4: Build and run all tests**

```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' \
  test
```

Expected: All tests pass — both the existing model tests and the new `GridGeometryTests` and `GridInputControllerTests`. If any existing test fails, it likely references `GridScene`, `LetterNode`, `GridSceneDelegate`, `GridSceneHost`, or `GridSceneHostHolder` — those types are gone. Search for them and update or delete the test.

```bash
grep -rn "GridScene\|LetterNode\|GridSceneHost" CarmsWordSearch/
```

Expected: no hits.

- [ ] **Step 5: Manual smoke test on simulator**

```bash
xcodebuild -project CarmsWordSearch.xcodeproj \
  -scheme CarmsWordSearch \
  -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' \
  -derivedDataPath ./build \
  build
xcrun simctl boot "iPad Pro 11-inch (M5)" 2>/dev/null || true
xcrun simctl install booted ./build/Build/Products/Debug-iphonesimulator/CarmsWordSearch.app
xcrun simctl launch booted com.carms.wordsearch
```

(Bundle identifier may differ — check `project.yml` if launch fails.)

In the simulator, manually verify the following against `AppSettings.inputMode` (toggle via Family Settings):

| Mode | Test | Expected |
|---|---|---|
| `.both` (default) | Drag across a known word | Highlight tracks the finger; on release, word locks with its color and a banner appears |
| `.both` | Tap a single letter; tap a second letter on the same line | Word locks; banner appears |
| `.both` | Tap a single letter; tap the same letter again | First-tap highlight clears; nothing else changes |
| `.drag` (Family Settings → Input → "Drag only") | Single tap with no movement | Nothing happens |
| `.drag` | Drag across a known word | Word locks |
| `.tapTap` (Family Settings → Input → "Tap-tap only") | Drag across a known word | Drag is ignored; only the start cell may briefly highlight |
| `.tapTap` | Tap, tap on a different cell | Word locks if line matches |
| Hint button | Tap "Hint" with words remaining | First letter of shortest unfound word pulses softly for 5 seconds |
| Find all words | Complete the puzzle | Confetti fires; completion sheet appears |

If any check fails, fix in this task before committing — no half-shipped parity.

- [ ] **Step 6: Commit**

```bash
git add -u
git add CarmsWordSearch/Sources/Views/GameScreen.swift
git commit -m "$(cat <<'EOF'
feat: replace SpriteKit grid with SwiftUI GridCanvasView

Phase 1 of the canvas-rewrite. GridScene and LetterNode are deleted;
GridSceneHost glue in GameScreen is replaced with direct GridCanvasView
hookup via the new GridInputController. All input modes (.drag, .tapTap,
.both) reach functional parity. No Metal shaders yet — those are
Phases 2-6, follow-up plans.

The amber-flash on invalid release is dropped for now; restore in a
later phase if the Mom-test reveals it's missed.

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>
EOF
)"
```

---

## Self-Review Notes (for the executing engineer)

After all tasks, before declaring Phase 1 complete:

1. Run the full test suite once more end-to-end:
   ```bash
   xcodebuild -project CarmsWordSearch.xcodeproj -scheme CarmsWordSearch \
     -destination 'platform=iOS Simulator,name=iPad Pro 11-inch (M5)' test
   ```
2. Verify no `GridScene`, `LetterNode`, `GridSceneHost`, or `GridSceneHostHolder` references remain anywhere in the codebase (`grep -rn` from repo root).
3. Visually confirm the grid still feels at-parity by playing one full puzzle in the simulator with default settings.
4. Hand off to Rich for a Mom test on the actual device. Phase 2 (first shader) only begins after Rich approves.

## What Phase 1 Deliberately Does NOT Do

- No Metal shaders. No letter sheen, no flowing trail, no found-word ripple, no idle-hint shader, no ambient background drift. Those are Phases 2–6, each a separate follow-up plan.
- No amber-flash on invalid release. Cut for simplicity; reinstate in Phase 2 if the Mom-test misses it.
- No `ConfettiBurst` change. Still uses SpriteKit emitters via `Feedback.shared.celebrate()`.
- No visual delight beyond the existing app. Phase 1 is the boring-but-necessary foundation that lets every subsequent phase land cleanly.
