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
