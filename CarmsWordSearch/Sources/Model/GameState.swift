import Foundation
import Combine

final class GameState: ObservableObject {

    // MARK: Published state
    @Published private(set) var subject: Subject?
    @Published private(set) var grid: [[Character]] = []
    @Published private(set) var placements: [WordPlacement] = []
    @Published private(set) var foundWords: Set<String> = []
    @Published private(set) var lastFound: WordPlacement?
    @Published var currentHint: WordPlacement?

    var isComplete: Bool {
        !placements.isEmpty && foundWords.count == placements.count
    }

    /// Stable color index per placement, assigned at puzzle start.
    private(set) var colorIndex: [String: Int] = [:]

    /// How long a hint stays on screen before auto-clearing. A hint is a nudge, not an answer.
    let hintDuration: TimeInterval
    private var hintExpireWorkItem: DispatchWorkItem?

    init(hintDuration: TimeInterval = 5.0) {
        self.hintDuration = hintDuration
    }

    /// Generates a puzzle for `subject`. If `seed` is nil, one is chosen randomly.
    /// If the subject has fewer words than `gridSize` wants, auto-downgrades to the
    /// largest size that fits — so a 7-word "Grandkids" list plays on Small (8x8) even if
    /// the setting says Full. If generation fails, retries up to `maxAttempts` seeds.
    func startNewPuzzle(
        subject: Subject,
        directionSet: DirectionSet,
        gridSize: GridSize = .full,
        seed: UInt64? = nil,
        maxAttempts: Int = 10
    ) {
        let effectiveSize = Self.largestFittingSize(for: subject.words.count, requested: gridSize)
        let baseSeed = seed ?? UInt64.random(in: 0..<UInt64.max)
        var result: GridGenerator.GenerateResult?
        for attempt in 0..<UInt64(maxAttempts) {
            result = GridGenerator.generate(
                wordPool: subject.words,
                size: effectiveSize.cellsPerSide,
                directions: directionSet.allowed,
                seed: baseSeed &+ attempt,
                targetWordCount: effectiveSize.targetWordCount
            )
            if result != nil { break }
        }
        guard let result else {
            preconditionFailure("Could not generate puzzle for subject \(subject.id) at gridSize \(effectiveSize) after \(maxAttempts) seed attempts")
        }
        self.subject = subject
        self.grid = result.grid
        self.placements = result.placements
        self.foundWords = []
        self.lastFound = nil
        self.currentHint = nil
        var indices: [String: Int] = [:]
        for (i, p) in result.placements.enumerated() {
            indices[p.word] = i
        }
        self.colorIndex = indices
    }

    /// User-initiated hint: pick the shortest un-found placement and publish it as
    /// `currentHint`. Auto-clears after `hintDuration` seconds so the hint feels like a
    /// nudge, not the answer. Tapping again restarts the timer.
    /// Returns the placement (so callers can also react), or nil if nothing remains.
    @discardableResult
    func requestHint() -> WordPlacement? {
        guard !isComplete else { return nil }
        let remaining = placements.filter { !foundWords.contains($0.word) }
        guard let choice = remaining.min(by: { $0.word.count < $1.word.count }) else { return nil }
        currentHint = choice
        scheduleHintExpiry()
        return choice
    }

    func markFound(_ placement: WordPlacement) {
        let wasNew = foundWords.insert(placement.word).inserted
        if wasNew {
            lastFound = placement
        }
        if currentHint?.word == placement.word {
            currentHint = nil
            hintExpireWorkItem?.cancel()
        }
    }

    /// Largest `GridSize` not larger than `requested` whose `targetWordCount` fits in
    /// `poolCount`. Falls back to `.small` even if the pool is tiny (the generate call
    /// itself may then fail and trigger a retry).
    static func largestFittingSize(for poolCount: Int, requested: GridSize) -> GridSize {
        let ordered: [GridSize] = [.full, .medium, .small]
        // Consider only sizes not larger than `requested`.
        let allowed = ordered.filter { $0.cellsPerSide <= requested.cellsPerSide }
        for size in allowed {
            if size.targetWordCount <= poolCount { return size }
        }
        return .small
    }

    private func scheduleHintExpiry() {
        hintExpireWorkItem?.cancel()
        let item = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.currentHint = nil
        }
        hintExpireWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + hintDuration, execute: item)
    }
}
