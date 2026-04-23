import Foundation
import GameplayKit

enum GridGenerator {

    /// Returns true if `word` can be placed at `start` going `direction` in `grid`,
    /// where empty cells contain Character(" "). Matching letters at the same cell
    /// are allowed (crossings).
    static func canPlace(_ word: String, at start: GridCell, direction: Direction, in grid: [[Character]]) -> Bool {
        if word.isEmpty { return false }
        let size = grid.count
        let chars = Array(word)
        let (dr, dc) = direction.offset
        for (i, ch) in chars.enumerated() {
            let r = start.row + dr * i
            let c = start.col + dc * i
            if r < 0 || r >= size || c < 0 || c >= size { return false }
            let existing = grid[r][c]
            if existing != " " && existing != ch { return false }
        }
        return true
    }

    /// Writes `word` into `grid` at the given placement. Caller must have verified with `canPlace`.
    static func write(_ word: String, at start: GridCell, direction: Direction, into grid: inout [[Character]]) {
        precondition(canPlace(word, at: start, direction: direction, in: grid),
                     "write called without canPlace — caller must verify placement first")
        let (dr, dc) = direction.offset
        for (i, ch) in Array(word).enumerated() {
            let r = start.row + dr * i
            let c = start.col + dc * i
            grid[r][c] = ch
        }
    }
}
