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
