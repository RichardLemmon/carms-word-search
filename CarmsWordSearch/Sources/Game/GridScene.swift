import SpriteKit
import UIKit

/// Per-word palette used to color found words and idle-hint glows.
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

protocol GridSceneDelegate: AnyObject {
    func gridScene(_ scene: GridScene, didFind placement: WordPlacement)
}

class GridScene: SKScene {

    weak var delegateGrid: GridSceneDelegate?

    var grid: [[Character]] = []
    var placements: [WordPlacement] = []
    var inputMode: InputMode = .both
    var allowBackwards: Bool = true
    var allowedDirections: [Direction] = DirectionSet.eightWay.allowed

    private var letterNodes: [[LetterNode]] = []
    private var cellSize: CGSize = .zero
    private var gridOriginInScene: CGPoint = .zero

    /// Separate z-layer for the rounded-pill highlights. Lives BELOW letter nodes so the
    /// letters read on top of the color.
    private let pillsLayer = SKNode()
    private var pillsByWord: [String: SKShapeNode] = [:]

    // MARK: selection state
    private var startCell: GridCell?
    private var liveEnd: GridCell?
    private var didDrag: Bool = false

    // MARK: hint state
    private var hintedPlacement: WordPlacement?

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.95, green: 0.93, blue: 0.88, alpha: 1.0) // soft felt
        rebuild()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard size != .zero, !grid.isEmpty else { return }
        rebuild()
        reapplyDisplayState()
    }

    /// Re-applies found-word lock colors and any active hint glow. Called after the grid
    /// is rebuilt (e.g., on rotation) so visual state persists across layout changes.
    /// Subclasses with access to the authoritative state override this to reapply.
    func reapplyDisplayState() {
        // Default: no state to restore. `GridSceneHost` overrides.
    }

    func rebuild() {
        removeAllChildren()
        letterNodes = []
        pillsByWord.removeAll()
        pillsLayer.removeAllChildren()
        let n = grid.count
        guard n > 0 else { return }

        // Pills layer goes beneath letters.
        pillsLayer.zPosition = -1
        addChild(pillsLayer)

        let padding: CGFloat = 12
        let available = CGSize(width: size.width - 2*padding, height: size.height - 2*padding)
        let side = min(available.width, available.height) / CGFloat(n)
        cellSize = CGSize(width: side, height: side)

        let totalGridSize = CGSize(width: side * CGFloat(n), height: side * CGFloat(n))
        gridOriginInScene = CGPoint(
            x: (size.width - totalGridSize.width) / 2,
            y: (size.height - totalGridSize.height) / 2
        )

        for r in 0..<n {
            var row: [LetterNode] = []
            for c in 0..<n {
                let ch = grid[r][c]
                let node = LetterNode(cell: GridCell(row: r, col: c), character: ch, size: cellSize)
                node.position = center(for: GridCell(row: r, col: c))
                node.zPosition = 1
                addChild(node)
                row.append(node)
            }
            letterNodes.append(row)
        }
    }

    private func center(for cell: GridCell) -> CGPoint {
        let n = grid.count
        let x = gridOriginInScene.x + (CGFloat(cell.col) + 0.5) * cellSize.width
        // SpriteKit y is bottom-up; row 0 is at the top.
        let y = gridOriginInScene.y + (CGFloat(n - 1 - cell.row) + 0.5) * cellSize.height
        return CGPoint(x: x, y: y)
    }

    private func cell(atScenePoint p: CGPoint) -> GridCell? {
        let n = grid.count
        let relX = p.x - gridOriginInScene.x
        let relY = p.y - gridOriginInScene.y
        guard relX >= 0, relY >= 0,
              relX < cellSize.width * CGFloat(n),
              relY < cellSize.height * CGFloat(n) else { return nil }
        let col = Int(relX / cellSize.width)
        let rowFromBottom = Int(relY / cellSize.height)
        let row = (n - 1) - rowFromBottom
        return GridCell(row: row, col: col)
    }

    // MARK: external API

    /// Draw a continuous rounded-pill highlight spanning the placement's cells, tinted
    /// with the placement's per-word color. Orientation follows the word's direction, so
    /// diagonals appear as a 45°-rotated capsule.
    func applyLock(for placement: WordPlacement, colorIndex: Int) {
        guard !letterNodes.isEmpty, cellSize.width > 0 else { return }
        // Remove any prior pill for this word (e.g., after rotation rebuild).
        if let old = pillsByWord[placement.word] {
            old.removeFromParent()
        }
        let color = WordPalette.color(forIndex: colorIndex)
        let pill = makePill(for: placement, fill: color)
        pillsLayer.addChild(pill)
        pillsByWord[placement.word] = pill
    }

    private func makePill(for placement: WordPlacement, fill: UIColor) -> SKShapeNode {
        let startC = center(for: placement.start)
        let endC = center(for: placement.cells().last ?? placement.start)
        let dx = endC.x - startC.x
        let dy = endC.y - startC.y
        let spanLength = hypot(dx, dy)
        // Extend past both endpoints by ~40% of a cell so the capsule's rounded ends
        // sit cleanly around the first and last letters.
        let length = spanLength + cellSize.width * 0.85
        let thickness = cellSize.height * 0.82
        let rect = CGRect(x: -length / 2, y: -thickness / 2, width: length, height: thickness)
        let pill = SKShapeNode(rect: rect, cornerRadius: thickness / 2)
        pill.fillColor = fill.withAlphaComponent(0.55)
        pill.strokeColor = .clear
        pill.lineWidth = 0
        pill.position = CGPoint(x: (startC.x + endC.x) / 2, y: (startC.y + endC.y) / 2)
        if spanLength > 0 {
            pill.zRotation = atan2(dy, dx)
        }
        return pill
    }

    /// Glows only the first letter of the placement (true start). The word's direction and
    /// length aren't revealed — just where to begin looking.
    func showHint(for placement: WordPlacement, colorIndex: Int) {
        stopHint()
        guard !letterNodes.isEmpty else { return }
        hintedPlacement = placement
        let color = WordPalette.color(forIndex: colorIndex)
        let start = placement.start
        letterNodes[start.row][start.col].startGlow(tint: color)
    }

    func stopHint() {
        guard let p = hintedPlacement, !letterNodes.isEmpty else {
            hintedPlacement = nil
            return
        }
        let start = p.start
        letterNodes[start.row][start.col].stopGlow()
        hintedPlacement = nil
    }

    // MARK: touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first else { return }
        guard let cell = cell(atScenePoint: t.location(in: self)) else { return }

        switch inputMode {
        case .tapTap:
            if startCell == nil {
                startCell = cell
                letterNodes[cell.row][cell.col].setTransientHighlight(.systemGray3)
            } else if startCell == cell {
                clearTransientHighlights()
                startCell = nil
            } else {
                finalizeSelection(from: startCell!, to: cell)
                startCell = nil
            }

        case .drag:
            startCell = cell
            didDrag = false

        case .both:
            // If a previous touchesEnded promoted a first tap (startCell is set but no
            // drag was ever tracked), complete the tap-tap pair now.
            if let prevStart = startCell {
                if prevStart == cell {
                    clearTransientHighlights()
                    startCell = nil
                } else {
                    finalizeSelection(from: prevStart, to: cell)
                    startCell = nil
                }
                liveEnd = nil
                didDrag = false
                return
            }
            // Fresh touch — start a drag path. May be promoted to tap-tap on touchesEnded.
            startCell = cell
            didDrag = false
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard inputMode != .tapTap else { return }
        guard let start = startCell, let t = touches.first,
              let raw = cell(atScenePoint: t.location(in: self)) else { return }
        didDrag = didDrag || raw != start
        let snapped = SelectionValidator.snappedEnd(
            from: start, toward: raw,
            allowedDirections: allowedDirections,
            gridSize: grid.count
        )
        liveEnd = snapped
        refreshTransientHighlight(from: start, to: snapped)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard inputMode != .tapTap else { return }
        guard let start = startCell else { return }
        let end = liveEnd ?? start

        if inputMode == .both && !didDrag {
            // Promote to first tap of a tap-tap sequence: keep startCell set, show its
            // transient highlight, and wait for the next touch to complete the pair.
            // (Subsequent taps are handled by touchesBegan via the inputMode == .both
            // branch of the tap-tap protocol below.)
            clearTransientHighlights()
            letterNodes[start.row][start.col].setTransientHighlight(.systemGray3)
            liveEnd = nil
            didDrag = false
            return
        }

        finalizeSelection(from: start, to: end)
        startCell = nil
        liveEnd = nil
        didDrag = false
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        clearTransientHighlights()
        startCell = nil
        liveEnd = nil
    }

    // MARK: selection finalization

    private func finalizeSelection(from a: GridCell, to b: GridCell) {
        clearTransientHighlights()
        if let hit = SelectionValidator.match(
            from: a, to: b,
            grid: grid,
            placements: placements,
            allowBackwards: allowBackwards
        ) {
            delegateGrid?.gridScene(self, didFind: hit)
        } else {
            flashWarning(from: a, to: b)
        }
    }

    private func refreshTransientHighlight(from a: GridCell, to b: GridCell) {
        clearTransientHighlights()
        guard let line = SelectionValidator.line(from: a, to: b) else { return }
        for c in line {
            letterNodes[c.row][c.col].setTransientHighlight(.systemGray3)
        }
    }

    private func clearTransientHighlights() {
        for row in letterNodes {
            for node in row {
                node.setTransientHighlight(nil)
            }
        }
    }

    private func flashWarning(from a: GridCell, to b: GridCell) {
        let amber = UIColor(red: 1.0, green: 0.85, blue: 0.6, alpha: 1.0)
        guard let line = SelectionValidator.line(from: a, to: b) else { return }
        for c in line {
            let node = letterNodes[c.row][c.col]
            node.setTransientHighlight(amber)
            let fade = SKAction.sequence([
                SKAction.wait(forDuration: 0.35),
                SKAction.run { node.setTransientHighlight(nil) }
            ])
            node.run(fade)
        }
    }

    // MARK: celebration
    func celebrate() {
        ConfettiBurst.celebrate(on: self, duration: 5.0, bursts: 8, emitterLifetime: 3.5)
    }
}
