import Foundation
import Combine

final class GameState: ObservableObject {

    // MARK: Published state
    @Published private(set) var subject: Subject?
    @Published private(set) var grid: [[Character]] = []
    @Published private(set) var placements: [WordPlacement] = []
    @Published private(set) var foundWords: Set<String> = []
    @Published var currentHint: WordPlacement?

    var isComplete: Bool {
        !placements.isEmpty && foundWords.count == placements.count
    }

    /// Stable 0..<12 color index per placement, assigned at puzzle start.
    private(set) var colorIndex: [String: Int] = [:]

    // MARK: Idle hint hook
    /// Called on the main queue when the idle timer fires with a chosen placement to hint.
    var onIdleHint: (() -> Void)?

    // MARK: Config
    private let idleInterval: TimeInterval
    private var idleTimer: DispatchSourceTimer?
    private let timerQueue = DispatchQueue(label: "carms-word-search.idle")
    private var isTimerPaused = true

    init(idleInterval: TimeInterval = 10.0) {
        self.idleInterval = idleInterval
    }

    /// Generates a puzzle for `subject`. If `seed` is nil, one is chosen randomly.
    /// If generation fails for a given seed, tries up to `maxAttempts` increments.
    func startNewPuzzle(
        subject: Subject,
        directionSet: DirectionSet,
        seed: UInt64? = nil,
        maxAttempts: Int = 10
    ) {
        let baseSeed = seed ?? UInt64.random(in: 0..<UInt64.max)
        var result: GridGenerator.GenerateResult?
        for attempt in 0..<UInt64(maxAttempts) {
            result = GridGenerator.generate(
                wordPool: subject.words,
                size: 16,
                directions: directionSet.allowed,
                seed: baseSeed &+ attempt
            )
            if result != nil { break }
        }
        guard let result else {
            preconditionFailure("Could not generate puzzle for subject \(subject.id) after \(maxAttempts) seed attempts")
        }
        self.subject = subject
        self.grid = result.grid
        self.placements = result.placements
        self.foundWords = []
        self.currentHint = nil
        var indices: [String: Int] = [:]
        for (i, p) in result.placements.enumerated() {
            indices[p.word] = i
        }
        self.colorIndex = indices
    }

    func markFound(_ placement: WordPlacement) {
        foundWords.insert(placement.word)
        if currentHint?.word == placement.word { currentHint = nil }
        noteUserInteraction()
    }

    // MARK: Idle timer
    func resumeIdleTimer() {
        isTimerPaused = false
        restartIdleTimer()
    }

    func pauseIdleTimer() {
        isTimerPaused = true
        idleTimer?.cancel()
        idleTimer = nil
    }

    func noteUserInteraction() {
        guard !isTimerPaused else { return }
        restartIdleTimer()
        if currentHint != nil { currentHint = nil }
    }

    private func restartIdleTimer() {
        idleTimer?.cancel()
        let t = DispatchSource.makeTimerSource(queue: timerQueue)
        t.schedule(deadline: .now() + idleInterval)
        t.setEventHandler { [weak self] in
            DispatchQueue.main.async { self?.fireIdleHint() }
        }
        t.resume()
        idleTimer = t
    }

    private func fireIdleHint() {
        guard !isComplete else { return }
        let remaining = placements.filter { !foundWords.contains($0.word) }
        guard let choice = remaining.min(by: { $0.word.count < $1.word.count }) else { return }
        currentHint = choice
        onIdleHint?()
    }
}
