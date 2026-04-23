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

extension GridGenerator {

    struct GenerateResult: Equatable {
        let grid: [[Character]]
        let placements: [WordPlacement]
    }

    /// Generates a word-search grid of `size`x`size` containing `targetWordCount` placed words
    /// drawn from `wordPool`. Uses `seed` for determinism.
    ///
    /// Returns `nil` when the pool + grid size + direction set cannot accommodate the target
    /// count. Callers (e.g. `GameState`) can retry with a different seed.
    static func generate(
        wordPool: [String],
        size: Int,
        directions: [Direction],
        seed: UInt64,
        targetWordCount: Int = 12,
        placementAttempts: Int = 150
    ) -> GenerateResult? {
        precondition(wordPool.count >= targetWordCount, "wordPool must have at least \(targetWordCount) words")
        precondition(!directions.isEmpty, "at least one direction required")

        let rng = GKMersenneTwisterRandomSource(seed: seed)

        // Shuffle first (deterministic tie-break among equal-length words), then sort longest-first.
        var candidates = shuffled(wordPool, using: rng)
        candidates.sort { $0.count > $1.count }

        var grid: [[Character]] = Array(repeating: Array(repeating: Character(" "), count: size), count: size)
        var placements: [WordPlacement] = []

        for word in candidates {
            if placements.count >= targetWordCount { break }
            guard let placement = tryPlace(word: word, grid: grid, size: size, directions: directions, rng: rng, attempts: placementAttempts) else {
                continue
            }
            write(word, at: placement.start, direction: placement.direction, into: &grid)
            placements.append(placement)
        }

        guard placements.count == targetWordCount else {
            return nil
        }

        fillEmptyCells(in: &grid, rng: rng)

        return GenerateResult(grid: grid, placements: placements)
    }

    private static func tryPlace(
        word: String,
        grid: [[Character]],
        size: Int,
        directions: [Direction],
        rng: GKMersenneTwisterRandomSource,
        attempts: Int
    ) -> WordPlacement? {
        for _ in 0..<attempts {
            let dir = directions[rng.nextInt(upperBound: directions.count)]
            let row = rng.nextInt(upperBound: size)
            let col = rng.nextInt(upperBound: size)
            let start = GridCell(row: row, col: col)
            if canPlace(word, at: start, direction: dir, in: grid) {
                return WordPlacement(word: word, start: start, direction: dir)
            }
        }
        return nil
    }

    private static func fillEmptyCells(in grid: inout [[Character]], rng: GKMersenneTwisterRandomSource) {
        let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        for r in 0..<grid.count {
            for c in 0..<grid[r].count where grid[r][c] == " " {
                grid[r][c] = letters[rng.nextInt(upperBound: letters.count)]
            }
        }
    }

    private static func shuffled(_ arr: [String], using rng: GKMersenneTwisterRandomSource) -> [String] {
        var a = arr
        for i in stride(from: a.count - 1, to: 0, by: -1) {
            let j = rng.nextInt(upperBound: i + 1)
            a.swapAt(i, j)
        }
        return a
    }
}
