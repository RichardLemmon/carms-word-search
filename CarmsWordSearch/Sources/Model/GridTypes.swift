import Foundation

struct GridCell: Equatable, Hashable {
    let row: Int
    let col: Int
}

struct WordPlacement: Equatable, Hashable {
    let word: String           // uppercase, letters only
    let start: GridCell
    let direction: Direction

    /// Cells the placement occupies, in order, starting at `start`.
    func cells() -> [GridCell] {
        let (dr, dc) = direction.offset
        return (0..<word.count).map { i in
            GridCell(row: start.row + dr * i, col: start.col + dc * i)
        }
    }
}
