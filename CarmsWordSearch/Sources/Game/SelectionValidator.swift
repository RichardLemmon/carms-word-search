import Foundation

enum SelectionValidator {

    /// Returns the ordered list of cells along the straight line from `a` to `b`
    /// (inclusive of both endpoints), or nil if the two points are not on one of
    /// the 8 straight lines (horizontal, vertical, or 45° diagonal).
    static func line(from a: GridCell, to b: GridCell) -> [GridCell]? {
        let dr = b.row - a.row
        let dc = b.col - a.col
        if dr == 0 && dc == 0 { return [a] }
        if dr != 0 && dc != 0 && abs(dr) != abs(dc) { return nil }
        let steps = max(abs(dr), abs(dc))
        let stepR = dr == 0 ? 0 : dr / abs(dr)
        let stepC = dc == 0 ? 0 : dc / abs(dc)
        return (0...steps).map { i in
            GridCell(row: a.row + stepR * i, col: a.col + stepC * i)
        }
    }

    /// If the line from `from` to `to` spells a placed word (forward, or reverse when allowed),
    /// returns that placement. Otherwise nil. Returns nil if any cell falls outside `grid`.
    static func match(
        from: GridCell,
        to: GridCell,
        grid: [[Character]],
        placements: [WordPlacement],
        allowBackwards: Bool
    ) -> WordPlacement? {
        guard let cells = line(from: from, to: to) else { return nil }
        let rows = grid.count
        let cols = grid.first?.count ?? 0
        for c in cells where c.row < 0 || c.row >= rows || c.col < 0 || c.col >= cols {
            return nil
        }
        let read = String(cells.map { grid[$0.row][$0.col] })
        for p in placements {
            if read == p.word {
                return p
            }
            if allowBackwards && read == String(p.word.reversed()) {
                return p
            }
        }
        return nil
    }
}

extension SelectionValidator {

    /// For drag input: given a start cell and the cell the finger is currently over,
    /// return the nearest cell along an allowed direction. Clamps to the grid. Returns
    /// `start` when `allowedDirections` is empty.
    ///
    /// Tie-break: when two directions share the highest dot-product score (e.g., raw
    /// vector falls exactly between `.right` and `.downRight`), the first one in
    /// `allowedDirections` wins.
    static func snappedEnd(
        from start: GridCell,
        toward raw: GridCell,
        allowedDirections: [Direction],
        gridSize: Int
    ) -> GridCell {
        guard !allowedDirections.isEmpty else { return start }
        let dr = raw.row - start.row
        let dc = raw.col - start.col
        if dr == 0 && dc == 0 { return start }

        let rawVector = (Double(dr), Double(dc))
        let rawLen = (rawVector.0 * rawVector.0 + rawVector.1 * rawVector.1).squareRoot()
        guard rawLen > 0 else { return start }
        let normalized = (rawVector.0 / rawLen, rawVector.1 / rawLen)

        var best: Direction = allowedDirections[0]
        var bestDot = -Double.infinity
        for dir in allowedDirections {
            let (odr, odc) = dir.offset
            let len = (Double(odr * odr + odc * odc)).squareRoot()
            let nd = (Double(odr) / len, Double(odc) / len)
            let dot = normalized.0 * nd.0 + normalized.1 * nd.1
            if dot > bestDot {
                bestDot = dot
                best = dir
            }
        }

        let (sdr, sdc) = best.offset
        let steps = max(abs(dr), abs(dc))
        var endR = start.row + sdr * steps
        var endC = start.col + sdc * steps

        while (endR < 0 || endR >= gridSize || endC < 0 || endC >= gridSize) {
            let s = max(abs(endR - start.row), abs(endC - start.col)) - 1
            if s < 0 { return start }
            endR = start.row + sdr * s
            endC = start.col + sdc * s
        }

        return GridCell(row: endR, col: endC)
    }
}
