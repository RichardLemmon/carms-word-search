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
        direction: .right
    )
    return GridCanvasView(
        grid: grid,
        placements: [placement],
        foundPlacements: [(placement, 1)],
        hint: (placement, 3)
    )
    .frame(width: 400, height: 400)
}
